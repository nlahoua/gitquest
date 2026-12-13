// Tests fuer den Sprint-Report fuer die Retro (AN-02).
//
// Beweist, dass der Report die geforderten sechs Dinge ableitet:
//   * Sprintziel erreicht/verfehlt (mit Beleg)
//   * Kundenreaktion
//   * die drei teuersten Posten
//   * Trend zu den letzten zwei Sprints
//   * EINE Lehre
//   * Kopf (Firma, Sprint, Zeitraum)
// Und dass er KEINE Personendaten traegt (DAT-05).

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/sprint_report.dart';

/// Buchungen fuer einen Sprint (Tag [start]..[end]).
List<LedgerEntry> _buchungen(int start, int end) => [
      LedgerEntry(start, 'Merge: Auth-Flow', 'size 3 * basis', 2500, 0,
          art: LedgerArt.merge),
      LedgerEntry(start + 1, 'Fixkosten Tag', '220 EUR/Tag', -220, 0,
          art: LedgerArt.fixkosten),
      LedgerEntry(
          start + 2, 'Huerde: CI rot', 'verlorene Arbeitstage', -1800, 0,
          art: LedgerArt.huerde),
      LedgerEntry(end, 'Review-Aufwand', 'Arbeit ohne Grundlage', -400, 0,
          art: LedgerArt.review),
    ];

void main() {
  group('AN-02 — Sprint-Report: die sechs Retro-Punkte', () {
    test('1) Ziel erreicht, wenn die Haelfte der Punkte abgenommen ist', () {
      final r = baueSprintReport(
        firmenname: 'Testfirma',
        sprintNummer: 1,
        startTag: 1,
        endTag: 10,
        sprintZiel: 'Grundlage legen',
        fertigeStories: 3,
        offeneStories: 1,
        fertigePunkte: 24,
        offenePunkte: 8,
        kundenreaktion: 'Gut geliefert.',
        buchungen: _buchungen(1, 10),
        vorherigeSprints: const [],
      );
      expect(r.zielErreicht, isTrue);
      expect(r.fertigePunkte, 24);
      expect(r.offenePunkte, 8);
      expect(r.sprintZiel, 'Grundlage legen');
    });

    test('1b) Ziel verfehlt, wenn weniger als die Haelfte abgenommen ist', () {
      final r = baueSprintReport(
        firmenname: 'Testfirma',
        sprintNummer: 1,
        startTag: 1,
        endTag: 10,
        sprintZiel: 'Grundlage legen',
        fertigeStories: 1,
        offeneStories: 3,
        fertigePunkte: 8,
        offenePunkte: 24,
        kundenreaktion: 'Zu wenig.',
        buchungen: _buchungen(1, 10),
        vorherigeSprints: const [],
      );
      expect(r.zielErreicht, isFalse);
    });

    test('1c) ohne gezogene Punkte ist das Ziel NICHT erreicht', () {
      final r = baueSprintReport(
        firmenname: 'Testfirma',
        sprintNummer: 1,
        startTag: 1,
        endTag: 10,
        sprintZiel: 'Grundlage legen',
        fertigeStories: 0,
        offeneStories: 0,
        fertigePunkte: 0,
        offenePunkte: 0,
        kundenreaktion: 'Nichts passiert.',
        buchungen: _buchungen(1, 10),
        vorherigeSprints: const [],
      );
      expect(r.zielErreicht, isFalse);
    });

    test('2) die Kundenreaktion steht im Report', () {
      final r = baueSprintReport(
        firmenname: 'Testfirma',
        sprintNummer: 1,
        startTag: 1,
        endTag: 10,
        sprintZiel: 'Ziel',
        fertigeStories: 1,
        offeneStories: 0,
        fertigePunkte: 8,
        offenePunkte: 0,
        kundenreaktion: 'Alles abgenommen: 1 Stories, 8 P. Weiter so.',
        buchungen: _buchungen(1, 10),
        vorherigeSprints: const [],
      );
      expect(r.kundenreaktion, contains('Weiter so'));
      expect(r.alsText(), contains('Kunde:'));
    });

    test('3) die drei teuersten Posten sind nach Betrag sortiert', () {
      final r = baueSprintReport(
        firmenname: 'Testfirma',
        sprintNummer: 1,
        startTag: 1,
        endTag: 10,
        sprintZiel: 'Ziel',
        fertigeStories: 2,
        offeneStories: 0,
        fertigePunkte: 16,
        offenePunkte: 0,
        kundenreaktion: 'ok',
        buchungen: _buchungen(1, 10),
        vorherigeSprints: const [],
      );
      expect(r.teuerste.length, lessThanOrEqualTo(3));
      // Groesster Hebel zuerst: die Huerde (1800) vor dem Review (400).
      expect(r.teuerste.first.titel, contains('CI rot'));
      expect(r.alsText(), contains('Teuerste Posten:'));
      // Hoechstens drei Zeilen.
      expect(r.teuerste.take(3).length, r.teuerste.length);
    });

    test('3b) gleiche Ursache wird gruppiert statt mehrfach gelistet', () {
      final buchungen = [
        ..._buchungen(1, 10),
        const LedgerEntry(3, 'Huerde: CI rot', 'nochmal', -500, 0,
            art: LedgerArt.huerde),
      ];
      final r = baueSprintReport(
        firmenname: 'Testfirma',
        sprintNummer: 1,
        startTag: 1,
        endTag: 10,
        sprintZiel: 'Ziel',
        fertigeStories: 2,
        offeneStories: 0,
        fertigePunkte: 16,
        offenePunkte: 0,
        kundenreaktion: 'ok',
        buchungen: buchungen,
        vorherigeSprints: const [],
      );
      // 1800 + 500 = 2300 in EINEM Posten, nicht zwei.
      final huerde = r.teuerste.firstWhere((p) => p.titel.contains('CI rot'));
      expect(huerde.betrag, 2300);
    });

    test('4) der Trend nennt die letzten zwei Sprints plus diesen', () {
      final r = baueSprintReport(
        firmenname: 'Testfirma',
        sprintNummer: 3,
        startTag: 21,
        endTag: 30,
        sprintZiel: 'Ziel',
        fertigeStories: 2,
        offeneStories: 0,
        fertigePunkte: 16,
        offenePunkte: 0,
        kundenreaktion: 'ok',
        buchungen: _buchungen(21, 30),
        vorherigeSprints: const [
          SprintKennzahl(
              sprintNummer: 1,
              startTag: 1,
              endTag: 10,
              fertigePunkte: 16,
              offenePunkte: 0,
              einnahmen: 1000,
              kosten: 2000),
          SprintKennzahl(
              sprintNummer: 2,
              startTag: 11,
              endTag: 20,
              fertigePunkte: 16,
              offenePunkte: 0,
              einnahmen: 500,
              kosten: 2000),
        ],
      );
      // Drei Werte: Sprint 1 (-1000), Sprint 2 (-1500), dieser Sprint.
      expect(r.trendErgebnisse.length, 3);
      expect(r.trendBeschriftung, ['Sprint 1', 'Sprint 2', 'Sprint 3']);
      // Dieser Sprint: 2500 - (220+1800+400) = 80.
      expect(r.trendErgebnisse.last, 80);
      expect(r.trendSatz, contains('besser'));
    });

    test('4b) ohne zwei vorherige Sprints ist der Trend ehrlich leer', () {
      final r = baueSprintReport(
        firmenname: 'Testfirma',
        sprintNummer: 1,
        startTag: 1,
        endTag: 10,
        sprintZiel: 'Ziel',
        fertigeStories: 1,
        offeneStories: 0,
        fertigePunkte: 8,
        offenePunkte: 0,
        kundenreaktion: 'ok',
        buchungen: _buchungen(1, 10),
        vorherigeSprints: const [],
      );
      expect(r.trendErgebnisse.length, 1);
      expect(r.trendSatz, contains('Erster Sprint'));
    });

    test('5) die Lehre nennt den groessten Hebel beim Namen', () {
      final r = baueSprintReport(
        firmenname: 'Testfirma',
        sprintNummer: 1,
        startTag: 1,
        endTag: 10,
        sprintZiel: 'Ziel',
        fertigeStories: 2,
        offeneStories: 0,
        fertigePunkte: 16,
        offenePunkte: 0,
        kundenreaktion: 'ok',
        buchungen: _buchungen(1, 10),
        vorherigeSprints: const [],
      );
      expect(r.lehre, contains('CI rot'));
      expect(r.lehre, contains('EUR'));
    });

    test('5b) ohne Kosten bleibt die Lehre ehrlich knapp', () {
      final r = baueSprintReport(
        firmenname: 'Testfirma',
        sprintNummer: 1,
        startTag: 1,
        endTag: 10,
        sprintZiel: 'Ziel',
        fertigeStories: 2,
        offeneStories: 0,
        fertigePunkte: 16,
        offenePunkte: 0,
        kundenreaktion: 'ok',
        buchungen: const [],
        vorherigeSprints: const [],
      );
      expect(r.teuerste, isEmpty);
      expect(r.lehre.isNotEmpty, isTrue);
    });

    test('6) nur Buchungen des Sprints zaehlen', () {
      final buchungen = [
        const LedgerEntry(0, 'Merge vor Sprint', 'x', 9999, 0,
            art: LedgerArt.merge),
        ..._buchungen(1, 10),
        const LedgerEntry(11, 'Merge nach Sprint', 'x', 9999, 0,
            art: LedgerArt.merge),
      ];
      final r = baueSprintReport(
        firmenname: 'Testfirma',
        sprintNummer: 1,
        startTag: 1,
        endTag: 10,
        sprintZiel: 'Ziel',
        fertigeStories: 2,
        offeneStories: 0,
        fertigePunkte: 16,
        offenePunkte: 0,
        kundenreaktion: 'ok',
        buchungen: buchungen,
        vorherigeSprints: const [],
      );
      // Nur die vier Buchungen im Fenster: Einnahmen 2500, Kosten 2420.
      expect(r.einnahmen, 2500);
      expect(r.kosten, 2420);
      expect(r.ergebnis, 80);
    });
  });

  group('AN-02 — keine Personendaten (DAT-05)', () {
    test('der Text nennt keine Personen und keine Einzelwertung', () {
      final r = baueSprintReport(
        firmenname: 'Testfirma',
        sprintNummer: 1,
        startTag: 1,
        endTag: 10,
        sprintZiel: 'Ziel',
        fertigeStories: 2,
        offeneStories: 0,
        fertigePunkte: 16,
        offenePunkte: 0,
        kundenreaktion: 'ok',
        buchungen: _buchungen(1, 10),
        vorherigeSprints: const [],
      );
      final text = r.alsText().toLowerCase();
      expect(text.contains('ranking'), isFalse);
      expect(text.contains('mira'), isFalse);
      expect(text.contains('jonas'), isFalse);
      // Der JSON traegt ebenso wenig ein Personenfeld.
      expect(r.toJson().containsKey('spieler'), isFalse);
      expect(r.toJson().containsKey('personen'), isFalse);
    });
  });

  group('AN-02 — Determinismus (SIM-01)', () {
    test('gleiche Eingaben -> identischer Report-Text', () {
      SprintReport bauen() => baueSprintReport(
            firmenname: 'Testfirma',
            sprintNummer: 2,
            startTag: 11,
            endTag: 20,
            sprintZiel: 'Ziel',
            fertigeStories: 2,
            offeneStories: 1,
            fertigePunkte: 16,
            offenePunkte: 8,
            kundenreaktion: 'ok',
            buchungen: _buchungen(11, 20),
            vorherigeSprints: const [
              SprintKennzahl(
                  sprintNummer: 1,
                  startTag: 1,
                  endTag: 10,
                  fertigePunkte: 8,
                  offenePunkte: 8,
                  einnahmen: 1000,
                  kosten: 2000),
            ],
          );
      expect(bauen().alsText(), bauen().alsText());
      expect(bauen().toJson().toString(), bauen().toJson().toString());
    });
  });
}
