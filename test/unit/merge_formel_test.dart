// Unit-Tests fuer #87 — Merge-Formel korrigieren.
// Die Formel in der Buchung muss den tatsaechlich gebuchten Betrag beschreiben:
//   * Faktoren aus dem Zustand VOR dem Merge (Qualitaet!)
//   * Basiswert aus dem Balancing (nicht fest 1000)
//   * Faktor * 0.1
//   * Mini-PR-Deckel (0.35^n) sichtbar
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';

/// Zieht die in der Formel genannten Faktoren heraus und rechnet nach.
double _nachgerechnet(String formel) {
  // U=<basis> * f_R(<rep>)=<fr> * f_Q(<q>)=<fq>[ * m_S(...)=<faktor>] * size=<s> * 0.1
  double zahl(RegExp re) {
    final m = re.firstMatch(formel);
    if (m == null) throw StateError('Faktor fehlt in: $formel');
    return double.parse(m.group(1)!);
  }

  final basis = zahl(RegExp(r'U=([0-9.]+)'));
  final fr = zahl(RegExp(r'f_R\([0-9.]+\)=([0-9.]+)'));
  final fq = zahl(RegExp(r'f_Q\([0-9.]+\)=([0-9.]+)'));
  final size = zahl(RegExp(r'size=([0-9]+)'));
  final deckelMatch = RegExp(r'm_S\([^)]*=([0-9.]+)\)').firstMatch(formel);
  final deckel =
      deckelMatch == null ? 1.0 : double.parse(deckelMatch.group(1)!);
  return basis * fr * fq * size * deckel * 0.1;
}

void main() {
  group('#87 Merge-Formel stimmt mit dem gebuchten Betrag', () {
    test('grosser Merge: Formel erklaert den gebuchten Betrag', () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.featureMerged, 'Auth-Flow', 3));
      final l = eng.ledger.last;
      // BALANCING-PASS 2026-10-02: qualitaetsErtrag 2.5 hebt den Merge-Ertrag.
      // f_Q(60) = (0.5 + 0.6 * 0.4 + 0.2) * (1 + 2.5 * 0.6) = 0.94 * 2.5 = 2.35.
      // 1000 * 1.0 * 2.35 * 3 * 0.1 = 705.
      expect(l.amount, closeTo(705.0, 0.01));
      expect(_nachgerechnet(l.formula), closeTo(l.amount, 1.0),
          reason: 'Formel: ${l.formula}');
    });

    test('Formel nennt den Basiswert aus dem Balancing', () {
      final eng = EconomyEngine(const Balancing(basisWert: 2000));
      eng.apply(const SimEvent(1, EventType.featureMerged, 'X', 3));
      final l = eng.ledger.last;
      expect(l.formula, contains('U=2000'));
      expect(_nachgerechnet(l.formula), closeTo(l.amount, 1.0));
    });

    test('Mini-PR mit Serie: Deckel steht in der Formel und stimmt', () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.featureMerged, 'm1', 1));
      final l1 = eng.ledger.last;
      expect(l1.formula, contains('m_S'));
      expect(_nachgerechnet(l1.formula), closeTo(l1.amount, 1.0),
          reason: 'Formel: ${l1.formula}');

      eng.apply(const SimEvent(2, EventType.featureMerged, 'm2', 1));
      final l2 = eng.ledger.last;
      expect(l2.formula, contains('0.35^2'));
      // Die Formel nennt die Qualitaet VOR dem zweiten Merge (60.2),
      // der Faktor 0.35^2 darf nicht mit der alten Naeherung 0.35 verwechselt
      // werden: 0.35^2 = 0.1225.
      expect(l2.formula, contains('0.122'));
      expect(_nachgerechnet(l2.formula), closeTo(l2.amount, 1.0),
          reason: 'Formel: ${l2.formula}');
    });

    test('Formel nutzt die Qualitaet VOR dem Merge', () {
      final eng = EconomyEngine(); // Qualitaet 60
      eng.apply(const SimEvent(1, EventType.featureMerged, 'X', 3));
      // BALANCING-PASS 2026-10-02: qualitaetsErhalt 1.0 verstaerkt den
      // Qualitaets-Zuwachs eines grossen Merges mit (1 + q/100) = 1.6:
      // 60 + 1.5 * 1.6 = 62.4. Die Formel nennt weiter die Qualitaet VOR dem
      // Merge (60.0), nicht die neue 62.4.
      expect(eng.s.quality, closeTo(62.4, 0.001));
      expect(eng.ledger.last.formula, contains('f_Q(60.0)'));
      expect(eng.ledger.last.formula, isNot(contains('f_Q(62.4)')));
    });
  });
}
