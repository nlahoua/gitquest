// Tests fuer die SPIELSTAND-VERSIONIERUNG und MIGRATION (AV-04).
//
// DAS PROBLEM, das diesen Test begruendet:
//   Der Stand trug zwar eine `version`, sie wurde beim Laden aber nie
//   ausgewertet. Ein Stand aus einer KUENFTIGEN App-Version (mehr Felder,
//   andere Bedeutung) wurde stillschweigend als "heutiger" Stand geladen —
//   schlimmstenfalls still falsch. Dieser Test haelt fest, dass das NICHT
//   mehr passiert:
//     * aktuelle Version  -> direkt laden
//     * bekannte aeltere  -> ueber die Migrationsliste hochziehen
//     * unbekannt/zu neu  -> KLAR verwerfen, nie still falsch laden
//     * kaputter Text     -> KLAR als unlesbar melden
//
// Der Test ist so aufgebaut, dass die letzten drei Schemas pruefbar bleiben:
// die Migrationsliste ist eine KETTE, die Tabelle unten deckt heute einen
// (heurigen) Eintrag ab und waechst mit ihr.

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/planung_zyklus.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/scrum.dart';
import 'package:gitquest/core/spielstand.dart';

/// Eine minimal angespielte Partie, damit der Stand echte Zahlen traegt.
Spielstand _stand() {
  final firma = Firma(
    'Migrationsfirma',
    EconomyEngine(const Balancing(), 40000, 90),
    projektart: Projektart.software,
    startKapital: 40000,
    scrum: ScrumPlan.fuer(90, sprintTage: 10),
  );
  for (int t = 1; t <= 5; t++) {
    firma.engine.apply(SimEvent(t, EventType.featureMerged, 'F$t', 2));
    firma.engine.closeDay(t);
  }
  final zyklus = PlanungsZyklus.starten(
    firma.scrum,
    sprintTage: 10,
    art: Projektart.software,
  );
  return Spielstand.aus(
    firmenname: 'Migrationsfirma',
    projektart: Projektart.software,
    startKapital: 40000,
    projektTage: 90,
    sprintTage: 10,
    mitDailies: false,
    mitTutorial: false,
    tag: 5,
    phaseIndex: 1,
    firma: firma,
    zyklus: zyklus,
  );
}

void main() {
  group('AV-04 — aktuelle Schemaversion', () {
    test('die heutige Version wird unveraendert geladen', () {
      final roh = _stand().toJson();
      expect(roh['version'], spielstandVersion,
          reason: 'toJson muss die Schemaversion mitschreiben');
      final ladung = const SpielstandLader().ausRoh(roh);
      expect(ladung.status, SpielstandLadeStatus.geladen);
      expect(ladung.ok, isTrue);
      expect(ladung.stand!.tag, 5);
      expect(ladung.rohVersion, spielstandVersion);
    });

    test('die Schemaversion steht explizit im JSON', () {
      final text = _stand().toJsonString();
      expect(text.contains('"version"'), isTrue,
          reason: 'schemaVersion muss explizit im JSON stehen');
    });

    test(
        'ein fehlendes Versionsfeld gilt als aelteste bekannte Version '
        'und wird hochgezogen', () {
      // Staende von VOR dem Versionsfeld sind Version 1. Da es jetzt einen
      // bekannten Migrationsschritt 1 -> 2 gibt, werden sie sauber
      // MIGRIERT (nicht direkt geladen, nicht getoetet).
      final roh = Map<String, Object?>.from(_stand().toJson())
        ..remove('version');
      final ladung = const SpielstandLader().ausRoh(roh);
      expect(ladung.status, SpielstandLadeStatus.migriert);
      expect(ladung.stand!.tag, 5);
      expect(ladung.rohVersion, 1);
    });
  });

  group('AV-04 — unbekannte/zu neue Version wird KLAR verworfen', () {
    test('eine hoehere Schemaversion wird NICHT still geladen', () {
      final roh = Map<String, Object?>.from(_stand().toJson())
        ..['version'] = spielstandVersion + 1;
      final ladung = const SpielstandLader().ausRoh(roh);
      expect(ladung.status, SpielstandLadeStatus.verworfen);
      expect(ladung.stand, isNull,
          reason: 'ein zu neuer Stand darf NICHT als aktuell geladen werden');
      expect(ladung.meldung, isNotNull);
      expect(ladung.meldung!.contains('Format'), isTrue);
    });

    test('eine weit hoehere Schemaversion wird ebenfalls verworfen', () {
      final roh = Map<String, Object?>.from(_stand().toJson())
        ..['version'] = 99;
      final ladung = const SpielstandLader().ausRoh(roh);
      expect(ladung.status, SpielstandLadeStatus.verworfen);
      expect(ladung.rohVersion, 99);
    });

    test('ausJsonString laedt eine hoehere Version NICHT mehr blind', () {
      // Der tolerante Einzelaufruf bleibt fuer die Feld-Ebene bestehen; die
      // VERSIONS-Politik sitzt im Lader. Beide Ergebnisse sind ausdruecklich.
      final roh = Map<String, Object?>.from(_stand().toJson())
        ..['version'] = spielstandVersion + 5;
      // Roh-Ebene: tolerant (kein Absturz).
      expect(Spielstand.fromJson(roh).tag, 5);
      // Versions-Ebene: klar verworfen.
      expect(const SpielstandLader().ausRoh(roh).ok, isFalse);
    });
  });

  group('AV-04 — Migration bekannter aelterer Versionen', () {
    // Eine Test-Migration: sie ergaenzt ein Feld und schreibt die Version
    // fort — genau das Muster, mit dem auch die naechsten Schemas testbar
    // bleiben. Heute (nur Version 1) ist die Liste leer; der Lader wird hier
    // mit einer EIGENEN Kette geprueft, um die Mechanik zu belegen.
    Map<String, Object?> einsAufZwei(Map<String, Object?> roh) => {
          ...roh,
          'neuInV2': true,
        };

    test('eine bekannte aeltere Version wird sauber hochgezogen', () {
      final alt = Map<String, Object?>.from(_stand().toJson())..['version'] = 1;
      final lader = SpielstandLader(
        zielVersion: 2,
        migrationen: [
          Migrationsschritt(
            von: 1,
            auf: 2,
            umwandeln: einsAufZwei,
            begruendung: 'Test-Migration 1 -> 2.',
          ),
        ],
      );
      final ladung = lader.ausRoh(alt);
      expect(ladung.status, SpielstandLadeStatus.migriert);
      expect(ladung.stand!.tag, 5);
      expect(ladung.rohVersion, 1);
      expect(ladung.meldung, isNotNull);
    });

    test('ohne Migrationsschritt wird eine aeltere Version verworfen', () {
      // Ein Stand der (bekannten) Version 1, aber ein Lader OHNE den Schritt
      // 1 -> 2: die Kette haengt, der Stand wird KLAR verworfen.
      final alt = Map<String, Object?>.from(_stand().toJson())..['version'] = 1;
      const lader = SpielstandLader(zielVersion: 2, migrationen: []);
      final ladung = lader.ausRoh(alt);
      expect(ladung.status, SpielstandLadeStatus.verworfen);
      expect(ladung.meldung, isNotNull);
    });

    test('eine Kette von mehreren Schritten wird der Reihe nach gelaufen', () {
      final alt = Map<String, Object?>.from(_stand().toJson())
        ..['version'] = 1; // von ganz unten hochziehen
      final lader = SpielstandLader(
        zielVersion: 3,
        migrationen: [
          Migrationsschritt(
            von: 1,
            auf: 2,
            umwandeln: einsAufZwei,
            begruendung: '1 -> 2.',
          ),
          Migrationsschritt(
            von: 2,
            auf: 3,
            umwandeln: (roh) => {...roh, 'neuInV3': 7},
            begruendung: '2 -> 3.',
          ),
        ],
      );
      final ladung = lader.ausRoh(alt);
      expect(ladung.status, SpielstandLadeStatus.migriert);
      expect(ladung.stand!.tag, 5);
    });

    test(
        'die echte Migrationsliste kennt die Schritte 1 -> 2, 2 -> 3, 3 -> 4 und 4 -> 5',
        () {
      // Wachwaechter: mit jedem Schema-Wechsel waechst die Kette — hier
      // Review 5 (OEK-03: 1 -> 2), Review 6 (GF-02: 2 -> 3), Review 11
      // (SPS-05: 3 -> 4) und ROL-06 (4 -> 5). Kein stilles Danebenlaufen.
      expect(spielstandVersion, 5);
      expect(spielstandMigrationen, hasLength(4));
      expect(spielstandMigrationen[0].von, 1);
      expect(spielstandMigrationen[0].auf, 2);
      expect(spielstandMigrationen[1].von, 2);
      expect(spielstandMigrationen[1].auf, 3);
      expect(spielstandMigrationen[2].von, 3);
      expect(spielstandMigrationen[2].auf, 4);
      expect(spielstandMigrationen[3].von, 4);
      expect(spielstandMigrationen[3].auf, 5);
    });

    test('SPS-05: Migration 3 -> 4 -> 5 ergaenzt fehlende Felder sauber', () {
      final v3 = Map<String, Object?>.from(_stand().toJson())
        ..['version'] = 3
        ..remove('raetselLetzterAufstiegSprint')
        ..remove('erledigteReviewTage')
        ..remove('teamAenderungen')
        ..remove('akademieFortschritt')
        ..remove('aktiveRolle')
        ..remove('geseheneRollenKarten');
      final ladung = const SpielstandLader().ausRoh(v3);
      expect(ladung.status, SpielstandLadeStatus.migriert);
      expect(ladung.rohVersion, 3);
      expect(ladung.stand, isNotNull);
      expect(ladung.stand!.version, 5);
      expect(ladung.stand!.raetselLetzterAufstiegSprint, -1);
      expect(ladung.stand!.erledigteReviewTage, isEmpty);
      expect(ladung.stand!.teamAenderungen.aufstockungen, isEmpty);
      expect(ladung.stand!.akademieFortschritt.aktuelleStufe, 1);
      expect(ladung.stand!.aktiveRolle, 'ceo');
      expect(ladung.stand!.geseheneRollenKarten, isEmpty);
    });

    test('ROL-06: Migration 4 -> 5 setzt aktiveRolle auf ceo und leere Karten',
        () {
      final v4 = Map<String, Object?>.from(_stand().toJson())
        ..['version'] = 4
        ..remove('aktiveRolle')
        ..remove('geseheneRollenKarten');
      final ladung = const SpielstandLader().ausRoh(v4);
      expect(ladung.status, SpielstandLadeStatus.migriert);
      expect(ladung.rohVersion, 4);
      expect(ladung.stand, isNotNull);
      expect(ladung.stand!.version, 5);
      expect(ladung.stand!.aktiveRolle, 'ceo');
      expect(ladung.stand!.geseheneRollenKarten, isEmpty);
    });
  });

  group('AV-04 — kaputter Text wird klar als unlesbar gemeldet', () {
    test('kein gueltiges JSON -> unlesbar', () {
      final ladung = const SpielstandLader().ausText('{kein json');
      expect(ladung.status, SpielstandLadeStatus.unlesbar);
      expect(ladung.stand, isNull);
    });

    test('leerer Text -> unlesbar', () {
      expect(const SpielstandLader().ausText('').status,
          SpielstandLadeStatus.unlesbar);
    });

    test('JSON ohne Objekt (Liste) -> unlesbar', () {
      expect(const SpielstandLader().ausText('[1,2,3]').status,
          SpielstandLadeStatus.unlesbar);
    });
  });

  group('AV-04 — der Lader kennt auch den Speicher', () {
    test('leerer Speicher -> leer (kein Fehler)', () async {
      final ladung =
          await const SpielstandLader().ausSpeicher(SpeicherImSpeicher());
      expect(ladung.status, SpielstandLadeStatus.leer);
      expect(ladung.stand, isNull);
    });

    test('geschriebener Stand kommt als geladen zurueck', () async {
      final s = SpeicherImSpeicher();
      await s.schreib(_stand().toJsonString());
      final ladung = await const SpielstandLader().ausSpeicher(s);
      expect(ladung.status, SpielstandLadeStatus.geladen);
      expect(ladung.stand!.tag, 5);
    });
  });
}
