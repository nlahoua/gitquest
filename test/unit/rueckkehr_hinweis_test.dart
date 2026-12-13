import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/rueckkehr_hinweis.dart';

void main() {
  group('Rueckkehr-Hinweise, opt-in (GP-RET-03)', () {
    test('ausgeschaltet => kein Hinweis', () {
      final h = RueckkehrHinweise.faellig(
        aktiv: false,
        aktuellerTag: 12,
        letzterTag: 5,
        insOffen: true,
        planningOffen: true,
      );
      expect(h, isNull);
    });

    test('gleicher Tag => kein Hinweis (kein Nerven)', () {
      final h = RueckkehrHinweise.faellig(
        aktiv: true,
        aktuellerTag: 7,
        letzterTag: 7,
        insOffen: true,
        planningOffen: false,
      );
      expect(h, isNull);
    });

    test('eine Entscheidung wartet => dringlichster Hinweis', () {
      final h = RueckkehrHinweise.faellig(
        aktiv: true,
        aktuellerTag: 20,
        letzterTag: 10,
        insOffen: true,
        planningOffen: true,
        firmenname: 'Acme',
      );
      expect(h, isNotNull);
      expect(h!.titel, contains('Entscheidung'));
      expect(h.text, contains('Acme'));
      expect(h.tag, 20);
    });

    test('offenes Planning => Planungs-Hinweis', () {
      final h = RueckkehrHinweise.faellig(
        aktiv: true,
        aktuellerTag: 11,
        letzterTag: 8,
        insOffen: false,
        planningOffen: true,
      );
      expect(h!.titel, contains('Planung'));
    });

    test('sonst => sanfte Einladung', () {
      final h = RueckkehrHinweise.faellig(
        aktiv: true,
        aktuellerTag: 30,
        letzterTag: 20,
        insOffen: false,
        planningOffen: false,
        firmenname: 'Acme',
      );
      expect(h!.titel, contains('wartet'));
      expect(h.text, contains('Acme'));
    });

    test('erlaubt: Default AN, explizit aus respektiert', () {
      expect(RueckkehrHinweise.erlaubt(null), isTrue);
      expect(RueckkehrHinweise.erlaubt(true), isTrue);
      expect(RueckkehrHinweise.erlaubt(false), isFalse);
    });

    test('Determinismus: gleicher Zustand => gleicher Hinweis', () {
      RueckkehrHinweis? f() => RueckkehrHinweise.faellig(
            aktiv: true,
            aktuellerTag: 15,
            letzterTag: 9,
            insOffen: false,
            planningOffen: false,
          );
      expect(f()!.text, f()!.text);
    });
  });
}
