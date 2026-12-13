import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firmenfortsetzung.dart';

void main() {
  EngineState st({double kapital = 10000, double ruf = 50, double q = 60}) =>
      EngineState(capital: kapital, reputation: ruf, quality: q);

  group('Firma ueberlebt das Projekt (GP-RET-01)', () {
    test('guter Ruf: die Firma bekommt einen Folgeauftrag', () {
      final f = Firmenfortsetzung(stand: st(ruf: 60));
      expect(f.hatFolgeauftrag, isTrue);
      final a = f.naechsterAuftrag();
      expect(a, isNotNull);
      expect(a!.umfangPunkte, greaterThan(24));
      expect(a.startKapital, greaterThanOrEqualTo(5000));
    });

    test('schlechter Ruf: kein Folgeauftrag, aber die Firma lebt', () {
      final f = Firmenfortsetzung(stand: st(ruf: 30));
      expect(f.hatFolgeauftrag, isFalse);
      expect(f.naechsterAuftrag(), isNull);
      expect(f.uebergabeText(), contains('überlebt'));
    });

    test('Buero-Stufe waechst mit Ruf und Kapital', () {
      expect(
        Firmenfortsetzung(stand: st(kapital: 5000, ruf: 50))
            .erreichteBueroStufe,
        BueroStufe.garage,
      );
      expect(
        Firmenfortsetzung(stand: st(kapital: 20000, ruf: 60))
            .erreichteBueroStufe,
        BueroStufe.buero,
      );
      expect(
        Firmenfortsetzung(stand: st(kapital: 40000, ruf: 75))
            .erreichteBueroStufe,
        BueroStufe.etage,
      );
      expect(
        Firmenfortsetzung(stand: st(kapital: 70000, ruf: 90))
            .erreichteBueroStufe,
        BueroStufe.campus,
      );
    });

    test('mehr abgeschlossene Projekte => groesserer Auftrag', () {
      final eins =
          Firmenfortsetzung(stand: st(ruf: 70), abgeschlosseneProjekte: 1)
              .naechsterAuftrag()!;
      final drei =
          Firmenfortsetzung(stand: st(ruf: 70), abgeschlosseneProjekte: 3)
              .naechsterAuftrag()!;
      expect(drei.umfangPunkte, greaterThan(eins.umfangPunkte));
      expect(drei.tage, greaterThan(eins.tage));
    });

    test('der uebergabeText nennt Buero, Team und Auftrag', () {
      final f = Firmenfortsetzung(stand: st(kapital: 20000, ruf: 60));
      final t = f.uebergabeText();
      expect(t, contains('macht weiter'));
      expect(t, contains('Punkte'));
    });

    test('Determinismus: gleicher Zustand => gleicher Auftrag', () {
      final a = Firmenfortsetzung(stand: st(ruf: 65)).naechsterAuftrag()!;
      final b = Firmenfortsetzung(stand: st(ruf: 65)).naechsterAuftrag()!;
      expect(a.umfangPunkte, b.umfangPunkte);
      expect(a.startKapital, b.startKapital);
      expect(a.tage, b.tage);
    });
  });
}
