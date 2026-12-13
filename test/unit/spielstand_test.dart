// Tests fuer den Spielstand — Serialisierung, Wiederherstellen, Speicher.
//
// HINWEIS zur Umgebung: `flutter test` bricht in diesem Container mit einem
// WebSocket-502 ab. Die headless-Pruefung liegt deshalb in
// `tool/spielstand_guard_check.dart` (per `dart run`). Diese Datei ist der
// reguläre flutter_test-Weg und laeuft dort, wo der Test-Host funktioniert.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/backlog.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/entscheidung.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/planung.dart';
import 'package:gitquest/core/planung_zyklus.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/scrum.dart';
import 'package:gitquest/core/spielstand.dart';

/// Baut eine realistisch angespielte Partie.
({Firma firma, PlanungsZyklus zyklus}) _partie() {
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
  for (int t = 1; t <= 9; t++) {
    firma.engine.apply(SimEvent(t, EventType.featureMerged, 'Feature $t', 2));
    firma.engine.closeDay(t);
  }
  final e = EntscheidungsKatalog.featureOderRefactoring(3, 'Feature 3');
  firma.engine.entscheide(e, 'jetzt-mergen');
  firma.engine.halteZeremonieAb(const Zeremonie(
    tag: 5,
    art: ZeremonieArt.retro,
    titel: 'Retro',
    leitung: 'Team',
    zweck: 'x',
  ));

  final s1 = firma.scrum.sprints[0];
  final arch = Backlog.finde('architektur')!;
  final ui = Backlog.finde('ui-geruest')!;
  zyklus.setzeEntwurf(s1.nummer, zyklus.entwurf(s1.nummer).mitZug(arch));
  zyklus.setzeEntwurf(s1.nummer, zyklus.entwurf(s1.nummer).mitZug(ui));
  zyklus.markiereFertig(s1.nummer);

  final plan = zyklus.entwurf(s1.nummer);
  final gate = firma.engine.beurteileSprint(plan);
  zyklus.setzeUrteil(s1.nummer, gate);
  zyklus.verbucheReviewErgebnis(s1.nummer, gate);
  zyklus.setzeErgebnis(s1.nummer, 'Sprint im Rahmen: 16/32 P');
  zyklus.markiereReviewGebucht(s1.nummer);
  zyklus.uebernimmErfahrung(s1.nummer, plan.gezogen);

  final s2 = firma.scrum.sprints[1];
  zyklus.markiereUebersprungen(s2.nummer);
  return (firma: firma, zyklus: zyklus);
}

Spielstand _standAus(({Firma firma, PlanungsZyklus zyklus}) p) =>
    Spielstand.aus(
      firmenname: 'Testfirma GmbH',
      projektart: Projektart.software,
      startKapital: 50000,
      projektTage: 90,
      sprintTage: 10,
      mitDailies: false,
      mitTutorial: false,
      tag: 9,
      phaseIndex: 2,
      firma: p.firma,
      zyklus: p.zyklus,
      offeneEntscheidungen: const ['bug-9-Bug #9'],
    );

void main() {
  group('Spielstand — Round-Trip', () {
    test('toJson/fromJson sind verlustfrei fuer den Kern', () {
      final quelle = _partie();
      final stand = _standAus(quelle);
      final zurueck = Spielstand.ausJsonString(stand.toJsonString())!;

      final f1 = stand.firmaWiederherstellen();
      final f2 = zurueck.firmaWiederherstellen();
      expect(f2.kapital, f1.kapital);
      expect(f2.qualitaet, f1.qualitaet);
      expect(f2.schulden, f1.schulden);
      expect(f2.offeneBugs, f1.offeneBugs);
      expect(f2.merges, f1.merges);
      expect(f2.projektTage, f1.projektTage);
      expect(f2.sprintAnzahl, f1.sprintAnzahl);
    });

    test('toJson/fromJson sind verlustfrei fuer den Zyklus', () {
      final quelle = _partie();
      final stand = _standAus(quelle);
      final zurueck = Spielstand.ausJsonString(stand.toJsonString())!;

      final z1 = quelle.zyklus;
      final z2 = zurueck.zyklusWiederherstellen();
      final s1 = quelle.firma.scrum.sprints[0].nummer;
      final s2 = quelle.firma.scrum.sprints[1].nummer;

      expect(z2.entwurf(s1).gezogeneIds, z1.entwurf(s1).gezogeneIds);
      expect(z2.fertig(s1), isTrue);
      expect(z2.uebersprungen(s2), isTrue);
      expect(z2.reviewGebucht(s1), isTrue);
      expect(z2.ergebnis(s1), z1.ergebnis(s1));
      expect(z2.beleg.length, z1.beleg.length);
      expect(z2.erledigt.length, z1.erledigt.length);
    });

    test('Zeiger und offene Entscheidung ueberleben', () {
      final stand = _standAus(_partie());
      final zurueck = Spielstand.ausJsonString(stand.toJsonString())!;
      expect(zurueck.tag, 9);
      expect(zurueck.phaseIndex, 2);
      expect(zurueck.offeneEntscheidungen, ['bug-9-Bug #9']);
    });

    test('eine bereits getroffene Entscheidung bleibt beantwortet', () {
      final stand = _standAus(_partie());
      final zurueck = Spielstand.ausJsonString(stand.toJsonString())!;
      final firma = zurueck.firmaWiederherstellen();
      final e = EntscheidungsKatalog.featureOderRefactoring(3, 'Feature 3');
      expect(firma.engine.entscheide(e, 'jetzt-mergen'), isFalse);
    });
  });

  group('Spielstand — Robustheit', () {
    test('unbekanntes Feld bricht nicht', () {
      final stand = _standAus(_partie());
      final map = Map<String, Object?>.from(stand.toJson())
        ..['zukunftsFeld'] = {
          'tief': [1, 2, 3]
        };
      final gelesen = Spielstand.fromJson(map);
      expect(gelesen.tag, stand.tag);
    });

    test('fehlendes Feld faellt auf Default', () {
      final stand = _standAus(_partie());
      final klein = Map<String, Object?>.from(stand.toJson())
        ..remove('kapital')
        ..remove('entwuerfe');
      final gelesen = Spielstand.fromJson(klein);
      expect(gelesen.tag, stand.tag);
      expect(gelesen.kapital, 10000);
      expect(gelesen.entwuerfe, isEmpty);
    });

    test('falscher Typ wird best-effort gelesen', () {
      final stand = _standAus(_partie());
      final falsch = Map<String, Object?>.from(stand.toJson())
        ..['tag'] = 'kein int'
        ..['projektart'] = 42;
      final gelesen = Spielstand.fromJson(falsch);
      expect(gelesen.tag, 0);
      expect(gelesen.projektart, Projektart.software);
    });

    test('kaputter JSON-Text liefert null, keine Exception', () {
      expect(Spielstand.ausJsonString('{kein json'), isNull);
      expect(Spielstand.ausJsonString('[1,2]'), isNull);
    });
  });

  group('SpielstandSpeicher', () {
    test('SpeicherImSpeicher: schreib/lies/loesch', () async {
      final s = SpeicherImSpeicher();
      expect(await s.lies(), isNull);
      await s.schreib('{"a":1}');
      expect(await s.lies(), '{"a":1}');
      await s.loesch();
      expect(await s.lies(), isNull);
    });

    test('DateiSpielstand: schreib/lies/loesch ausserhalb des Repos', () async {
      final tmp = await Directory.systemTemp.createTemp('gq_stand_test_');
      addTearDown(() async {
        if (await tmp.exists()) await tmp.delete(recursive: true);
      });
      final s = DateiSpielstand('${tmp.path}/stand.json');
      expect(await s.lies(), isNull);
      final stand = _standAus(_partie());
      await s.schreib(stand.toJsonString());
      final gelesen = await s.lies();
      expect(gelesen, isNotNull);
      expect(Spielstand.ausJsonString(gelesen!)!.tag, stand.tag);
      await s.loesch();
      expect(await s.lies(), isNull);
    });

    test('ein Neues-Spiel loescht den Stand', () async {
      final s = SpeicherImSpeicher();
      await s.schreib(_standAus(_partie()).toJsonString());
      expect(await s.lies(), isNotNull);
      await s.loesch(); // das ist "Neues Spiel"
      expect(await s.lies(), isNull);
    });
  });

  group('Fortsetzbarkeit — Direkteinstieg nur bei laufendem Projekt', () {
    test('eine laufende Partie ist fortsetzbar', () {
      expect(_standAus(_partie()).fortsetzbar, isTrue);
    });

    test('das Projektende ist NICHT fortsetzbar', () {
      final stand = _standAus(_partie());
      final beendet = Spielstand.fromJson(
        Map<String, Object?>.from(stand.toJson())
          ..['tag'] = stand.engineProjektTage
          ..['engineProjektTage'] = stand.engineProjektTage,
      );
      expect(beendet.fortsetzbar, isFalse);
    });

    test('der letzte laufende Tag ist noch fortsetzbar', () {
      final stand = _standAus(_partie());
      final letzterTag = Spielstand.fromJson(
        Map<String, Object?>.from(stand.toJson())
          ..['tag'] = stand.engineProjektTage - 1,
      );
      expect(letzterTag.fortsetzbar, isTrue);
    });

    test('eine durch Huerden verlaengerte Periode bleibt fortsetzbar', () {
      final stand = _standAus(_partie());
      final verlaengert = Spielstand.fromJson(
        Map<String, Object?>.from(stand.toJson())
          ..['tag'] = 95
          ..['engineProjektTage'] = 110,
      );
      expect(verlaengert.fortsetzbar, isTrue);
    });

    test('fortsetzbar ueberlebt den Speicher-Round-Trip', () async {
      final s = SpeicherImSpeicher();
      await s.schreib(_standAus(_partie()).toJsonString());
      final gelesen = Spielstand.ausJsonString((await s.lies())!);
      expect(gelesen!.fortsetzbar, isTrue);
    });
  });

  group('SICHERHEIT — das LLM-Token ist nie im Spielstand', () {
    test('kein Token-Feld und kein Token-Schluessel im JSON', () {
      final json = _standAus(_partie()).toJson();
      expect(json.containsKey('token'), isFalse);
      expect(json.containsKey('llmToken'), isFalse);
      expect(json.containsKey('apiKey'), isFalse);
      expect(json.containsKey('authorization'), isFalse);
    });

    test('der Text nennt keine Geheimnis-Begriffe', () {
      final text = _standAus(_partie()).toJsonString().toLowerCase();
      expect(text.contains('"token"'), isFalse);
      expect(text.contains('apikey'), isFalse);
      expect(text.contains('bearer'), isFalse);
    });
  });
}
