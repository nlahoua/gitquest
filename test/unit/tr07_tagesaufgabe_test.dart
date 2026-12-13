import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/akademie.dart';

void main() {
  group('TR-07: Aufgabe des Tages - Unit Tests', () {
    test('AkademieTagesAufgabe ist deterministisch für dasselbe Datum (SIM-01)',
        () {
      final datum = DateTime(2026, 10, 21);
      final r1 = AkademieTagesAufgabe.fuerDatum(datum);
      final r2 = AkademieTagesAufgabe.fuerDatum(datum);

      expect(r1.id, equals(r2.id));
      expect(r1.thema, equals(r2.thema));
      expect(r1.frage, equals(r2.frage));
    });

    test('Unterschiedliche Daten liefern unterschiedliche Aufgaben', () {
      final d1 = DateTime(2026, 10, 21);
      final d2 = DateTime(2026, 10, 22);

      final r1 = AkademieTagesAufgabe.fuerDatum(d1);
      final r2 = AkademieTagesAufgabe.fuerDatum(d2);

      // Streuung über aufeinanderfolgende Tage
      expect(r1.id, isNot(equals(r2.id)));
    });

    test('Datumsformatierung und Schlüsselgenerierung', () {
      final d = DateTime(2026, 10, 21);
      expect(AkademieTagesAufgabe.datumsSchluessel(d), equals('2026-10-21'));
      expect(AkademieTagesAufgabe.formatiertesDatum(d),
          equals('21. Oktober 2026'));
    });

    test(
        'LernpfadFortschritt verfolgt gelöste Tagesaufgaben und schaltet Abzeichen frei',
        () {
      final datum = DateTime(2026, 10, 21);
      final aufgabe = AkademieTagesAufgabe.fuerDatum(datum);

      var f = const LernpfadFortschritt();
      expect(f.istTagesAufgabeGeloest(datum), isFalse);
      expect(f.anzahlGeloesteTagesAufgaben, equals(0));

      final abzeichenVorher =
          AkademieAbzeichenKatalog.alle.where((a) => a.istFreigeschaltet(f));
      expect(abzeichenVorher.any((a) => a.id == 'tages-champion'), isFalse);

      // Tagesaufgabe lösen
      f = f.mitGeloesterTagesAufgabe(datum, aufgabe.id);
      expect(f.istTagesAufgabeGeloest(datum), isTrue);
      expect(f.anzahlGeloesteTagesAufgaben, equals(1));
      expect(f.istAufgabeGeloest(aufgabe.id), isTrue);

      final abzeichenNachher =
          AkademieAbzeichenKatalog.alle.where((a) => a.istFreigeschaltet(f));
      expect(abzeichenNachher.any((a) => a.id == 'tages-champion'), isTrue);
    });

    test('JSON-Serialisierung sichert geloesteTagesAufgaben', () {
      final datum = DateTime(2026, 10, 21);
      final f =
          const LernpfadFortschritt().mitGeloesterTagesAufgabe(datum, 'CR-001');

      final json = f.toJson();
      expect(json['geloesteTagesAufgaben'], contains('2026-10-21'));

      final restored = LernpfadFortschritt.fromJson(json);
      expect(restored.istTagesAufgabeGeloest(datum), isTrue);
      expect(restored.anzahlGeloesteTagesAufgaben, equals(1));
    });
  });
}
