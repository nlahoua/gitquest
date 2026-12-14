import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/spiel_spass.dart';

void main() {
  group('SpielMomentumRechner (Review 15)', () {
    Firma neueFirma({double startKapital = 18000}) {
      final engine = EconomyEngine(
        const Balancing(),
        startKapital,
        90,
        Projektart.software,
      );
      return Firma(
        'Test GmbH',
        engine,
        startKapital: startKapital,
      );
    }

    test('Tag 0 startet stabil mit Multiplikator x1 und Meilenstein-Vorschau',
        () {
      final f = neueFirma();
      final snap = SpielMomentumRechner.berechne(f, tag: 0);

      expect(snap.stufe, MomentumStufe.stabil);
      expect(snap.ciGruenSerie, 0);
      expect(snap.multiplikator, 1);
      expect(snap.meilensteinInTagen, greaterThan(0));
      expect(snap.meilensteinHinweis, isNotEmpty);
      expect(snap.fuehrtVorRivale, isTrue);
    });

    test('Lange grüne CI-Serie und hohe Qualität steigern Multiplikator bis x4',
        () {
      final f = neueFirma(startKapital: 25000);
      f.engine.s.setzeFuerEngine(ciGreen: true, quality: 82.0);

      final s8 = SpielMomentumRechner.berechne(f, tag: 8);
      expect(s8.ciGruenSerie, 8);
      expect(s8.multiplikator, 3);
      expect(s8.stufe, MomentumStufe.hochphase);

      final s15 = SpielMomentumRechner.berechne(f, tag: 15);
      expect(s15.ciGruenSerie, 15);
      expect(s15.multiplikator, 4);
      expect(s15.stufeLabel, 'Hochphase');
    });

    test('Rot-CI setzt Serie auf 0 und Stufe auf Unter Druck', () {
      final f = neueFirma();
      f.engine.s.setzeFuerEngine(ciGreen: false, quality: 75.0);

      final snap = SpielMomentumRechner.berechne(f, tag: 12);
      expect(snap.ciGruenSerie, 0);
      expect(snap.multiplikator, 1);
      expect(snap.stufe, MomentumStufe.unterDruck);
    });

    test('ciRot-Buchung begrenzt grüne Serie seit Vorfalltag', () {
      final f = neueFirma();
      f.engine.buche(6, 'CI rot', 'Build rot', 0, LedgerArt.ciRot);
      f.engine.s.setzeFuerEngine(ciGreen: true, quality: 72.0);

      final snap = SpielMomentumRechner.berechne(f, tag: 11);
      expect(snap.ciGruenSerie, 5);
      expect(snap.multiplikator, 2);
      expect(snap.stufe, MomentumStufe.lauf);
    });

    test('Filtert Routinebuchungen aus Tages-Highlights heraus', () {
      final f = neueFirma();
      f.engine.buche(4, 'Gehalt', 'Routine', -500, LedgerArt.personal);
      f.engine
          .buche(4, 'Kundenabnahme', 'Milestone 1', 1800, LedgerArt.abnahme);

      final snap = SpielMomentumRechner.berechne(f, tag: 4);
      expect(snap.tagesHighlights.length, 1);
      expect(snap.tagesHighlights.first.titel, 'Kundenabnahme');
      expect(snap.tagesHighlights.first.betrag, 1800);
    });

    test('Rivalen-Vergleich wechselt auf Platz 2 bei Rückstand', () {
      final f = neueFirma(startKapital: 18000);
      f.engine.s.setzeFuerEngine(capital: 16000);

      final snap = SpielMomentumRechner.berechne(f, tag: 10);
      expect(snap.rivalenPlatz, 2);
      expect(snap.fuehrtVorRivale, isFalse);
      expect(snap.rivalenAbstand, lessThan(0));
    });
  });
}
