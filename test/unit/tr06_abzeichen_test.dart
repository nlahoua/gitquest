import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/akademie.dart';

void main() {
  group('TR-06: Abzeichen und Fortschrittskarte - Unit Tests', () {
    test('AkademieAbzeichenKatalog enthält alle 12 Kernabzeichen', () {
      final alle = AkademieAbzeichenKatalog.alle;
      expect(alle.length, greaterThanOrEqualTo(12));

      final ids = alle.map((a) => a.id).toSet();
      expect(ids, contains('einstufung-absolviert'));
      expect(ids, contains('modul-1-meister'));
      expect(ids, contains('modul-2-meister'));
      expect(ids, contains('modul-3-meister'));
      expect(ids, contains('modul-4-meister'));
      expect(ids, contains('modul-5-meister'));
      expect(ids, contains('modul-6-meister'));
      expect(ids, contains('modul-7-meister'));
      expect(ids, contains('stufe-2-erreicht'));
      expect(ids, contains('stufe-3-erreicht'));
      expect(ids, contains('fehler-bezwinger'));
      expect(ids, contains('akademie-absolvent'));
    });

    test('Initialzustand: Keine Abzeichen freigeschaltet', () {
      const f = LernpfadFortschritt();
      final freigeschaltet =
          AkademieAbzeichenKatalog.alle.where((a) => a.istFreigeschaltet(f));
      expect(freigeschaltet, isEmpty);
      expect(f.anzahlGeloesteAufgaben, equals(0));
      expect(f.anzahlAbgeschlosseneModule(AkademieKatalog.module), equals(0));
      expect(f.gesamtFortschritt(AkademieKatalog.module), equals(0.0));
    });

    test(
        'Einstufung schaltet Einstufungs-Pionier und ggf. Stufen-Abzeichen frei',
        () {
      const f0 = LernpfadFortschritt();
      final fStufe1 = f0.mitEinstufung(stufe: 1, punkte: 1);
      final abzeichen1 = AkademieAbzeichenKatalog.alle
          .where((a) => a.istFreigeschaltet(fStufe1))
          .toList();
      expect(abzeichen1.map((a) => a.id), contains('einstufung-absolviert'));
      expect(abzeichen1.map((a) => a.id), isNot(contains('stufe-2-erreicht')));

      final fStufe2 = f0.mitEinstufung(stufe: 2, punkte: 2);
      final abzeichen2 = AkademieAbzeichenKatalog.alle
          .where((a) => a.istFreigeschaltet(fStufe2))
          .toList();
      expect(abzeichen2.map((a) => a.id), contains('einstufung-absolviert'));
      expect(abzeichen2.map((a) => a.id), contains('stufe-2-erreicht'));

      final fStufe3 = f0.mitEinstufung(stufe: 3, punkte: 3);
      final abzeichen3 = AkademieAbzeichenKatalog.alle
          .where((a) => a.istFreigeschaltet(fStufe3))
          .toList();
      expect(abzeichen3.map((a) => a.id),
          containsAll(['stufe-2-erreicht', 'stufe-3-erreicht']));
    });

    test('Lösen aller Aufgaben von Modul 1 schaltet Variablen-Meister frei',
        () {
      final mod1 = AkademieKatalog.modulNachId('MOD-01')!;
      var f = const LernpfadFortschritt();

      // Teilweise lösen
      f = f.mitGeloesterAufgabe(mod1.aufgabenIds.first);
      expect(f.istModulAbgeschlossen(mod1), isFalse);

      final abzeichenVorher =
          AkademieAbzeichenKatalog.alle.where((a) => a.istFreigeschaltet(f));
      expect(abzeichenVorher.any((a) => a.id == 'modul-1-meister'), isFalse);

      // Alle Aufgaben lösen
      for (final id in mod1.aufgabenIds) {
        f = f.mitGeloesterAufgabe(id);
      }
      expect(f.istModulAbgeschlossen(mod1), isTrue);

      final abzeichenNachher =
          AkademieAbzeichenKatalog.alle.where((a) => a.istFreigeschaltet(f));
      expect(abzeichenNachher.any((a) => a.id == 'modul-1-meister'), isTrue);
    });

    test('Wiederholter Fehler schaltet Fehler-Bezwinger frei', () {
      // Fehler aufnehmen
      var f = const LernpfadFortschritt().mitFehlversuch('CR-001');
      expect(f.wiederholteFehlerAnzahl, equals(0));

      final abzeichenVor =
          AkademieAbzeichenKatalog.alle.where((a) => a.istFreigeschaltet(f));
      expect(abzeichenVor.any((a) => a.id == 'fehler-bezwinger'), isFalse);

      // Fehler erfolgreich wiederholen und lösen
      f = f.mitGeloesterAufgabe('CR-001');
      expect(f.wiederholteFehlerAnzahl, equals(1));

      final abzeichenNach =
          AkademieAbzeichenKatalog.alle.where((a) => a.istFreigeschaltet(f));
      expect(abzeichenNach.any((a) => a.id == 'fehler-bezwinger'), isTrue);
    });

    test(
        'LernpfadFortschritt speichert und deserialisiert wiederholteFehlerAnzahl',
        () {
      const f = LernpfadFortschritt(
        aktuelleStufe: 2,
        geloesteAufgaben: {'CR-001'},
        wiederholteFehlerAnzahl: 3,
      );

      final json = f.toJson();
      expect(json['wiederholteFehlerAnzahl'], equals(3));

      final restored = LernpfadFortschritt.fromJson(json);
      expect(restored.wiederholteFehlerAnzahl, equals(3));
    });
  });
}
