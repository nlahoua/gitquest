import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/abschluss.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/planung_zyklus.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/spielstand.dart';

void main() {
  group('Wave 4 Fixes — Spielstand Ledger Persistence & Brückenkredit', () {
    test('Spielstand speichert und rekonstruiert das Hauptbuch exakt (F5)', () {
      final engine = EconomyEngine(const Balancing(), 10000, 90);
      engine.buche(3, 'Merge Feature', 'Basis', 1250, LedgerArt.merge);
      engine.buche(
        5,
        'Weiterbildung',
        'Aktivierung',
        -1800,
        LedgerArt.aktivierung,
      );
      final firma = Firma(
        'Test AG',
        engine,
        projektart: Projektart.software,
        startKapital: 10000,
      );
      final zyklus = PlanungsZyklus.starten(
        firma.scrum,
        sprintTage: 10,
        art: Projektart.software,
      );

      final stand = Spielstand.aus(
        firmenname: 'Test AG',
        projektart: Projektart.software,
        startKapital: 10000,
        projektTage: 90,
        sprintTage: 10,
        mitDailies: false,
        mitTutorial: false,
        tag: 17,
        phaseIndex: 0,
        firma: firma,
        zyklus: zyklus,
        aktiveRolle: 'ceo',
      );

      final geladen = Spielstand.fromJson(
        Map<String, Object?>.from(stand.toJson()),
      );
      final wiederhergestellt = geladen.firmaWiederherstellen();

      expect(wiederhergestellt.buchungen.length, 2);
      expect(wiederhergestellt.buchungen[0].cause, 'Merge Feature');
      expect(wiederhergestellt.buchungen[0].amount, 1250);
      expect(wiederhergestellt.buchungen[1].art, LedgerArt.aktivierung);
      expect(wiederhergestellt.buchungen[1].amount, -1800);

      final report = AbschlussReport.aus(
        wiederhergestellt,
        gespielteTage: geladen.tag,
      );
      expect(report.gespielteTage, 17);
      expect(report.umsatz, 1250);
    });

    test('Brückenkredit-Buchungsart hebt Kasse und Ergebnis synchron (1x)', () {
      final engine = EconomyEngine(const Balancing(), 1000, 90);
      final vorher = engine.s.capital;
      engine.buche(
        10,
        'Brückenkredit (Beteiligung)',
        'Rettung',
        3000,
        LedgerArt.entscheidung,
      );
      expect(engine.s.capital - vorher, 3000);
      expect(engine.ledger.last.art, LedgerArt.entscheidung);
      expect(engine.ledger.last.art, isNot(LedgerArt.zins));
    });
  });
}
