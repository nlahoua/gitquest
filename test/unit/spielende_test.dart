import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/spielende.dart';

void main() {
  group('SE-01 · jede Partie endet garantiert (harte Grenze)', () {
    test('Normalfall: nichts passiert, solange Tag < Grenze', () {
      const e = SpielEnde(geplanteTage: 90, tag: 40, insolvent: false);
      expect(e.harteGrenze, 135); // 90 * 1.5
      expect(e.status, EndeStatus.weiter);
    });

    test('an der harten Grenze kommt der Abschluss', () {
      const e = SpielEnde(geplanteTage: 90, tag: 135, insolvent: false);
      expect(e.status, EndeStatus.abschluss);
    });

    test('knapp darunter laeuft es noch', () {
      const e = SpielEnde(geplanteTage: 90, tag: 134, insolvent: false);
      expect(e.status, EndeStatus.weiter);
    });

    test('eine gewaehrte Rettung hebt die Grenze um 10 Tage', () {
      const e = SpielEnde(
        geplanteTage: 90,
        tag: 134,
        insolvent: false,
        rettungenGehabt: 1,
      );
      expect(e.harteGrenze, 145);
      expect(e.status, EndeStatus.weiter); // 134 < 145
    });

    test('ein bereits gebauter Abschluss loest nie erneut aus', () {
      const e = SpielEnde(
        geplanteTage: 90,
        tag: 200,
        insolvent: false,
        abschlussBereits: true,
      );
      expect(e.status, EndeStatus.weiter);
    });
  });

  group('SE-02 · Rettungen wirken oder beenden ehrlich', () {
    test('erste Insolvenz bietet genau eine Rettung an', () {
      const e = SpielEnde(geplanteTage: 90, tag: 40, insolvent: true);
      expect(e.rettungFrei, isTrue);
      expect(e.status, EndeStatus.rettung);
    });

    test('zweite Insolvenz endet ehrlich (keine Rettung mehr)', () {
      const e = SpielEnde(
        geplanteTage: 90,
        tag: 40,
        insolvent: true,
        rettungenGehabt: 1,
      );
      expect(e.rettungFrei, isFalse);
      expect(e.status, EndeStatus.abschluss);
    });

    test('nach der Rettung ist die Insolvenz fachlich gedeckt', () {
      const e = SpielEnde(geplanteTage: 90, tag: 40, insolvent: true);
      final danach = e.nachRettung();
      expect(danach.rettungenGehabt, 1);
      expect(danach.insolvent, isFalse);
      expect(danach.status, EndeStatus.weiter);
    });

    test('hoechstens eine Rettung pro Partie', () {
      const e = SpielEnde(geplanteTage: 90, tag: 40, insolvent: true);
      expect(e.nachRettung().rettungFrei, isFalse);
      expect(maxRettungen, 1);
    });
  });
}
