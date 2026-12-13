// TR-03: Lernkarte vor dem Üben — Unit Tests.
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/akademie.dart';

void main() {
  group('TR-03 — Lernkarte vor dem Üben (ModulLernkarte)', () {
    final module = AkademieKatalog.module;

    test('Jedes Modul im Katalog besitzt eine vollständige Lernkarte', () {
      expect(module, isNotEmpty);

      for (final m in module) {
        final karte = m.lernkarte;
        expect(karte, isNotNull,
            reason: 'Modul ${m.id} (${m.titel}) muss eine Lernkarte haben');

        expect(karte!.titel, isNotEmpty);
        expect(karte.zusammenfassung, isNotEmpty);

        expect(karte.kernpunkte.length, greaterThanOrEqualTo(2),
            reason: 'Modul ${m.id} muss mindestens 2 Kernpunkte haben');
        for (final k in karte.kernpunkte) {
          expect(k, isNotEmpty);
        }

        expect(karte.codeBeispiel.length, greaterThanOrEqualTo(2),
            reason: 'Modul ${m.id} muss ein mehrzeiliges Code-Beispiel haben');
        for (final z in karte.codeBeispiel) {
          expect(z, isNotEmpty);
        }

        expect(
          ['python', 'dart', 'javascript', 'git'],
          contains(karte.beispielSprache),
          reason:
              'Sprache ${karte.beispielSprache} in ${m.id} muss gültig sein',
        );

        expect(karte.typischeFallen.length, greaterThanOrEqualTo(2),
            reason: 'Modul ${m.id} muss mindestens 2 typische Fallen nennen');
        for (final f in karte.typischeFallen) {
          expect(f, isNotEmpty);
        }

        expect(karte.praxistipp, isNotEmpty);
      }
    });

    test('Lernkarten decken verschiedene Stufen und Themen passend ab', () {
      final mod1 = AkademieKatalog.modulNachId('MOD-01')!;
      expect(mod1.lernkarte!.titel, contains('Variablen'));
      expect(mod1.lernkarte!.codeBeispiel.join('\n'), contains('summe'));

      final mod6 = AkademieKatalog.modulNachId('MOD-06')!;
      expect(mod6.lernkarte!.beispielSprache, equals('git'));
      expect(mod6.lernkarte!.codeBeispiel.join('\n'), contains('git'));

      final mod7 = AkademieKatalog.modulNachId('MOD-07')!;
      expect(mod7.lernkarte!.typischeFallen.join(' '), contains('!'));
    });
  });
}
