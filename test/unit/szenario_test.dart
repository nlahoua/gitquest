import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/szenario.dart';

void main() {
  group('Szenario-Bibliothek (GP-RET-06)', () {
    test('es gibt mindestens vier Szenarien mit eigenen Kennungen', () {
      expect(SzenarioKatalog.alle.length, greaterThanOrEqualTo(4));
      final ids = SzenarioKatalog.alle.map((s) => s.id).toSet();
      expect(ids.length, SzenarioKatalog.alle.length,
          reason: 'Kennungen muessen eindeutig sein');
    });

    test('jedes Szenario traegt Titel, Beschreibung und Lehre', () {
      for (final s in SzenarioKatalog.alle) {
        expect(s.titel.isNotEmpty, isTrue);
        expect(s.beschreibung.length, greaterThan(20));
        expect(s.lehre.isNotEmpty, isTrue);
      }
    });

    test('die Szenarien decken mehrere Projektarten ab', () {
      final arten = SzenarioKatalog.alle.map((s) => s.art).toSet();
      expect(arten.length, greaterThanOrEqualTo(3));
      expect(arten, contains(Projektart.software));
    });

    test('jedes Szenario baut einen echten Kundenauftrag', () {
      for (final s in SzenarioKatalog.alle) {
        final a = s.auftrag;
        expect(a.forderungen.isNotEmpty, isTrue,
            reason: '${s.titel}: Auftrag ohne Forderungen');
        expect(a.auftragsPunkte, greaterThan(0),
            reason: '${s.titel}: Auftrag ohne Punkte');
      }
    });

    test('jedes Szenario baut einen Vertrag mit Rollen', () {
      for (final s in SzenarioKatalog.alle) {
        final v = s.vertrag;
        expect(v.team.isNotEmpty, isTrue,
            reason: '${s.titel}: Vertrag ohne Team');
        expect(v.abrechnung, s.abrechnung);
      }
    });

    test('jedes Szenario hat einen gueltigen Scrum-Plan', () {
      for (final s in SzenarioKatalog.alle) {
        expect(s.plan.sprints.isNotEmpty, isTrue);
        expect(s.plan.sprints.first.startTag, 1);
      }
    });

    test('nachId findet bekannte Szenarien, unbekannte => null', () {
      expect(SzenarioKatalog.nachId('erstes-produkt'), isNotNull);
      expect(SzenarioKatalog.nachId('gibt-es-nicht'), isNull);
    });

    test('Determinismus: gleiches Szenario => gleicher Auftrag', () {
      final s = SzenarioKatalog.einstieg;
      expect(s.auftrag.auftragsPunkte, s.auftrag.auftragsPunkte);
      expect(s.vertrag.team.length, s.vertrag.team.length);
    });
  });
}
