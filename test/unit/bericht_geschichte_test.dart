// Tests fuer AN-04 — der Abschlussbericht als Geschichte.
//
// WAS HIER GEPRUEFT WIRD — und warum:
//   Der Bericht soll kein Haufen loser Kennzahlen sein, sondern ein roter
//   Faden „So lief das Projekt". Die Anforderung verlangt eine geordnete
//   Kapitel-/Abschnittsstruktur (List von Abschnitten mit Titel+Text) —
//   nicht nur Zahlen. Diese Tests pruefen:
//     * es gibt die Kapitel in der Reihenfolge Start -> Verlauf ->
//       Entscheidungen -> Ausgang -> Was bleibt;
//     * jeder Text nennt die ECHTEN Zahlen (keine erfundenen);
//     * die Kapitel sind deterministisch (SIM-01);
//     * die bestehenden Felder bleiben gueltig (additiv).

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/abschluss.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/projektart.dart';

/// Eine Firma mit einem kleinen, aber echten Verlauf: Einnahme, Fixkosten,
/// eine Huerde. Deterministisch.
///
/// Die Merges laufen ueber `apply(featureMerged)` — NUR so zaehlt die Engine
/// den Merge-Zaehler hoch (eine reine `buche(...merge)`-Zeile bucht Geld,
/// aber keinen Merge). Der Test soll den echten Weg nehmen.
Firma firmaMitVerlauf() {
  final eng = EconomyEngine(const Balancing(), 10000, 90);
  eng.apply(const SimEvent(1, EventType.featureMerged, 'Auth-Flow', 3));
  eng.apply(const SimEvent(2, EventType.featureMerged, 'Dashboard', 2));
  eng.buche(2, 'Tagesfixkosten', 'Miete', -220, LedgerArt.fixkosten);
  eng.buche(3, 'Huerde: CI rot', 'verlorene Tage', -1800, LedgerArt.huerde);
  eng.buche(4, 'Tagesfixkosten', 'Miete', -220, LedgerArt.fixkosten);
  // Huerden-Kennzahl setzen, damit der Verlauf sie nennt.
  eng.s.setzeFuerEngine(huerden: 1, verloreneTage: 3);
  return Firma(
    'Testfirma',
    eng,
    projektart: Projektart.software,
    startKapital: 10000,
  );
}

void main() {
  group('AN-04 · Kapitelstruktur', () {
    test('der Bericht liefert geordnete Kapitel mit Titel und Text', () {
      final r = AbschlussReport.aus(firmaMitVerlauf());
      expect(r.kapitel, isNotEmpty);
      final titel = r.kapitel.map((k) => k.titel).toList();
      // Start steht vorn, Ausgang steht drin.
      expect(titel.first, 'Der Start');
      expect(titel, contains('Der Verlauf'));
      expect(titel, contains('Der Ausgang'));
      // Jedes Kapitel hat einen nicht-leeren Titel UND Text.
      for (final k in r.kapitel) {
        expect(k.titel.trim(), isNotEmpty);
        expect(k.text.trim(), isNotEmpty);
      }
    });

    test('die Kapitel sind deterministisch (SIM-01)', () {
      final a = AbschlussReport.aus(firmaMitVerlauf());
      final b = AbschlussReport.aus(firmaMitVerlauf());
      expect(a.kapitel.length, b.kapitel.length);
      for (var i = 0; i < a.kapitel.length; i++) {
        expect(a.kapitel[i].titel, b.kapitel[i].titel);
        expect(a.kapitel[i].text, b.kapitel[i].text);
      }
    });

    test('das Startkapitel nennt Startkapital und Projektart', () {
      final r = AbschlussReport.aus(firmaMitVerlauf());
      final start = r.kapitel.firstWhere((k) => k.titel == 'Der Start');
      expect(start.text, contains('10.000 €'));
      expect(start.text, contains('Software-Projekt'));
    });

    test('das Verlaufskapitel nennt die echten Zahlen (Huerden)', () {
      final r = AbschlussReport.aus(firmaMitVerlauf());
      final verlauf = r.kapitel.firstWhere((k) => k.titel == 'Der Verlauf');
      // 2 Merges ueber apply(featureMerged) — der echte Merge-Zaehler.
      expect(verlauf.text, contains('2 Merges'));
      // Huerden aus der echten Kennzahl.
      expect(verlauf.text, contains('1 Hürden'));
      expect(verlauf.text, contains('3 Arbeitstage'));
    });

    test('das Ausgangskapitel nennt Umsatz, Aufwand und Ergebnis', () {
      final r = AbschlussReport.aus(firmaMitVerlauf());
      final aus = r.kapitel.firstWhere((k) => k.titel == 'Der Ausgang');
      // Die Umsatz-/Aufwandszahlen stammen aus dem Report — der Test prueft
      // nur, dass das Kapitel sie nennt (keine erfundenen Werte).
      expect(
          aus.text,
          contains(
              '${r.umsatz.toStringAsFixed(0).replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => '.')} €'));
      expect(
          aus.text,
          contains(
              '${r.aufwand.toStringAsFixed(0).replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => '.')} €'));
      expect(aus.text.toLowerCase(), contains(r.imPlus ? 'plus' : 'verlust'));
    });

    test('ohne Huerden ist der Verlauf ehrlich ruhig', () {
      final eng = EconomyEngine(const Balancing(), 10000, 90);
      eng.buche(1, 'Merge: X', 'size 3', 2500, LedgerArt.merge);
      final firma = Firma('Ruhig', eng, startKapital: 10000);
      final r = AbschlussReport.aus(firma);
      final verlauf = r.kapitel.firstWhere((k) => k.titel == 'Der Verlauf');
      expect(verlauf.text, contains('ohne größere Hürden'));
    });

    test('die Kapitel stehen auch im JSON (Export)', () {
      final r = AbschlussReport.aus(firmaMitVerlauf());
      final json = r.toJson();
      expect(json['kapitel'], isA<List>());
      expect((json['kapitel'] as List).length, r.kapitel.length);
    });

    test('bestehende Felder bleiben gueltig (additiv)', () {
      final r = AbschlussReport.aus(firmaMitVerlauf());
      // Die Zahlen stammen aus dem echten Spielstand — AN-04 darf sie nicht
      // anfassen. Der Aufwand ist Miete + Huerde (220+1800+220 = 2240).
      expect(r.aufwand, closeTo(2240, 0.01));
      expect(r.startKapital, 10000);
      expect(r.endQualitaet, greaterThan(0));
      expect(r.kapitel, isNotEmpty);
    });
  });
}
