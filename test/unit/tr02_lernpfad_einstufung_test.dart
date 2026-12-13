// TR-02: Lernpfad mit Modulen und Einstufung — Unit Tests.
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/akademie.dart';

void main() {
  group('TR-02 — Einstufungstest (AkademieEinstufung)', () {
    test('bestimmeStufe stuft 0 und 1 als Stufe 1 (Einsteiger) ein', () {
      expect(AkademieEinstufung.bestimmeStufe(richtigeAntworten: 0), equals(1));
      expect(AkademieEinstufung.bestimmeStufe(richtigeAntworten: 1), equals(1));
      expect(AkademieEinstufung.stufenTitel(1), equals('Einsteiger'));
    });

    test('bestimmeStufe stuft 2 als Stufe 2 (Fortgeschritten) ein', () {
      expect(AkademieEinstufung.bestimmeStufe(richtigeAntworten: 2), equals(2));
      expect(AkademieEinstufung.stufenTitel(2), equals('Fortgeschritten'));
    });

    test('bestimmeStufe stuft 3 als Stufe 3 (Profi) ein', () {
      expect(AkademieEinstufung.bestimmeStufe(richtigeAntworten: 3), equals(3));
      expect(AkademieEinstufung.stufenTitel(3), equals('Profi'));
    });

    test('standardAufgaben enthält 3 Aufgaben für Stufen 1, 2 und 3', () {
      final aufgaben = AkademieEinstufung.standardAufgaben;
      expect(aufgaben.length, equals(AkademieEinstufung.anzahlFragen));
      expect(aufgaben[0].stufe, equals(1));
      expect(aufgaben[1].stufe, equals(2));
      expect(aufgaben[2].stufe, equals(3));
    });
  });

  group('TR-02 — Lernpfad-Fortschritt & Freischaltung', () {
    final module = AkademieKatalog.module;
    final mod1 = AkademieKatalog.modulNachId('MOD-01')!;
    final mod2 = AkademieKatalog.modulNachId('MOD-02')!;
    final mod3 = AkademieKatalog.modulNachId('MOD-03')!;
    final mod7 = AkademieKatalog.modulNachId('MOD-07')!;

    test(
        'Initialzustand: Stufe 1 aktiv, Stufe 1 freigeschaltet, höhere gesperrt',
        () {
      const f = LernpfadFortschritt();
      expect(f.aktuelleStufe, equals(1));
      expect(f.stufenName, equals('Einsteiger'));
      expect(f.einstufungAbsolviert, isFalse);

      expect(f.istModulFreigeschaltet(mod1), isTrue);
      expect(f.istModulFreigeschaltet(mod2), isTrue);
      expect(f.istModulFreigeschaltet(mod3), isFalse);
      expect(f.istModulFreigeschaltet(mod7), isFalse);
    });

    test('Einstufung auf Stufe 2 schaltet Module der Stufe 1 und 2 frei', () {
      const initial = LernpfadFortschritt();
      final nachEinstufung = initial.mitEinstufung(stufe: 2, punkte: 2);

      expect(nachEinstufung.aktuelleStufe, equals(2));
      expect(nachEinstufung.stufenName, equals('Fortgeschritten'));
      expect(nachEinstufung.einstufungAbsolviert, isTrue);
      expect(nachEinstufung.einstufungPunkte, equals(2));

      expect(nachEinstufung.istModulFreigeschaltet(mod1), isTrue);
      expect(nachEinstufung.istModulFreigeschaltet(mod2), isTrue);
      expect(nachEinstufung.istModulFreigeschaltet(mod3), isTrue);
      expect(nachEinstufung.istModulFreigeschaltet(mod7), isFalse);
    });

    test('Einstufung auf Stufe 3 schaltet alle Module inklusive Stufe 3 frei',
        () {
      const initial = LernpfadFortschritt();
      final nachEinstufung = initial.mitEinstufung(stufe: 3, punkte: 3);

      expect(nachEinstufung.aktuelleStufe, equals(3));
      expect(nachEinstufung.stufenName, equals('Profi'));

      for (final m in module) {
        expect(nachEinstufung.istModulFreigeschaltet(m), isTrue,
            reason: 'Modul ${m.id} sollte auf Stufe 3 freigeschaltet sein');
      }
    });

    test('Einstufung verschlechtert nicht eine bereits erreichte höhere Stufe',
        () {
      const stufe2 = LernpfadFortschritt(aktuelleStufe: 2);
      final nachTest = stufe2.mitEinstufung(stufe: 1, punkte: 1);
      expect(nachTest.aktuelleStufe, equals(2));
    });

    test(
        'Lösen von Aufgaben aktualisiert Modulfortschritt und schaltet nächste Stufe frei',
        () {
      var f = const LernpfadFortschritt();
      expect(f.modulFortschritt(mod1), equals(0.0));
      expect(f.istModulAbgeschlossen(mod1), isFalse);

      // Löse alle Aufgaben von MOD-01
      for (final aufgabeId in mod1.aufgabenIds) {
        f = f.mitGeloesterAufgabe(aufgabeId, katalogModule: module);
      }
      expect(f.istModulAbgeschlossen(mod1), isTrue);
      expect(f.modulFortschritt(mod1), equals(1.0));
      expect(f.aktuelleStufe,
          equals(1)); // Noch nicht Stufe 2, da MOD-02 noch offen

      // Löse alle Aufgaben von MOD-02
      for (final aufgabeId in mod2.aufgabenIds) {
        f = f.mitGeloesterAufgabe(aufgabeId, katalogModule: module);
      }
      expect(f.istModulAbgeschlossen(mod2), isTrue);
      // Jetzt sind alle Stufe-1-Module gelöst -> automatische Stufenerhöhung auf 2!
      expect(f.aktuelleStufe, equals(2));
      expect(f.istModulFreigeschaltet(mod3), isTrue);
    });

    test('JSON Serialisierung und Deserialisierung ist verlustfrei', () {
      const f = LernpfadFortschritt(
        aktuelleStufe: 2,
        einstufungAbsolviert: true,
        einstufungPunkte: 2,
        geloesteAufgaben: {'CR-001', 'CR-008'},
        freigeschalteteModule: {'MOD-07'},
      );

      final json = f.toJson();
      final wiederhergestellt = LernpfadFortschritt.fromJson(json);

      expect(wiederhergestellt.aktuelleStufe, equals(f.aktuelleStufe));
      expect(wiederhergestellt.einstufungAbsolviert,
          equals(f.einstufungAbsolviert));
      expect(wiederhergestellt.einstufungPunkte, equals(f.einstufungPunkte));
      expect(wiederhergestellt.geloesteAufgaben, equals(f.geloesteAufgaben));
      expect(wiederhergestellt.freigeschalteteModule,
          equals(f.freigeschalteteModule));
    });
  });
}
