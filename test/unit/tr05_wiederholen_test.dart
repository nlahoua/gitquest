import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/akademie.dart';

void main() {
  group('TR-05: Wiederholen, was schiefging - Unit Tests', () {
    test('Initialzustand: Fehlerstapel ist leer', () {
      const f = LernpfadFortschritt();
      expect(f.fehlerStapel, isEmpty);
      expect(f.anzahlFehler, equals(0));
      expect(f.hatFehler, isFalse);
      expect(f.fehlerAufgaben, isEmpty);
      expect(f.istImFehlerStapel('CR-001'), isFalse);
    });

    test('mitFehlversuch nimmt Aufgaben in den Fehlerstapel auf', () {
      const f0 = LernpfadFortschritt();
      final f1 = f0.mitFehlversuch('CR-001');

      expect(f1.fehlerStapel, contains('CR-001'));
      expect(f1.anzahlFehler, equals(1));
      expect(f1.hatFehler, isTrue);
      expect(f1.istImFehlerStapel('CR-001'), isTrue);

      // Duplikat hinzufügen führt nicht zu doppelter Zählung
      final f2 = f1.mitFehlversuch('CR-001');
      expect(f2.anzahlFehler, equals(1));

      // Weitere Aufgabe hinzufügen
      final f3 = f2.mitFehlversuch('CR-008');
      expect(f3.anzahlFehler, equals(2));
      expect(f3.fehlerStapel, containsAll(['CR-001', 'CR-008']));
    });

    test('fehlerAufgaben liefert echte CodeRaetsel aus dem Katalog', () {
      final f = const LernpfadFortschritt()
          .mitFehlversuch('CR-001')
          .mitFehlversuch('CR-015');

      final aufgaben = f.fehlerAufgaben;
      expect(aufgaben.length, equals(2));
      expect(aufgaben.any((r) => r.id == 'CR-001'), isTrue);
      expect(aufgaben.any((r) => r.id == 'CR-015'), isTrue);
    });

    test('mitGeloesterAufgabe entfernt die Aufgabe aus dem Fehlerstapel', () {
      final fMitFehlern = const LernpfadFortschritt()
          .mitFehlversuch('CR-001')
          .mitFehlversuch('CR-008');
      expect(fMitFehlern.anzahlFehler, equals(2));

      // Erste Aufgabe erfolgreich gelöst
      final fTeilGeloest = fMitFehlern.mitGeloesterAufgabe('CR-001');
      expect(fTeilGeloest.istAufgabeGeloest('CR-001'), isTrue);
      expect(fTeilGeloest.istImFehlerStapel('CR-001'), isFalse);
      expect(fTeilGeloest.istImFehlerStapel('CR-008'), isTrue);
      expect(fTeilGeloest.anzahlFehler, equals(1));

      // Zweite Aufgabe gelöst -> Stapel komplett leer
      final fAllesGeloest = fTeilGeloest.mitGeloesterAufgabe('CR-008');
      expect(fAllesGeloest.anzahlFehler, equals(0));
      expect(fAllesGeloest.hatFehler, isFalse);
    });

    test('JSON-Serialisierung speichert und lädt Fehlerstapel korrekt', () {
      const orig = LernpfadFortschritt(
        aktuelleStufe: 2,
        einstufungAbsolviert: true,
        einstufungPunkte: 2,
        geloesteAufgaben: {'CR-001'},
        freigeschalteteModule: {'MOD-01', 'MOD-02'},
        fehlerStapel: {'CR-014', 'CR-021'},
      );

      final json = orig.toJson();
      expect(json['fehlerStapel'], isA<List>());
      expect((json['fehlerStapel'] as List).cast<String>(),
          containsAll(['CR-014', 'CR-021']));

      final geladen = LernpfadFortschritt.fromJson(json);
      expect(geladen.aktuelleStufe, equals(2));
      expect(geladen.fehlerStapel, containsAll(['CR-014', 'CR-021']));
      expect(geladen.anzahlFehler, equals(2));
      expect(geladen.istImFehlerStapel('CR-014'), isTrue);
    });

    test(
        'JSON-Deserialisierung toleriert fehlenden fehlerStapel (Abwärtskompatibilität)',
        () {
      final legacyJson = {
        'aktuelleStufe': 1,
        'einstufungAbsolviert': false,
        'einstufungPunkte': 0,
        'geloesteAufgaben': ['CR-001'],
        'freigeschalteteModule': ['MOD-01'],
      };

      final geladen = LernpfadFortschritt.fromJson(legacyJson);
      expect(geladen.fehlerStapel, isEmpty);
      expect(geladen.anzahlFehler, equals(0));
      expect(geladen.hatFehler, isFalse);
    });
  });
}
