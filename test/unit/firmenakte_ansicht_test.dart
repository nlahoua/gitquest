// DAR-02 (Review 5): Die Firmenakte SICHTBAR — als Kapitel im Abschluss.
//
// Der Kern aus Welle 9 rechnete GuV, Bilanz und Kapitalfluss — aber niemand
// sah sie. Dieses Kapitel bringt sie in den Bericht, mit denselben Zahlen.
//
// ZUGLEICH geprueft: Die GuV des Reports richtet sich nach der BUCHUNGSWIRKUNG
// und nicht mehr nach dem Vorzeichen. Ein Darlehen (Geld ohne Erfolg, OEK-06)
// darf den Umsatz NICHT erhoehen — vorher haette es das getan.
//
// Reine Logik — kein UI, kein Geraet (SIM-01).

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/abschluss.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';

void main() {
  group('DAR-02 — die Firmenakte ist Teil des Abschlusses', () {
    test('der Report traegt die Firmenakte (ausgeglichene Bilanz)', () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.featureMerged, 'F', 3));
      eng.closeDay(1);
      final r = AbschlussReport.aus(Firma('Testfirma', eng));
      expect(r.firmenakte, isNotNull);
      expect(r.firmenakte!.bilanzAusgeglichen, isTrue,
          reason: 'Aktiva ${r.firmenakte!.aktiva} vs. '
              'Passiva ${r.firmenakte!.passiva}');
    });

    test('das Kapitel „Die Firmenakte" steht im Bericht', () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.featureMerged, 'F', 3));
      final r = AbschlussReport.aus(Firma('Testfirma', eng));
      final titel = r.kapitel.map((k) => k.titel).toList();
      expect(titel, contains('Die Firmenakte'));
      final kapitel = r.kapitel.firstWhere((k) => k.titel == 'Die Firmenakte');
      expect(kapitel.text, isNotEmpty);
      expect(kapitel.text, contains('Bilanz'));
      expect(kapitel.text, contains('fix'));
    });

    test('die GuV zaehlt ein DARLEHEN nicht als Umsatz (OEK-06)', () {
      final ohne = AbschlussReport.aus(Firma('A', EconomyEngine()));

      final eng = EconomyEngine();
      eng.darlehen(1, 20000);
      final mit = AbschlussReport.aus(Firma('B', eng));

      expect(mit.umsatz, closeTo(ohne.umsatz, 0.001),
          reason: 'Ein Darlehen ist kein Umsatz (Geld ohne Erfolg).');
      expect(mit.ergebnis, closeTo(ohne.ergebnis, 0.001),
          reason: 'Ein Darlehen ist kein Erfolg.');
    });

    test('die GuV zaehlt eine Rueckstellungs-ZAHLUNG nicht zweimal', () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.bugAged, 'B', 2)); // nur Aufwand
      final vorZahlung = AbschlussReport.aus(Firma('A', eng));
      eng.buche(2, 'Alt-Bug bezahlt', 'Fix', -720, LedgerArt.altBugZahlung);
      final nachZahlung = AbschlussReport.aus(Firma('B', eng));
      expect(nachZahlung.aufwand, closeTo(vorZahlung.aufwand, 0.001),
          reason: 'Die Zahlung ist bereits als Rueckstellung gebucht '
              '(kein zweiter Aufwand).');
    });
  });
}
