// DAR-05 (Review 5): Der Angebotsrechner ist SICHTBAR — an der Teamwahl.
//
// OEK-07 rechnete das Angebot aus (lib/core/angebot.dart) — aber niemand sah
// es. Jetzt nennt die Beratungs-Karte die projektgroessen-UNABHAENGIGE Zahl:
// was der Story-Punkt kostet und was er kosten MUSS (fairer Preis).
//
// Reine Logik — kein UI, kein Geraet (SIM-01).

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/angebot.dart';
import 'package:gitquest/core/monte_carlo.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/sim_beratung.dart';
import 'package:gitquest/core/vertrag.dart';

void main() {
  final team = RollenKatalog.startteam(Projektart.software);

  group('DAR-05 — die Kalkulation je Punkt', () {
    test('kostenJePunkt stimmt mit dem Angebot ueberein', () {
      final a = Angebot.kalkuliere(
        team: team,
        punkte: 100,
        art: Projektart.software,
      );
      expect(a.punkte, 100);
      expect(Angebot.kostenJePunkt(team, Projektart.software),
          closeTo(a.kosten / a.punkte, 0.001));
    });

    test('preisJePunkt = kostenJePunkt x (1 + Marge)', () {
      final kosten = Angebot.kostenJePunkt(team, Projektart.software);
      final preis = Angebot.preisJePunkt(team, Projektart.software);
      expect(preis, closeTo(kosten * 1.35, 0.001));
    });

    test('ohne Team gibt es keine endlichen Kosten je Punkt', () {
      expect(Angebot.kostenJePunkt(const <Rolle>[], Projektart.software),
          double.infinity);
    });
  });

  group('DAR-05 — die Beratung nennt das Angebot', () {
    test('mit Besetzung steht die Kalkulation je Punkt in der Beratung', () {
      final b = SimBeratungswerk.berateTeam(
        basis: const SimSzenario('Team', startKapital: 20000),
        rollen: team,
        ki: null,
        laeufe: 20,
      );
      expect(b.kostenProPunkt, greaterThan(0));
      expect(b.preisProPunkt, greaterThan(b.kostenProPunkt));
      expect(b.angebotsSatz, contains('je Punkt'));
      expect(b.angebotsSatz, contains('fair ab'));
    });

    test('die Beratung ohne Besetzung bleibt leer (kein erfundenes Angebot)',
        () {
      final b = SimBeratungswerk.berate(
        szenario: const SimSzenario('Ohne Team', startKapital: 20000),
        laeufe: 20,
      );
      expect(b.kostenProPunkt, 0);
      expect(b.preisProPunkt, 0);
      expect(b.angebotsSatz, isEmpty);
    });

    test('Determinismus (SIM-01): gleiche Besetzung, gleiches Angebot', () {
      const sz = SimSzenario('Fix', startKapital: 20000);
      final a = SimBeratungswerk.berateTeam(
          basis: sz, rollen: team, ki: null, laeufe: 20);
      final b = SimBeratungswerk.berateTeam(
          basis: sz, rollen: team, ki: null, laeufe: 20);
      expect(a.kostenProPunkt, b.kostenProPunkt);
      expect(a.preisProPunkt, b.preisProPunkt);
    });
  });
}
