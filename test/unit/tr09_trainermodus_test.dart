import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/akademie.dart';

void main() {
  group('TR-09: Trainermodus für Schulungen - Unit Tests', () {
    test('Trainermodus schaltet alle Module unabhängig von der Stufe frei', () {
      const normalFortschritt = LernpfadFortschritt(aktuelleStufe: 1);
      final alleModule = AkademieKatalog.module;

      final modulStufe1 = alleModule.firstWhere((m) => m.stufe == 1);
      final modulStufe3 = alleModule.firstWhere((m) => m.stufe == 3);

      expect(normalFortschritt.istModulFreigeschaltet(modulStufe1), isTrue);
      expect(normalFortschritt.istModulFreigeschaltet(modulStufe3), isFalse);

      final trainerFortschritt = normalFortschritt.mitTrainermodus(aktiv: true);
      expect(trainerFortschritt.trainermodusAktiv, isTrue);

      // Im Trainermodus sind ALLE Module für Unterricht und Demonstration freigeschaltet
      for (final modul in alleModule) {
        expect(
          trainerFortschritt.istModulFreigeschaltet(modul),
          isTrue,
          reason:
              'Modul ${modul.id} sollte im Trainermodus freigeschaltet sein',
        );
      }
    });

    test('LernpfadFortschritt speichert und deserialisiert trainermodusAktiv',
        () {
      final f = const LernpfadFortschritt().mitTrainermodus(aktiv: true);
      expect(f.trainermodusAktiv, isTrue);

      final json = f.toJson();
      expect(json['trainermodusAktiv'], isTrue);

      final restored = LernpfadFortschritt.fromJson(json);
      expect(restored.trainermodusAktiv, isTrue);

      final deaktiviert = restored.mitTrainermodus(aktiv: false);
      expect(deaktiviert.trainermodusAktiv, isFalse);
    });

    test('Operationen erhalten den Zustand des Trainermodus', () {
      final f = const LernpfadFortschritt().mitTrainermodus(aktiv: true);
      expect(f.mitFehlversuch('CR-001').trainermodusAktiv, isTrue);
      expect(f.mitGeloesterAufgabe('CR-001').trainermodusAktiv, isTrue);
      expect(f.mitWeiterbildungsEntscheidung().trainermodusAktiv, isTrue);
    });
  });
}
