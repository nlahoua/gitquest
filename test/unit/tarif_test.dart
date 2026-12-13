import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/tarif.dart';

void main() {
  group('Free/Paid-Regeln (GP-PAY-01/02/03/05/09/10)', () {
    test('Free erlaubt genau einen Slot, Team mehrere', () {
      expect(TarifRegeln.slotsFuer(Tarif.frei), 1);
      expect(TarifRegeln.slotsFuer(Tarif.team), greaterThan(1));
    });

    test('Retro-Export und Projekt-Verlauf sind Team-Funktionen', () {
      expect(TarifRegeln.retroExportErlaubt(Tarif.frei), isFalse);
      expect(TarifRegeln.retroExportErlaubt(Tarif.team), isTrue);
      expect(TarifRegeln.projektVerlaufErlaubt(Tarif.frei), isFalse);
      expect(TarifRegeln.projektVerlaufErlaubt(Tarif.team), isTrue);
    });

    test('KEIN Paywall im ersten Projekt (Aktivierung bleibt frei)', () {
      for (final m in PaywallMoment.values) {
        final faellig = TarifRegeln.momentFaellig(
          tarif: Tarif.frei,
          moment: m,
          abgeschlosseneProjekte: 0,
          slotAnzahl: 0,
        );
        expect(faellig, isFalse,
            reason: '${m.titel} darf vor dem ersten Projekt nicht kommen');
      }
    });

    test('nach dem ersten Projekt wird der Paywall faellig', () {
      expect(
        TarifRegeln.momentFaellig(
          tarif: Tarif.frei,
          moment: PaywallMoment.nachErstemProjekt,
          abgeschlosseneProjekte: 1,
          slotAnzahl: 1,
        ),
        isTrue,
      );
    });

    test('beim Bezahl-Tarif gibt es keinen Paywall', () {
      for (final m in PaywallMoment.values) {
        expect(
          TarifRegeln.momentFaellig(
            tarif: Tarif.team,
            moment: m,
            abgeschlosseneProjekte: 5,
            slotAnzahl: 3,
          ),
          isFalse,
        );
      }
    });

    test('14-Tage-Testphase ab dem ersten Report', () {
      expect(
        TarifRegeln.trialEnde(tarif: Tarif.frei, ersteReportTag: 10),
        24,
      );
      expect(
        TarifRegeln.trialLaeuft(tarif: Tarif.frei, ersteReportTag: 10, tag: 20),
        isTrue,
      );
      expect(
        TarifRegeln.trialLaeuft(tarif: Tarif.frei, ersteReportTag: 10, tag: 25),
        isFalse,
      );
      // Ohne Report laeuft keine Testphase.
      expect(
        TarifRegeln.trialEnde(tarif: Tarif.frei, ersteReportTag: -1),
        isNull,
      );
      // Bezahl-Tarif braucht keine Testphase.
      expect(
        TarifRegeln.trialEnde(tarif: Tarif.team, ersteReportTag: 5),
        isNull,
      );
    });

    test('jeder Paywall-Moment nennt den NUTZEN, nicht den Preis', () {
      for (final m in PaywallMoment.values) {
        final text = TarifRegeln.nutzenText(m);
        expect(text.length, greaterThan(20));
        expect(text.contains('EUR'), isFalse,
            reason: 'Der Nutzen-Text nennt keinen Preis');
        expect(text.toUpperCase().contains('ABO'), isFalse);
      }
    });

    test(
        'TAR-01: Solange kein Tarif kaufbar ist, bleiben Angebot und Badge leer',
        () {
      expect(TarifRegeln.gruendungsAngebot(), isEmpty);
      expect(TarifRegeln.gruendungsBadge(Tarif.founding), isEmpty);
      expect(TarifRegeln.gruendungsBadge(Tarif.frei), isEmpty);
    });

    test('Datenschutz-Zusage ist konkret und ohne Tracking-Versprechen-Luege',
        () {
      expect(DatenschutzZusage.punkte.length, greaterThanOrEqualTo(3));
      expect(DatenschutzZusage.kurz().contains('Kein Tracking'), isTrue);
    });
  });
}
