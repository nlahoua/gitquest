// Tests fuer den Dialog-Sperrcontroller (AV-01).
//
// Belegt die PRIORITAETS- und SPERRREGEL, die vorher ueber den Widget-Code
// verstreut war:
//   Insolvenz > Entscheidung > Ereignis > keiner, und:
//   nur Insolvenz/Abschluss sperren den manuellen Vorlauf.

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/huerden.dart';
import 'package:gitquest/spiel/dialog_controller.dart';

Huerde _huerde({HuerdenSchwere schwere = HuerdenSchwere.mittel}) => Huerde(
      day: 1,
      art: HuerdenArt.umbau,
      schwere: schwere,
      titel: 'Umbau',
      beschreibung: 'x',
      warum: 'x',
      lektion: 'x',
    );

void main() {
  const c = DialogController();

  group('AV-01 DialogController — Prioritaet', () {
    test('Insolvenz hat Vorrang vor Entscheidung und Ereignis', () {
      expect(
        c.naechster(
          insolvenzOffen: true,
          entscheidungId: 'e1',
          entscheidungDialogId: null,
          huerde: _huerde(),
        ),
        DialogArt.insolvenz,
      );
    });

    test('ohne Insolvenz gewinnt die offene Entscheidung', () {
      expect(
        c.naechster(
          insolvenzOffen: false,
          entscheidungId: 'e1',
          entscheidungDialogId: null,
          huerde: _huerde(),
        ),
        DialogArt.entscheidung,
      );
    });

    test('eine bereits GEZEIGTE Entscheidung loest keinen neuen Dialog aus',
        () {
      expect(
        c.naechster(
          insolvenzOffen: false,
          entscheidungId: 'e1',
          entscheidungDialogId: 'e1',
          huerde: _huerde(),
        ),
        DialogArt.ereignis,
      );
    });

    test('ohne Insolvenz/Entscheidung gewinnt die frische Huerde', () {
      expect(
        c.naechster(
          insolvenzOffen: false,
          entscheidungId: null,
          entscheidungDialogId: null,
          huerde: _huerde(),
        ),
        DialogArt.ereignis,
      );
    });

    test('ohne alles: keiner', () {
      expect(
        c.naechster(
          insolvenzOffen: false,
          entscheidungId: null,
          entscheidungDialogId: null,
          huerde: null,
        ),
        DialogArt.keiner,
      );
    });
  });

  group('AV-01 DialogController — Sperre des manuellen Vorlaufs', () {
    test('Insolvenz sperrt', () {
      expect(
        c.sperrtManuellenVorlauf(insolvenzOffen: true, abschlussOffen: false),
        isTrue,
      );
    });

    test('Abschluss sperrt', () {
      expect(
        c.sperrtManuellenVorlauf(insolvenzOffen: false, abschlussOffen: true),
        isTrue,
      );
    });

    test('ohne blockierenden Dialog laeuft der Vorlauf', () {
      expect(
        c.sperrtManuellenVorlauf(insolvenzOffen: false, abschlussOffen: false),
        isFalse,
      );
    });
  });

  group('AV-01 DialogController — Determinismus (SIM-01)', () {
    test('gleiche Eingaben -> gleicher Ausgang', () {
      final a = c.naechster(
        insolvenzOffen: false,
        entscheidungId: 'e1',
        entscheidungDialogId: null,
        huerde: _huerde(),
      );
      final b = c.naechster(
        insolvenzOffen: false,
        entscheidungId: 'e1',
        entscheidungDialogId: null,
        huerde: _huerde(),
      );
      expect(a, b);
    });
  });
}
