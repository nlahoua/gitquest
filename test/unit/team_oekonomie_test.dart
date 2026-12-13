// MEC-05 (Review 5): Die TEAM-ÖKONOMIE ist spielbar.
//
// WAS DIESER TEST BELEGT
//   Die Teamwahl und die laufenden Aenderungen (Aufstocken/Entlassen)
//   muessen das GELD bewegen — nicht nur die Anzeige. Der Test spielt den
//   Pfad der Spiel-Shell nach: aus der Startbesetzung und den Aenderungen
//   wird die LAUFENDE Besetzung ([TeamAenderungen.wendeAn]); sie geht als
//   `teamRollenFuerKi` in die Engine. Danach schliesst der Test Tage und
//   liest die echten Personalkosten aus dem Hauptbuch.
//
//   Damit haengt die Buchhaltung am WER, nicht nur am WIEVIEL: ein teures
//   Team kostet mehr pro Tag, eine Entlassung senkt die Tageskosten ab dem
//   naechsten Tag, eine Aufstockung hebt sie. Die Abfindung ist der
//   Einmalpreis derselben Entscheidung.
//
// Reine Logik — kein UI (SIM-01). Feste Katalogdaten, kein Zufall.

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/teamwahl.dart';
import 'package:gitquest/core/vertrag.dart';

Rolle _rolle(String id) => RollenKatalog.nachId(id);

/// Die Personalkosten EINES Tages aus dem Hauptbuch — ausgewertet nach
/// BUCHUNGSART (nicht nach Anzeigetext), wie es die Firmenakte tut.
double _personalAmTag(EconomyEngine eng, int tag) => eng.ledger
    .where((b) => b.day == tag && b.art == LedgerArt.personal)
    .fold(0.0, (s, b) => s + b.amount)
    .abs();

EconomyEngine _engineMit(List<Rolle> rollen) =>
    EconomyEngine()..teamRollenFuerKi = rollen;

void main() {
  final senior = _rolle('senior');
  final junior = _rolle('junior');
  final praktikant = _rolle('praktikant');

  group('MEC-05 — die laufende Besetzung', () {
    test('wendeAn liefert Start minus Entlassungen plus Aufstockungen', () {
      final start = <Rolle>[senior, junior];
      final aenderungen = const TeamAenderungen()
          .plusEntlassung(Entlassung(senior, 5))
          .plusAufstockung(Aufstockung(praktikant, 7));

      final laufend = aenderungen.wendeAn(start);

      expect(laufend.length, 2);
      expect(laufend, contains(junior));
      expect(laufend, contains(praktikant));
      expect(laufend.contains(senior), isFalse,
          reason: 'Die entlassene Kraft darf nicht mehr in der Besetzung '
              'stehen.');
    });

    test('ohne Aenderungen bleibt die Besetzung unveraendert', () {
      final start = <Rolle>[senior, junior];
      expect(const TeamAenderungen().wendeAn(start), start);
    });
  });

  group('MEC-05 — die Tageskosten folgen dem Team', () {
    test('ein teures Team kostet mehr pro Tag als ein billiges', () {
      final billig = _engineMit([junior, junior]);
      final teuer = _engineMit([senior, senior]);

      billig.closeDay(1);
      teuer.closeDay(1);

      expect(teuer.s.capital, lessThan(billig.s.capital),
          reason: 'Zwei Senioren muessen die Kasse schneller leeren als '
              'zwei Junioren — sonst ist die Teamwahl reine Anzeige.');
      expect(_personalAmTag(teuer, 1), greaterThan(_personalAmTag(billig, 1)));
    });

    test('eine Entlassung SENKT die Tageskosten ab dem naechsten Tag', () {
      final start = <Rolle>[senior, junior];
      final vorher = _engineMit(start);
      final nachher = _engineMit(
        const TeamAenderungen()
            .plusEntlassung(Entlassung(senior, 5))
            .wendeAn(start),
      );

      vorher.closeDay(1);
      nachher.closeDay(1);

      expect(_personalAmTag(nachher, 1), lessThan(_personalAmTag(vorher, 1)),
          reason: 'Wer geht, darf nicht weiter bezahlt werden.');
    });

    test('eine Aufstockung HEBT die Tageskosten ab dem ersten Tag', () {
      final start = <Rolle>[junior];
      final vorher = _engineMit(start);
      final nachher = _engineMit(
        const TeamAenderungen()
            .plusAufstockung(Aufstockung(senior, 1))
            .wendeAn(start),
      );

      vorher.closeDay(1);
      nachher.closeDay(1);

      expect(_personalAmTag(nachher, 1), greaterThan(_personalAmTag(vorher, 1)),
          reason: 'Der Tagessatz der neuen Kraft laeuft ab sofort — auch '
              'waehrend der Einarbeitung.');
    });

    test('ohne Besetzung bucht die Engine weiter den Pauschalblock', () {
      // BALANCING-SCHUTZ: Ohne Wahl ist `teamRollenFuerKi` leer — dann darf
      // KEINE Personalzeile entstehen (der alte Pauschalblock bleibt).
      final ohneWahl = EconomyEngine();
      ohneWahl.closeDay(1);

      expect(
        ohneWahl.ledger.where((b) => b.art == LedgerArt.personal),
        isEmpty,
        reason: 'Ohne gewaehltes Team bleibt der Pfad bitgleich zum '
            'Vorzustand (Pauschalblock, LedgerArt.fixkosten).',
      );
      expect(
        ohneWahl.ledger.where((b) => b.art == LedgerArt.fixkosten).isNotEmpty,
        isTrue,
      );
    });
  });

  group('MEC-05 — die Abfindung ist der Einmalpreis', () {
    test('ein Monatslohn — dieselbe Zahl, die die Team-Karte nennt', () {
      final e = Entlassung(senior, 10);
      expect(e.abfindung, closeTo(senior.stundensatz * 8 * 20, 0.001));
    });

    test('eine Entlassung ist ein Handel: heute zahlen, ab morgen sparen', () {
      final start = <Rolle>[senior, junior];
      final e = Entlassung(senior, 30);
      final besetzungDanach =
          const TeamAenderungen().plusEntlassung(e).wendeAn(start);

      final vorher = _engineMit(start);
      final nachher = _engineMit(besetzungDanach);
      vorher.closeDay(1);
      nachher.closeDay(1);

      final gespartProTag =
          _personalAmTag(vorher, 1) - _personalAmTag(nachher, 1);
      // Der Tagessatz der entlassenen Kraft (8 h) ist die taegliche Ersparnis.
      expect(gespartProTag, closeTo(8 * senior.stundensatz, 0.001));
      // Nach ~20 Tagen hat die Ersparnis die Abfindung eingeholt — vorher
      // kostet die Entlassung Geld. Genau das macht sie zur Entscheidung.
      expect(e.abfindung / gespartProTag, closeTo(20, 0.001));
    });
  });
}
