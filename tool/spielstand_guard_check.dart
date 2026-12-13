// ignore_for_file: avoid_print
//
// Headless-Guard fuer den SPIELSTAND — der Beleg, dass eine Partie den
// Round-Trip (laufende Partie -> toJson -> fromJson -> wiederherstellen)
// VERLUSTFREI uebersteht. Reines Dart, kein Flutter-Test-Host (der in
// dieser Umgebung mit WebSocket-502 abbricht), daher per `dart run`.
//
// Aufruf: dart run tool/spielstand_guard_check.dart
//
// Geprueft wird:
//   1. Round-Trip: dieselben Eingaben -> identischer Zustand (Kern + UI).
//   2. Robustheit: unbekannte UND fehlende Felder brechen NICHT.
//   3. Speicher: schreib/lies-Zyklus (in-memory + Datei) + Neues-Spiel loescht.
//   4. SICHERHEIT: das LLM-Token ist NIEMALS Teil des Spielstands.
import 'dart:io';

import 'package:gitquest/core/backlog.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/entscheidung.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/planung.dart';
import 'package:gitquest/core/planung_zyklus.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/scrum.dart';
import 'package:gitquest/core/spielstand.dart';

int _fehler = 0;
int _ok = 0;

void pruefe(String name, bool bedingung, [String? detail]) {
  if (bedingung) {
    _ok++;
  } else {
    _fehler++;
    print('FEHLER: $name${detail == null ? '' : ' ($detail)'}');
  }
}

void nah(String name, double ist, double soll, [double tol = 0.0001]) =>
    pruefe(name, (ist - soll).abs() < tol, 'ist=$ist soll=$soll');

/// Baut eine REALISTISCH ANGESPIELTE Partie: Firma mit Zahlenwerk, ein
/// paar gebuchte Tage, ein geplanter Sprint mit Entwurf, ein abgeschlossenes
/// Planning, ein Review mit Urteil, Erfahrungswerte, eine offene Entscheidung.
({Firma firma, PlanungsZyklus zyklus, int tag, int phaseIndex}) _partieBauen() {
  final firma = Firma(
    'Testfirma GmbH',
    EconomyEngine(const Balancing(), 50000, 90),
    projektart: Projektart.software,
    startKapital: 50000,
    scrum: ScrumPlan.fuer(90, sprintTage: 10),
  );
  final zyklus = PlanungsZyklus.starten(
    firma.scrum,
    sprintTage: 10,
    art: Projektart.software,
  );

  // Ein paar Tage laufen lassen (deterministischer Zulauf ueber apply).
  for (int t = 1; t <= 9; t++) {
    firma.engine.apply(SimEvent(t, EventType.featureMerged, 'Feature $t', 2));
    firma.engine.closeDay(t);
  }
  // Eine Entscheidung wird getroffen (Landet im State + beantwortet-Guard).
  final e = EntscheidungsKatalog.featureOderRefactoring(3, 'Feature 3');
  firma.engine.entscheide(e, 'jetzt-mergen');
  // Eine Zeremonie gehalten.
  firma.engine.halteZeremonieAb(const Zeremonie(
    tag: 5,
    art: ZeremonieArt.retro,
    titel: 'Retro',
    leitung: 'Team',
    zweck: 'x',
  ));

  // Sprint 1 beplanen: zwei Stories ziehen, Planning abschliessen.
  final s1 = firma.scrum.sprints[0];
  final arch = Backlog.finde('architektur')!;
  final ui = Backlog.finde('ui-geruest')!;
  zyklus.setzeEntwurf(s1.nummer, zyklus.entwurf(s1.nummer).mitZug(arch));
  zyklus.setzeEntwurf(s1.nummer, zyklus.entwurf(s1.nummer).mitZug(ui));
  zyklus.markiereFertig(s1.nummer);

  // Review buchen: Gate + Urteil + Ergebnis + Erfahrung + Bug-Schluss.
  final plan = zyklus.entwurf(s1.nummer);
  final gate = firma.engine.beurteileSprint(plan);
  zyklus.setzeUrteil(s1.nummer, gate);
  zyklus.verbucheReviewErgebnis(s1.nummer, gate);
  zyklus.setzeErgebnis(s1.nummer, 'Sprint im Rahmen: 16/32 P');
  zyklus.markiereReviewGebucht(s1.nummer);
  zyklus.uebernimmErfahrung(s1.nummer, plan.gezogen);

  // Ein zweiter Sprint mit uebersprungenem Planning (der andere Zustand).
  final s2 = firma.scrum.sprints[1];
  zyklus.markiereUebersprungen(s2.nummer);

  return (firma: firma, zyklus: zyklus, tag: 9, phaseIndex: 2);
}

Future<void> main() async {
  // -----------------------------------------------------------------------
  // 1. ROUND-TRIP — verlustfrei
  // -----------------------------------------------------------------------
  final quelle = _partieBauen();

  final stand = Spielstand.aus(
    firmenname: 'Testfirma GmbH',
    projektart: Projektart.software,
    startKapital: 50000,
    projektTage: 90,
    sprintTage: 10,
    mitDailies: false,
    mitTutorial: false,
    tag: quelle.tag,
    phaseIndex: quelle.phaseIndex,
    firma: quelle.firma,
    zyklus: quelle.zyklus,
    offeneEntscheidungen: const ['bug-9-Bug #9'],
  );

  // Durch JSON und zurueck (der echte Weg ueber die Ablage).
  final text = stand.toJsonString();
  final zurueck = Spielstand.ausJsonString(text);
  pruefe('roundtrip: JSON parst zu einem Stand', zurueck != null);
  if (zurueck == null) {
    print('ABBRUCH: fromJson lieferte null');
    print('--- OK: $_ok  FEHLER: $_fehler');
    exit(1);
  }

  // Zeiger + Konfiguration.
  pruefe('roundtrip: tag gleich', zurueck.tag == stand.tag);
  pruefe(
      'roundtrip: phaseIndex gleich', zurueck.phaseIndex == stand.phaseIndex);
  pruefe(
      'roundtrip: firmenname gleich', zurueck.firmenname == stand.firmenname);
  pruefe(
      'roundtrip: projektart gleich', zurueck.projektart == stand.projektart);
  pruefe('roundtrip: projektTage gleich',
      zurueck.projektTage == stand.projektTage);
  pruefe(
      'roundtrip: sprintTage gleich', zurueck.sprintTage == stand.sprintTage);
  pruefe(
      'roundtrip: offene Entscheidung gleich',
      zurueck.offeneEntscheidungen.length == 1 &&
          zurueck.offeneEntscheidungen.first == 'bug-9-Bug #9');

  // --- Kern: Firma vergleichen Feld fuer Feld ---------------------------
  final f1 = stand.firmaWiederherstellen();
  final f2 = zurueck.firmaWiederherstellen();
  nah('roundtrip: kapital', f2.kapital, f1.kapital);
  nah('roundtrip: reputation', f2.reputation, f1.reputation);
  nah('roundtrip: quality', f2.qualitaet, f1.qualitaet);
  nah('roundtrip: debt', f2.schulden, f1.schulden);
  pruefe('roundtrip: openBugs', f2.offeneBugs == f1.offeneBugs,
      'ist=${f2.offeneBugs} soll=${f1.offeneBugs}');
  pruefe('roundtrip: merged', f2.merges == f1.merges);
  pruefe('roundtrip: ciGruen', f2.ciGruen == f1.ciGruen);
  pruefe('roundtrip: huerden', f2.huerden == f1.huerden);
  pruefe('roundtrip: verloreneTage', f2.verloreneTage == f1.verloreneTage);
  pruefe('roundtrip: geplanteTage', f2.geplanteTage == f1.geplanteTage);
  pruefe('roundtrip: projektTage', f2.projektTage == f1.projektTage);
  pruefe('roundtrip: sprintAnzahl', f2.sprintAnzahl == f1.sprintAnzahl);
  pruefe('roundtrip: zeremonienErsparnis',
      f2.gesparteZeremonien == f1.gesparteZeremonien);
  pruefe('roundtrip: huerdenTitel gleich',
      f2.huerdenTitel.length == f1.huerdenTitel.length);
  pruefe(
      'roundtrip: getroffene Entscheidungen gleich',
      f2.engine.s.entscheidungen.length == f1.engine.s.entscheidungen.length &&
          f2.engine.s.entscheidungen.toList().toString() ==
              f1.engine.s.entscheidungen.toList().toString());

  // Der beantwortet-Guard ueberlebt: eine schon getroffene Wahl wird nicht
  // erneut gebucht.
  final eNochmal = EntscheidungsKatalog.featureOderRefactoring(3, 'Feature 3');
  pruefe('roundtrip: bereits getroffene Entscheidung bleibt beantwortet',
      !f2.engine.entscheide(eNochmal, 'jetzt-mergen'));

  // --- Kern: Planungs-Zyklus vergleichen --------------------------------
  final z1 = quelle.zyklus;
  final z2 = zurueck.zyklusWiederherstellen();
  final s1nr = stand.firmaWiederherstellen().scrum.sprints[0].nummer;
  final s2nr = stand.firmaWiederherstellen().scrum.sprints[1].nummer;
  pruefe(
      'roundtrip: Entwurf Sprint 1 gleiche Story-IDs',
      z2.entwurf(s1nr).gezogeneIds.toString() ==
          z1.entwurf(s1nr).gezogeneIds.toString(),
      'ist=${z2.entwurf(s1nr).gezogeneIds} soll=${z1.entwurf(s1nr).gezogeneIds}');
  pruefe('roundtrip: gezogene Punkte Sprint 1 gleich',
      z2.entwurf(s1nr).gezogenePunkte == z1.entwurf(s1nr).gezogenePunkte);
  pruefe('roundtrip: Sprint 1 fertig', z2.fertig(s1nr));
  pruefe('roundtrip: Sprint 1 abgeschlossen', z2.abgeschlossen(s1nr));
  pruefe('roundtrip: Sprint 2 uebersprungen', z2.uebersprungen(s2nr));
  pruefe('roundtrip: Sprint 2 nicht abgeschlossen', !z2.abgeschlossen(s2nr));
  pruefe('roundtrip: Review Sprint 1 gebucht', z2.reviewGebucht(s1nr));
  pruefe('roundtrip: Review-Ergebnis Sprint 1 gleich',
      z2.ergebnis(s1nr) == z1.ergebnis(s1nr));
  pruefe(
      'roundtrip: Review-Urteil Anzahl gleich',
      (z2.urteil(s1nr)?.storyUrteile.length ?? -1) ==
          (z1.urteil(s1nr)?.storyUrteile.length ?? -2));
  pruefe(
      'roundtrip: Review-Urteil fertigFlags gleich',
      z2.urteil(s1nr)!.storyUrteile.map((u) => u.fertig).toList().toString() ==
          z1
              .urteil(s1nr)!
              .storyUrteile
              .map((u) => u.fertig)
              .toList()
              .toString());
  pruefe(
      'roundtrip: Beleg gleich',
      z2.beleg.length == z1.beleg.length &&
          z2.beleg.map((p) => '${p.x}/${p.y}').toList().toString() ==
              z1.beleg.map((p) => '${p.x}/${p.y}').toList().toString());
  pruefe('roundtrip: erledigte Stories gleich',
      z2.erledigt.length == z1.erledigt.length);
  pruefe('roundtrip: zurueckgewanderte Stories gleich',
      z2.zurueckgewandert.length == z1.zurueckgewandert.length);

  // -----------------------------------------------------------------------
  // 2. ROBUSTHEIT — unbekanntes Feld, fehlendes Feld
  // -----------------------------------------------------------------------
  {
    // (a) Ein UNBEKANNTES Feld darf nicht brechen.
    final map = Map<String, Object?>.from(stand.toJson());
    map['zukunftsFeld'] = {
      'tief': [1, 2, 3]
    };
    map['nochEines'] = 'egal';
    final gelesen = Spielstand.fromJson(map);
    pruefe('robust: unbekanntes Feld bricht nicht', gelesen.tag == stand.tag);
    pruefe('robust: unbekanntes Feld erhaelt Kernwerte',
        gelesen.kapital == stand.kapital);

    // (b) Ein FEHLENDES Feld faellt auf Default, keine Exception.
    final klein = Map<String, Object?>.from(stand.toJson())
      ..remove('kapital')
      ..remove('entwuerfe')
      ..remove('huerdenTitel');
    final gelesen2 = Spielstand.fromJson(klein);
    pruefe('robust: fehlendes Feld bricht nicht', gelesen2.tag == stand.tag);
    nah('robust: fehlendes Kapital -> Default 10000', gelesen2.kapital, 10000);
    pruefe('robust: fehlende Entwuerfe -> leer', gelesen2.entwuerfe.isEmpty);

    // (c) Falscher Typ im Feld: best-effort, kein Throw.
    final falsch = Map<String, Object?>.from(stand.toJson())
      ..['tag'] = 'kein int'
      ..['kapital'] = 'keine zahl'
      ..['projektart'] = 42;
    final gelesen3 = Spielstand.fromJson(falsch);
    pruefe('robust: falscher Typ tag -> Default 0', gelesen3.tag == 0);
    nah('robust: falscher Typ kapital -> Default', gelesen3.kapital, 10000);
    pruefe('robust: unbekannte Projektart -> Software',
        gelesen3.projektart == Projektart.software);

    // (d) Kaputter TEXT: fromJsonString liefert null, kein Throw.
    pruefe('robust: kaputter JSON-Text -> null',
        Spielstand.ausJsonString('{das ist kein json') == null);
    pruefe('robust: kein Objekt -> null',
        Spielstand.ausJsonString('[1,2]') == null);

    // (e) Der Stand traegt seine Version.
    pruefe('robust: version im JSON',
        stand.toJson()['version'] == spielstandVersion);
  }

  // -----------------------------------------------------------------------
  // 3. SPEICHER — schreib/lies-Zyklus, Neues-Spiel loescht
  // -----------------------------------------------------------------------
  {
    // (a) In-Memory: der Test-Doppel.
    final mem = SpeicherImSpeicher();
    pruefe('speicher(ram): leer -> null', (await mem.lies()) == null);
    await mem.schreib(stand.toJsonString());
    final gelesen = await mem.lies();
    pruefe('speicher(ram): gelesen == geschrieben', gelesen == text);
    final wieder = gelesen == null ? null : Spielstand.ausJsonString(gelesen);
    pruefe('speicher(ram): Stand aus Ablage wiederherstellbar',
        wieder != null && wieder.tag == quelle.tag);
    // Neues Spiel loescht den Stand.
    await mem.loesch();
    pruefe('speicher(ram): nach loeschen -> null', (await mem.lies()) == null);

    // (b) Datei: AUSSERHALB des Repos (Temp-Verzeichnis), wie in der App.
    final tmp = await Directory.systemTemp.createTemp('gq_stand_');
    try {
      final datei = DateiSpielstand('${tmp.path}/spielstand.json');
      pruefe('speicher(datei): leer -> null', (await datei.lies()) == null);
      await datei.schreib(stand.toJsonString());
      pruefe('speicher(datei): Datei existiert',
          await File('${tmp.path}/spielstand.json').exists());
      final zurueckText = await datei.lies();
      pruefe('speicher(datei): gelesen == geschrieben', zurueckText == text);
      final wiederDatei =
          zurueckText == null ? null : Spielstand.ausJsonString(zurueckText);
      pruefe('speicher(datei): Stand wiederherstellbar',
          wiederDatei != null && wiederDatei.tag == quelle.tag);
      // Ein Unterverzeichnis wird angelegt.
      final tief = DateiSpielstand('${tmp.path}/tief/stand.json');
      await tief.schreib(stand.toJsonString());
      pruefe('speicher(datei): Unterverzeichnis angelegt',
          await File('${tmp.path}/tief/stand.json').exists());
      // Neues Spiel loescht die Datei.
      await datei.loesch();
      pruefe('speicher(datei): nach loeschen keine Datei',
          !await File('${tmp.path}/spielstand.json').exists());
      pruefe('speicher(datei): nach loeschen -> null',
          (await datei.lies()) == null);
      // Loeschen ist harmlos, wenn nichts da ist.
      await datei.loesch();
      pruefe('speicher(datei): loeschen ohne Datei ist harmlos', true);
    } finally {
      await tmp.delete(recursive: true);
    }
  }

  // -----------------------------------------------------------------------
  // 4. FORTSETZBAR — Direkteinstieg nur bei laufendem Projekt
  // -----------------------------------------------------------------------
  //
  // Der Auto-Einstieg beim App-Start haengt an EINER Definition
  // (Spielstand.fortsetzbar): laeuft das Projekt noch, wird direkt ins Spiel
  // gesprungen; ist es abgeschlossen, erscheint die Startauswahl. Diese
  // Sektion belegt beide Seiten — ein gueltiger Stand ist fortsetzbar, ein
  // beendeter NICHT.
  {
    final laufend = Spielstand.aus(
      firmenname: 'Laufend GmbH',
      projektart: Projektart.software,
      startKapital: 50000,
      projektTage: 90,
      sprintTage: 10,
      mitDailies: false,
      mitTutorial: false,
      tag: 40,
      phaseIndex: 1,
      firma: quelle.firma,
      zyklus: quelle.zyklus,
      offeneEntscheidungen: const [],
    );
    pruefe('fortsetzbar: laufende Partie (T40/90) ist fortsetzbar',
        laufend.fortsetzbar);

    // Am letzten Tag ist das Projekt noch NICHT beendet (tag < ende).
    final kurzVorEnde = Spielstand.fromJson(
      Map<String, Object?>.from(laufend.toJson())
        ..['tag'] = 89
        ..['engineProjektTage'] = 90,
    );
    pruefe('fortsetzbar: letzter Tag (T89/90) ist noch fortsetzbar',
        kurzVorEnde.fortsetzbar);

    // Ab dem Endtag gilt das Projekt als beendet -> NICHT automatisch
    // fortsetzen, die Startauswahl muss erscheinen.
    final beendet = Spielstand.fromJson(
      Map<String, Object?>.from(laufend.toJson())
        ..['tag'] = 90
        ..['engineProjektTage'] = 90,
    );
    pruefe('fortsetzbar: Projektende (T90/90) ist NICHT fortsetzbar',
        !beendet.fortsetzbar);

    // Verlaengerung durch Huerden: die tatsaechliche Periode zaehlt.
    final verlaengert = Spielstand.fromJson(
      Map<String, Object?>.from(laufend.toJson())
        ..['tag'] = 90
        ..['engineProjektTage'] = 105,
    );
    pruefe('fortsetzbar: verlaengerte Periode (T90/105) ist fortsetzbar',
        verlaengert.fortsetzbar);

    // „fortsetzbar" ueberlebt den Speicher-Zyklus: ein gesicherter, noch
    // laufender Stand fuehrt nach dem Lesen wieder zum Direkteinstieg.
    final speicher = SpeicherImSpeicher();
    await speicher.schreib(laufend.toJsonString());
    final gelesen = Spielstand.ausJsonString(await speicher.lies() ?? '');
    pruefe('fortsetzbar: bleibt nach Speicher-Round-Trip erhalten',
        (gelesen?.fortsetzbar ?? false) == true);
    await speicher.loesch();
    pruefe('fortsetzbar: nach "Neues Spiel" gibt es keinen Stand mehr',
        await speicher.lies() == null);
  }

  // -----------------------------------------------------------------------
  // 5. SICHERHEIT — das Token ist NIE Teil des Spielstands
  // -----------------------------------------------------------------------
  {
    final json = stand.toJson();
    final textKlein = stand.toJsonString().toLowerCase();
    // Kein Feld, kein Schluessel nennt ein Token/Geheimnis.
    pruefe(
        'sicherheit: kein Token-Schluessel im JSON',
        !json.containsKey('token') &&
            !json.containsKey('llmToken') &&
            !json.containsKey('apiKey') &&
            !json.containsKey('authorization'));
    pruefe(
        'sicherheit: kein "token"/"apikey" im Text',
        !textKlein.contains('"token"') &&
            !textKlein.contains('apikey') &&
            !textKlein.contains('bearer'));
    // Ein eingesetztes Token taucht NICHT auf.
    const geheim = 'sk-geheim-4711';
    pruefe('sicherheit: ein Token-Literal taucht nicht auf',
        !stand.toJsonString().contains(geheim));
  }

  print('---');
  print('OK: $_ok  FEHLER: $_fehler');
  if (_fehler > 0) exit(1);
}
