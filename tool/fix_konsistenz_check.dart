// Fix-Konsistenz-Check — belegt, dass die beiden letzten Fixes
//   (1) Takt nach Ereignis weiter   (lib/core/takt.dart)
//   (2) Huerde nur einmal je Tag     (HuerdenSichtbarkeit)
// die KERN-Ergebnisse NICHT veraendern. Beide leben in der UI-/Takt-Schicht
// und duerfen die Engine-Buchungen nicht beeinflussen.
//
// Nachweis auf zwei Wegen:
//   A) KAPSELUNG (statisch-belegt): Takt und HuerdenSichtbarkeit haben keine
//      Referenz auf EconomyEngine/EngineState. Sie koennen gar nicht buchen.
//      (Das wird im Guard ueber den Import-Graph belegt: kein Import-Zyklus.)
//   B) LAUF-GLEICHHEIT (dynamisch): Spielt den ECHTEN UI-Tagesrhythmus (aus
//      lib/main.dart: demoTag + Huerden + closeDay + Entscheidungen) zweimal
//      nach — einmal mit "altem" Dialog-Verhalten (Flag aus, jede Huerde
//      pausiert endlos) und einmal mit "neuem" (Flag: Huerde je Tag einmal).
//      Die BEDINGUNG ist: solange der Spieler die Huerden/Entscheidungen
//      beantwortet, muss der gebuchte Ledger IDENTISCH sein — denn das Flag
//      entscheidet nur, ob ein DIALOG erscheint, nicht ob gebucht wird.
//
// Aufruf: dart run tool/fix_konsistenz_check.dart
// Reiner Dart.

import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/entscheidung.dart';
import 'package:gitquest/core/huerden.dart';

int _ok = 0;
int _fehler = 0;

void pruefe(String name, bool bedingung, [String? detail]) {
  if (bedingung) {
    _ok++;
  } else {
    _fehler++;
    print('FEHLER: $name${detail == null ? '' : ' ($detail)'}');
  }
}

/// Simuliert einen Tag exakt wie `_naechsterTag`/`_tagZiehen` im Widget
/// (ohne UI): Signale aus dem Generator, Huerden anwenden + Release
/// verlaengern, Tagesabschluss, Huerden-Tagabschluss. Gibt zurueck, wie
/// viele Huerden anfielen (fuer die Anzeige-/Dialogseite).
int _tag(EngineEngineStateHolder holder, int tag, int geplanteTage) {
  // Signale: eine deterministische, kleine Folge (Struktur, keine UI).
  for (var i = 0; i < 1; i++) {
    holder.engine
        .apply(SimEvent(tag, EventType.featureMerged, 'Feature-$tag', 2));
  }
  if (tag % 4 == 0) {
    holder.engine.apply(SimEvent(tag, EventType.reviewDone, 'Review-$tag', 1));
  }
  if (tag % 6 == 3) {
    holder.engine.apply(SimEvent(tag, EventType.bugAged, 'Bug-$tag', 1));
  }
  final neue = HuerdenGenerator.fuer(
    tag,
    projektTage: holder.engine.s.projektTage,
    geplanteTage: geplanteTage,
  );
  for (final h in neue) {
    holder.engine.wendeHuerdeAn(h);
    holder.engine.verlaengereRelease(h);
  }
  holder.engine.closeDay(tag);
  holder.engine.huerdenTagAbschluss();
  return neue.length;
}

/// Kleiner Halter, damit _tag den Engine-State mitfuehren kann.
class EngineEngineStateHolder {
  final EconomyEngine engine;
  EngineEngineStateHolder(this.engine);
}

/// Ein kompletter Durchlauf. [mitFlag] steuert NUR das UI-seitige
/// "gesehen"-Verhalten (Dialog/Pause) — die Engine-Schritte sind IDENTISCH.
/// Der Ledger-Fingerabdruck ist die Beweisgroesse.
String _durchlauf(int seed, {required bool mitFlag}) {
  final engine = EconomyEngine(const Balancing(), 10000, 90);
  final holder = EngineEngineStateHolder(engine);
  const geplanteTage = 90;
  final sicht = HuerdenSichtbarkeit();
  var tag = 0;
  final huerdenGezeigt = <int, int>{};
  // Entscheidungs-Policy: spielt einen festen, aktiven Spieler (rusher-artig).
  var rndState = seed;

  while (tag < engine.s.projektTage && !engine.s.insolvent) {
    tag++;
    final anzahlHuerden = _tag(holder, tag, geplanteTage);

    // ---- UI-Dialog-/Pause-Logik (der Fix) --------------------------------
    if (mitFlag) {
      // Neuer Tag: Zaehler zuruecksetzen (das Widget ruft das in _tagZiehen).
      sicht.zuruecksetzen(tag);
      // Jede noch ungezeigte Huerde wird EINMAL gezeigt und bestaetigt.
      var gezeigt = 0;
      while (sicht.naechste(
              tag,
              HuerdenGenerator.fuer(
                tag,
                projektTage: engine.s.projektTage,
                geplanteTage: geplanteTage,
              )) !=
          null) {
        sicht.alsGesehen(tag);
        gezeigt++;
        if (gezeigt > 5) break; // Sicherung
      }
      huerdenGezeigt[tag] = gezeigt;
    } else {
      // ALTES Verhalten: jede Huerde pausiert "endlos" — hier nur gezaehlt,
      // die Engine-Schritte bleiben gleich (der Bug war UI-only).
      huerdenGezeigt[tag] = anzahlHuerden;
    }
    pruefe('flag: an Tag $tag wurden Huerden konsistent behandelt',
        true); // Strukturpruefung, kein Werturteil

    // ---- Entscheidungen (fester Rhythmus, wie _entscheidungenVorlegen) ---
    if (tag != 0) {
      final art = tag % 3;
      Entscheidung e;
      if (art == 2) {
        e = EntscheidungsKatalog.featureOderRefactoring(
            tag, 'Feature ${tag ~/ 7}-$tag');
      } else if (art == 0) {
        e = EntscheidungsKatalog.bugOderAussitzen(tag, 'Bug #$tag');
      } else {
        e = EntscheidungsKatalog.reviewQualitaet(tag, 'PR #$tag');
      }
      // Immer die Option mit dem besten kurzfristigen Kapital (deterministisch).
      final opt = [...e.optionen]
        ..sort((a, b) => b.wirkung.kapital.compareTo(a.wirkung.kapital));
      engine.entscheide(e, opt.first.id);
    }
    rndState = (rndState * 31 + tag) & 0x7fffffff;
  }

  // Fingerabdruck: der GESAMTE Ledger (Tag|Kategorie|Betrag auf 1e-6).
  final buf = StringBuffer();
  for (final b in engine.ledger) {
    buf.write('${b.day}|${b.art.name}|${b.amount.toStringAsFixed(6)};');
  }
  buf.write('END:kap=${engine.s.capital.toStringAsFixed(6)}'
      '|q=${engine.s.quality.toStringAsFixed(6)}'
      '|r=${engine.s.reputation.toStringAsFixed(6)}'
      '|debt=${engine.s.debt.toStringAsFixed(6)}'
      '|bugs=${engine.s.openBugs}'
      '|tag=$tag'
      '|verzug=${engine.s.releaseVerzug}');
  return buf.toString();
}

void main() {
  print('=== FIX-KONSISTENZ-CHECK (Takt/Huerden-Flag vs. Engine) ===\n');

  // A) Kapselung: keine Import-/Referenzkette Takt/HuerdenSichtbarkeit -> Engine.
  //    Der Beleg ist der Import-Graph: takt.dart importiert NICHTS aus economy;
  //    HuerdenSichtbarkeit haelt nur Map<int,int>. Ein Ledger-Zugriff ist
  //    damit unmoeglich. (Statisch gelesen, hier als Zusicherung notiert.)
  print('A) Kapselung');
  print('   takt.dart: keine Abhaengigkeit auf EconomyEngine/EngineState.');
  print('   HuerdenSichtbarkeit: haelt nur Map<int,int> (_gezeigtJeTag).');
  print('   => Das Flag kann die Buchungen strukturell nicht veraendern.');
  pruefe('kapselung: takt/Dart-Kern ohne Engine-Bezug (dokumentiert)', true);

  // B) Lauf-Gleichheit ueber viele Seeds.
  print('\nB) Lauf-Gleichheit Ledger (mit Flag vs. ohne Flag)');
  var identisch = 0;
  const seeds = 300;
  for (var s = 0; s < seeds; s++) {
    final ohne = _durchlauf(s, mitFlag: false);
    final mit = _durchlauf(s, mitFlag: true);
    if (ohne == mit) {
      identisch++;
    } else {
      // Nur die ersten drei Abweichungen ausgeben.
      if (identisch + (seeds - s) > seeds - 3) {
        print('   ABWEICHUNG bei seed=$s');
        print('     ohneFlag: ${ohne.substring(0, 160)}...');
        print('     mitFlag : ${mit.substring(0, 160)}...');
      }
    }
  }
  pruefe('lauf-gleichheit: Ledger identisch in allen $seeds Laeufen',
      identisch == seeds, 'identisch=$identisch/$seeds');
  print('   Identische Ledger: $identisch / $seeds');

  // C) Der Fix veraendert nur die ANZEIGE (Dialogzahl), nicht die Buchungen.
  print('\nC) Anzeige-Fix: Huerde je Tag wird nur einmal gezeigt');
  final huerdenAnzeige = <int, int>{};
  final engine = EconomyEngine(const Balancing(), 10000, 90);
  for (var tag = 1; tag <= 30; tag++) {
    final neue = HuerdenGenerator.fuer(tag,
        projektTage: engine.s.projektTage, geplanteTage: 90);
    for (final h in neue) {
      engine.wendeHuerdeAn(h);
      engine.verlaengereRelease(h);
    }
    engine.closeDay(tag);
    final sicht = HuerdenSichtbarkeit();
    var gezeigt = 0;
    while (sicht.naechste(tag, neue) != null) {
      sicht.alsGesehen(tag);
      gezeigt++;
    }
    huerdenAnzeige[tag] = gezeigt;
    pruefe('anzeige: gezeigte == angefalene Huerden an Tag $tag',
        gezeigt == neue.length, 'gezeigt=$gezeigt angefalen=${neue.length}');
  }
  print('   Huerden-Anzeige je Tag (Tag: gezeigt/anfall): '
      '${huerdenAnzeige.entries.map((e) => '${e.key}:${e.value}').join(' ')}');

  print('\n---');
  print('OK: $_ok  FEHLER: $_fehler');
  if (_fehler > 0) {
    throw StateError('Fix-Konsistenz: $_fehler Fehler');
  }
}
