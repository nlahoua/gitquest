// NAV-06/NAV-07: Heute-Karte und Badge-Zahlen — reine Ableitungen aus dem
// Engine-Zustand.
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/heute.dart';

Firma _firma({
  bool ciGruen = true,
  int reverted = 0,
  double kapital = 50000,
  double startKapital = 50000,
  int merges = 0,
}) {
  final eng = EconomyEngine(const Balancing(), kapital, 90);
  eng.s.setzeFuerEngine(
    capital: kapital,
    ciGreen: ciGruen,
    reverted: reverted,
    merged: merges,
  );
  if (merges > 0) {
    eng.apply(const SimEvent(1, EventType.featureMerged, 'Auth-Flow', 2));
  }
  return Firma('Testfirma', eng, startKapital: startKapital);
}

/// Eine Firma, die Geld verbrennt (Burn 25 EUR/Tag) — fuer die Reichweite.
Firma _firmaMitBurn() {
  final eng = EconomyEngine(const Balancing(), 100, 90);
  for (var d = 1; d <= 3; d++) {
    eng.buche(d, 'Verlust', 'formel', -25, LedgerArt.miete);
  }
  // Kapital 25, Burn 25/Tag => Reichweite 1 Tag (< 5).
  return Firma('Testfirma', eng, startKapital: 100);
}

void main() {
  group('NAV-07 — Badge-Zahlen', () {
    test('ohne offene Dinge ist die Liste leer', () {
      final sachen = offeneSachen(_firma(), offeneEntscheidung: false);
      expect(sachen, isEmpty);
    });

    test('offene Entscheidung erzeugt einen Eintrag im Werkzeug-Bereich', () {
      final sachen = offeneSachen(_firma(),
          offeneEntscheidung: true, entscheidungsTitel: 'Wahl');
      expect(sachen.any((s) => s.art == OffeneArt.entscheidung), isTrue);
      expect(sachen.first.bereich, HeuteBereich.werkzeuge);
      expect(sachen.first.aktion, 'Entscheiden: Wahl');
    });

    test('rote Pipeline erzeugt einen Eintrag', () {
      final sachen =
          offeneSachen(_firma(ciGruen: false), offeneEntscheidung: false);
      expect(sachen.any((s) => s.art == OffeneArt.pipeline), isTrue);
      expect(sachen.firstWhere((s) => s.art == OffeneArt.pipeline).aktion,
          'Pipeline prüfen');
    });

    test('Rueckruf ohne offenen Hotfix erzeugt "Hotfix nötig"', () {
      final sachen =
          offeneSachen(_firma(reverted: 1), offeneEntscheidung: false);
      expect(sachen.any((s) => s.art == OffeneArt.hotfix), isTrue);
      expect(sachen.firstWhere((s) => s.art == OffeneArt.hotfix).aktion,
          'Hotfix starten');
    });

    test('Sprint nicht geplant erzeugt "Sprint N planen"', () {
      final sachen = offeneSachen(
        _firma(),
        offeneEntscheidung: false,
        sprintNichtGeplant: true,
        sprintNummer: 1,
      );
      expect(sachen.any((s) => s.art == OffeneArt.sprint), isTrue);
      final sprint = sachen.firstWhere((s) => s.art == OffeneArt.sprint);
      expect(sprint.aktion, 'Sprint 1 planen');
      expect(sprint.bereich, HeuteBereich.werkzeuge);
    });

    test('Reichweite unter 5 Tagen erzeugt einen Eintrag im Finanzen-Bereich',
        () {
      final sachen =
          offeneSachen(_firmaMitBurn(), offeneEntscheidung: false, tag: 3);
      expect(sachen.any((s) => s.art == OffeneArt.reichweite), isTrue);
      final reichweite =
          sachen.firstWhere((s) => s.art == OffeneArt.reichweite);
      expect(reichweite.bereich, HeuteBereich.finanzen);
      expect(reichweite.aktion, 'Finanzen prüfen');
    });

    test('gemergte PRs ohne beantwortetes Raetsel erzeugen ein Raetsel', () {
      final firma = _firma(merges: 3);
      final sachen = offeneSachen(firma, offeneEntscheidung: false);
      expect(sachen.any((s) => s.art == OffeneArt.raetsel), isTrue);
      final raetsel = sachen.firstWhere((s) => s.art == OffeneArt.raetsel);
      expect(raetsel.aktion, 'Review: verhindert einen Bug');
      expect(raetsel.aktion, isNot(contains('€')));
      expect(raetsel.titel, isNot(contains('€')));
      // Mit beantwortetem Raetsel entfaellt die Raetsel-Sache.
      final mitAntwort = offeneSachen(firma,
          offeneEntscheidung: false, beantworteteRaetsel: {'CR-001'});
      expect(mitAntwort.any((s) => s.art == OffeneArt.raetsel), isFalse);
    });

    test('badgeZahlen summiert je Bereich', () {
      final firma = _firma(ciGruen: false, reverted: 1, merges: 2);
      final zahlen = badgeZahlen(firma,
          offeneEntscheidung: true, beantworteteRaetsel: const {});
      // Entscheidung + Pipeline + Hotfix + Raetsel -> alle im Werkzeuge-Bereich.
      expect(zahlen[HeuteBereich.werkzeuge], 4);
    });
  });

  group('NAV-06 / START-02 — Vorrangfolge', () {
    test('Reichweite hat Vorrang vor Sprint, Entscheidung, Hotfix, Raetsel',
        () {
      final firma = _firmaMitBurn();
      final sachen = offeneSachen(
        firma,
        offeneEntscheidung: true,
        entscheidungsTitel: 'Wahl',
        tag: 3,
        sprintNichtGeplant: true,
        sprintNummer: 1,
      );
      expect(sachen.first.art, OffeneArt.reichweite);
    });

    test('Sprint nicht geplant kommt vor der Entscheidung', () {
      final sachen = offeneSachen(
        _firma(),
        offeneEntscheidung: true,
        entscheidungsTitel: 'Wahl',
        sprintNichtGeplant: true,
        sprintNummer: 1,
      );
      expect(sachen.first.art, OffeneArt.sprint);
      expect(sachen.first.aktion, 'Sprint 1 planen');
    });

    test('Entscheidung kommt vor Hotfix und Raetsel', () {
      final firma = _firma(reverted: 1, merges: 2);
      final sachen = offeneSachen(
        firma,
        offeneEntscheidung: true,
        entscheidungsTitel: 'Wahl',
      );
      expect(sachen.first.art, OffeneArt.entscheidung);
    });

    test(
        'ohne offene Dinge (Tag 0, kein Burn, Sprint geplant) ist die Liste '
        'leer', () {
      final sachen = offeneSachen(
        _firma(),
        offeneEntscheidung: false,
        sprintNichtGeplant: false,
      );
      expect(sachen, isEmpty);
    });
  });
}
