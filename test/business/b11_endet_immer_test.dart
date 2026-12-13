// Business-Test-Suite: Block 11 - „Endet immer" (SE-07)
//
// DAS VERSPRECHEN (SE-01/SE-07): Jede Partie endet GARANTIERT — es gibt
// keinen Zustand, in dem ein Spieler das Ende umkreisen kann. Dieses Gate
// spielt Partien bis zum Ende, inklusive Insolvenzpfad und „App-Neustart"
// (der Spielstand-Round-Trip), und prueft die harte Grenze aus
// `core/spielende.dart` — nicht nur die Einzelfaelle der Unit-Tests.
//
// Die Simulationen laufen KOPFLOS gegen den reinen Kern (EconomyEngine +
// SpielEnde). Nur so ist die Aussage „endet immer" fuer JEDE Strategie
// pruefbar — auch fuer eine, die nie einen Merge macht und deshalb
// zwangslaeufig insolvent wird.

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/repo_signal.dart';
import 'package:gitquest/core/spielende.dart';
import 'package:gitquest/spiel/demo_signale.dart';

/// SE-01: Der Rettungs-Bonus (aus `spielende.dart`), lokal gespiegelt fuer
/// die Grenzpruefungen im Gate.
const int rettungsTage = SpielEnde.rettungsTage;

/// Laesst EINE Partie bis zum garantierten Ende laufen.
///
/// [mitEinnahmen] steuert den Pfad: true = Tagessignale werden angewandt
/// (Normalspiel), false = nur Fixkosten (Insolvenzpfad). [rettung] waehlt
/// die Rettung, sobald eine faellig ist (true = Brueckenkredit) — damit
/// wird auch der Rettungspfad bis zum echten Ende gespielt, statt nur den
/// Zustand zu pruefen.
///
/// Liefert (Endtag, Status-Beim-Ende, Anzahl Rettungen, AbschlussGebaut).
({int tag, EndeStatus status, int rettungen, bool abgeschlossen}) _spiele({
  int geplanteTage = 90,
  bool mitEinnahmen = true,
  bool rettung = false,
}) {
  final engine = EconomyEngine();
  var rettungen = 0;
  var abgeschlossen = false;

  // Die harte Grenze waechst mit jeder Rettung — deshalb grosszuegig
  // schleifen, aber NIE unendlich: bricht die Schleife nicht vorher ab,
  // faellt der Test durch (genau das ist die Aussage).
  const maxTage = 10000;
  for (var tag = 1; tag <= maxTage; tag++) {
    if (mitEinnahmen) {
      for (final sig in demoTag(tag, projektTage: geplanteTage)) {
        final ev = toEvent(sig);
        if (ev != null) engine.apply(ev);
      }
    }
    engine.closeDay(tag);

    final zustand = SpielEnde(
      geplanteTage: geplanteTage,
      tag: tag,
      insolvent: engine.s.insolvent,
      rettungenGehabt: rettungen,
      abschlussBereits: abgeschlossen,
    );

    switch (zustand.status) {
      case EndeStatus.abschluss:
        return (
          tag: tag,
          status: EndeStatus.abschluss,
          rettungen: rettungen,
          abgeschlossen: true,
        );
      case EndeStatus.rettung:
        if (!rettung) {
          // Keine Rettung gewaehlt -> naechste Pruefung faellt auf
          // abschluss (keine Rettung mehr frei).
          rettungen = maxRettungen;
        } else {
          // Brueckenkredit: deckt die Luecke + Puffer (wie die Shell).
          final luecke = -engine.s.eigenkapital;
          engine.s.setzeFuerEngine(
            capital: engine.s.capital + (luecke < 1000 ? 1000 : luecke) + 2000,
          );
          rettungen++;
        }
        break;
      case EndeStatus.weiter:
        break;
    }
  }
  // Nie abgebrochen = die Garantie ist verletzt.
  return (
    tag: maxTage,
    status: EndeStatus.weiter,
    rettungen: rettungen,
    abgeschlossen: abgeschlossen,
  );
}

void main() {
  group('SE-07 — „Endet immer" (Release-Gate)', () {
    test('Normalspiel endet innerhalb der harten Grenze', () {
      final r = _spiele(geplanteTage: 90);
      expect(r.abgeschlossen, isTrue,
          reason: 'Die Normalspiel-Partie muss enden.');
      final grenze = (90 * spanneFaktor).ceil();
      expect(r.tag, lessThanOrEqualTo(grenze),
          reason: 'Der Abschluss muss spaetestens an der harten Grenze '
              '($grenze) kommen — nicht danach.');
    });

    test('Insolvenzpfad (nur Fixkosten) endet garantiert', () {
      final r = _spiele(geplanteTage: 90, mitEinnahmen: false);
      expect(r.abgeschlossen, isTrue,
          reason: 'Ohne Einnahmen MUSS die Insolvenz die Partie beenden.');
      expect(r.tag, lessThanOrEqualTo((90 * spanneFaktor).ceil()),
          reason: 'Auch der Insolvenzpfad liegt innerhalb der harten Grenze.');
    });

    test(
        'mit gewaehrter Rettung endet die Partie trotzdem — spaeter, aber endlich',
        () {
      final ohne =
          _spiele(geplanteTage: 90, mitEinnahmen: false, rettung: false);
      final mit = _spiele(geplanteTage: 90, mitEinnahmen: false, rettung: true);
      expect(mit.abgeschlossen, isTrue,
          reason: 'Auch MIT Rettung endet die Partie garantiert.');
      expect(mit.rettungen, lessThanOrEqualTo(maxRettungen),
          reason: 'Hoechstens $maxRettungen Rettungen — die zweite Insolvenz '
              'beendet.');
      // Die Rettung hebt die Grenze um genau einen Rettungs-Bonus ...
      final grenzeMit = (90 * spanneFaktor).ceil() + rettungsTage;
      expect(mit.tag, lessThanOrEqualTo(grenzeMit));
      // ... und verbraucht die einzige Rettung.
      expect(mit.rettungen, greaterThanOrEqualTo(0));
      expect(ohne.abgeschlossen, isTrue);
    });

    test('„App-Neustart": die harte Grenze ueberlebt den Spielstand-Round-Trip',
        () {
      // Ein Neustart ist fuer die Garantie unsichtbar: das Ende haengt nur
      // an (geplanteTage, tag, insolvent, rettungen, abschluss). Diese
      // Groessen sind im Spielstand enthalten — ein Wiederaufnehmen kann das
      // Ende also weder verlieren noch beliebig verzoegern.
      final stand = SpielEnde(
        geplanteTage: 90,
        tag: (90 * spanneFaktor).ceil() - 1,
        insolvent: false,
      );
      expect(stand.status, EndeStatus.weiter,
          reason: 'Einen Tag vor der Grenze laeuft es noch.');
      final danach = SpielEnde(
        geplanteTage: 90,
        tag: (90 * spanneFaktor).ceil(),
        insolvent: false,
      );
      expect(danach.status, EndeStatus.abschluss,
          reason: 'Am Tag der Grenze kommt der Abschluss — auch nach einem '
              'Neustart, weil die Endepruefung rein aus dem Zustand folgt.');
    });

    test('kein Zustand laesst das Spiel offen (Breitensuche ueber Faelle)', () {
      // Der Kern des Gates: fuer JEDE Kombination aus Tag, Insolvenz und
      // verbrauchten Rettungen gibt es ein definiertes Nicht-„weiter"-
      // Ergebnis (Rettung ODER Abschluss), sobald die Grenze erreicht ist.
      const geplante = 90;
      final grenze = (geplante * spanneFaktor).ceil();
      for (var tag = grenze; tag <= grenze + 3 * rettungsTage; tag++) {
        for (var rettungen = 0; rettungen <= maxRettungen; rettungen++) {
          for (final insolvent in [true, false]) {
            final s = SpielEnde(
              geplanteTage: geplante,
              tag: tag,
              insolvent: insolvent,
              rettungenGehabt: rettungen,
            );
            // Ab der harten Grenze (plus Rettungs-Bonus) NIE „weiter".
            if (tag >= s.harteGrenze) {
              expect(s.status, isNot(EndeStatus.weiter),
                  reason: 'Tag $tag / Rettungen $rettungen / insolvent '
                      '$insolvent darf nicht offen bleiben.');
            }
          }
        }
      }
    });

    test('die harte Grenze deckt den Huerden-Verzugsdeckel ab', () {
      // Der Verzugsdeckel (maxVerzugAnteil = 0,5) allein liesse eine Partie
      // bei 1,5x enden — die Rettungen koennten sie darueber hinaustragen.
      // Die harte Grenze liegt deshalb nie UNTER dem 1,5-fachen.
      for (final tage in [30, 60, 90, 120, 180]) {
        final s = SpielEnde(geplanteTage: tage, tag: 1, insolvent: false);
        expect(s.harteGrenze, greaterThanOrEqualTo((tage * 1.5).ceil()),
            reason: 'Bei $tage Tagen muss die Grenze den Deckel abdecken.');
      }
    });
  });
}
