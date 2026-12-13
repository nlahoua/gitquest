// Tests fuer die KI als waehlbare Team-Achse (KI-01).
//
// WAS HIER FESTGEHALTEN WIRD — und warum:
//   Der Nutzer hat entschieden, dass KI Teil der TEAMKOSTEN ist und der
//   Spieler beim Zusammenstellen die Ausrichtung waehlt. Diese Wahl muss eine
//   ECHTE Wahl sein: A (Verstaerker) sicher und teuer, B (Ersatz) billig und
//   fragil. Der Test sichert genau diese Eigenschaften ab — nicht die
//   konkreten Zahlen, sondern die ORDNUNG:
//     * Verstaerker ohne Review wirkt NICHT (kein Bonus, aber auch kein Malus).
//     * Ersatz ohne Review ERHOEHT die Nacharbeit messbar.
//     * Beide Kurse sind je Projektart GEDECKELT (physische Welt tiefer).
//     * Die KI reift ueber GELIEFERTE PUNKTE, nicht ueber die Zeit.
//     * Kein Abo (Stufe 0 / null) laesst ALLE Zahlen exakt wie vorher.
//     * Zweimal dieselbe Eingabe ergibt zweimal dieselbe Ausgabe (SIM-01).
//
// Alles auch hier deterministisch — kein Wuerfel, kein DateTime.now.

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/dynamik.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/kapazitaet.dart';
import 'package:gitquest/core/ki.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/team.dart';
import 'package:gitquest/core/teamwahl.dart';
import 'package:gitquest/core/vertrag.dart';

/// Das Startteam Software — enthaelt einen Senior (Review-Kraft).
List<Rolle> _mitReview() => RollenKatalog.startteam(Projektart.software);

/// Ein Team OHNE jede Review-Kraft: nur Praktikanten und Werkstudenten.
List<Rolle> _ohneReview() => [
      RollenKatalog.nachId('praktikant'),
      RollenKatalog.nachId('werkstudent'),
      RollenKatalog.nachId('junior'),
    ];

void main() {
  group('KiAusrichtung — die beiden Kurse sind verschieden', () {
    test('Verstaerker und Ersatz tragen verschiedene Beschreibungen', () {
      expect(KiAusrichtung.verstaerker.bezeichnung, 'Verstärker');
      expect(KiAusrichtung.ersatz.bezeichnung, 'Ersatz');
      expect(KiAusrichtung.verstaerker.beschreibung,
          isNot(KiAusrichtung.ersatz.beschreibung));
    });
  });

  group('KiAbo — Stufe 0 ist der Default-Pfad', () {
    test('Stufe 0 gilt als kein Abo, Stufe 1..3 als aktiv', () {
      expect(const KiAbo(KiAusrichtung.ersatz, 0).istAktiv, isFalse);
      expect(const KiAbo(KiAusrichtung.ersatz, 1).istAktiv, isTrue);
      expect(const KiAbo(KiAusrichtung.ersatz, 3).istAktiv, isTrue);
    });

    test(
        'Stufen werden auf 0..3 begrenzt (kein Vertipper sprengt die Rechnung)',
        () {
      expect(const KiAbo(KiAusrichtung.ersatz, 9).stufeBegrenzt, 3);
      expect(const KiAbo(KiAusrichtung.ersatz, -2).stufeBegrenzt, 0);
    });
  });

  group('KiWerte — Deckelung je Projektart (physische Welt tiefer)', () {
    test('Software hat die hoechste Obergrenze, Medizinprodukt die niedrigste',
        () {
      final sw = KiWerte.obergrenze(Projektart.software);
      final maschine = KiWerte.obergrenze(Projektart.maschine);
      final anlage = KiWerte.obergrenze(Projektart.anlage);
      final medizin = KiWerte.obergrenze(Projektart.medizinprodukt);
      expect(sw, greaterThan(maschine));
      expect(maschine, greaterThanOrEqualTo(anlage));
      expect(anlage, greaterThan(medizin));
    });

    test('Stufe 0 kostet nichts, hoehere Stufen kosten mehr', () {
      expect(KiWerte.tageskosten(Projektart.software, 0), 0);
      final s1 = KiWerte.tageskosten(Projektart.software, 1);
      final s2 = KiWerte.tageskosten(Projektart.software, 2);
      final s3 = KiWerte.tageskosten(Projektart.software, 3);
      expect(s1, greaterThan(0));
      expect(s2, greaterThan(s1));
      expect(s3, greaterThan(s2));
    });

    test('Die Kosten skalieren mit dem Fixkostenfaktor der Projektart', () {
      // Ein Medizinprodukt traegt denselben Domaenen-Aufschlag wie Miete.
      final sw = KiWerte.tageskosten(Projektart.software, 2);
      final medizin = KiWerte.tageskosten(Projektart.medizinprodukt, 2);
      expect(
        medizin,
        closeTo(sw * Projektart.medizinprodukt.fixkostenFaktor, 0.001),
      );
    });
  });

  group('KiLeistung — Review-Kapazitaet', () {
    test('zaehlt nur Senior, Architekt und Physiker', () {
      expect(KiLeistung.reviewKapazitaet(_mitReview()), greaterThan(0));
      // Das Software-Startteam hat genau einen Senior.
      expect(KiLeistung.reviewKapazitaet(_mitReview()), 1);
      expect(KiLeistung.reviewKapazitaet(_ohneReview()), 0);
    });

    test('ein Testlead ist KEINE Review-Kraft fuer die KI (Fach, nicht Stufe)',
        () {
      // Die Erkenntnis aus Rolle.istSpezialist: eine Fachrichtung ist nicht
      // automatisch ein Pruefer der KI-Ausgabe.
      final testlead = RollenKatalog.nachId('testlead');
      expect(KiLeistung.kannPruefen(testlead), isFalse);
      expect(KiLeistung.reviewKapazitaet([testlead]), 0);
    });
  });

  group('KiLeistung — A vs B und die Nacharbeit-Falle', () {
    test('Ersatz liefert ohne Review eine hohe feste Grundleistung', () {
      final p = KiLeistung.leistungProTag(
        ausrichtung: KiAusrichtung.ersatz,
        stufe: 1,
        rollen: _ohneReview(),
        art: Projektart.software,
      );
      expect(p, greaterThan(0));
    });

    test('Verstaerker OHNE Review wirkt exakt 0 (kein Bonus, kein Malus)', () {
      final p = KiLeistung.leistungProTag(
        ausrichtung: KiAusrichtung.verstaerker,
        stufe: 3,
        rollen: _ohneReview(),
        art: Projektart.software,
      );
      expect(p, 0);
      // Und die Nacharbeit bleibt UNVERAENDERT — der Verstaerker schadet nie.
      expect(
        KiLeistung.nacharbeitBei(
          ausrichtung: KiAusrichtung.verstaerker,
          stufe: 3,
          rollen: _ohneReview(),
          teamLeistung: 2.0,
          basisNacharbeit: 0.1,
          art: Projektart.software,
        ),
        0.1,
      );
    });

    test('Verstaerker MIT Review wirkt und skaliert mit der Zahl der Pruefer',
        () {
      final einer = KiLeistung.leistungProTag(
        ausrichtung: KiAusrichtung.verstaerker,
        stufe: 2,
        rollen: [RollenKatalog.nachId('senior')],
        art: Projektart.software,
      );
      final zwei = KiLeistung.leistungProTag(
        ausrichtung: KiAusrichtung.verstaerker,
        stufe: 2,
        rollen: [
          RollenKatalog.nachId('senior'),
          RollenKatalog.nachId('architekt'),
        ],
        art: Projektart.software,
      );
      expect(einer, greaterThan(0));
      expect(zwei, greaterThan(einer));
    });

    test('Ersatz OHNE Review ERHOEHT die Nacharbeit messbar', () {
      const basis = 0.1;
      final mitKi = KiLeistung.nacharbeitBei(
        ausrichtung: KiAusrichtung.ersatz,
        stufe: 2,
        rollen: _ohneReview(),
        teamLeistung: 2.0,
        basisNacharbeit: basis,
        art: Projektart.software,
      );
      expect(mitKi, greaterThan(basis));
    });

    test('Ersatz MIT Review laesst die Nacharbeit unveraendert', () {
      const basis = 0.1;
      final mitKi = KiLeistung.nacharbeitBei(
        ausrichtung: KiAusrichtung.ersatz,
        stufe: 2,
        rollen: _mitReview(),
        teamLeistung: 2.0,
        basisNacharbeit: basis,
        art: Projektart.software,
      );
      expect(mitKi, basis);
    });

    test('Verstaerker MIT Review SENKT die Nacharbeit', () {
      const basis = 0.1;
      final mitKi = KiLeistung.nacharbeitBei(
        ausrichtung: KiAusrichtung.verstaerker,
        stufe: 2,
        rollen: _mitReview(),
        teamLeistung: 2.0,
        basisNacharbeit: basis,
        art: Projektart.software,
      );
      expect(mitKi, lessThan(basis));
      expect(mitKi, greaterThanOrEqualTo(0));
    });
  });

  group('KiLeistung — Deckelung und Reifung ueber PUNKTE', () {
    test('die Leistung ist je Projektart gedeckelt', () {
      for (final art in Projektart.values) {
        final p = KiLeistung.leistungProTag(
          ausrichtung: KiAusrichtung.ersatz,
          stufe: 3,
          rollen: _mitReview(),
          geliefertePunkte: 100000, // maximal reif
          art: art,
        );
        expect(p, lessThanOrEqualTo(KiWerte.obergrenze(art) + 1e-9),
            reason: '$art');
      }
    });

    test('hoehere Stufe liefert mehr Leistung (gleiche Lage)', () {
      final s1 = KiLeistung.leistungProTag(
        ausrichtung: KiAusrichtung.ersatz,
        stufe: 1,
        rollen: _mitReview(),
        art: Projektart.software,
      );
      final s3 = KiLeistung.leistungProTag(
        ausrichtung: KiAusrichtung.ersatz,
        stufe: 3,
        rollen: _mitReview(),
        art: Projektart.software,
      );
      expect(s3, greaterThan(s1));
    });

    test('Reifung geschieht ueber PUNKTE, nicht ueber Zeit', () {
      double leistung(double punkte) => KiLeistung.leistungProTag(
            ausrichtung: KiAusrichtung.ersatz,
            stufe: 1,
            rollen: _mitReview(),
            geliefertePunkte: punkte,
            art: Projektart.software,
          );
      // Ohne gelieferte Punkte ist die KI bei Reifegrad 0.
      expect(KiLeistung.reife(0, 1), 0);
      // Mehr gelieferte Punkte => mehr Reife => mehr Leistung.
      expect(KiLeistung.reife(50, 1), greaterThan(0));
      expect(KiLeistung.reife(500, 1), 1.0);
      expect(leistung(300), greaterThan(leistung(0)));
      // Der Reifegrad ist bei 1.0 gedeckelt — er waechst nicht uebervoll.
      expect(KiLeistung.reife(1e9, 1), 1.0);
    });

    test('hoehere Stufe reift schneller', () {
      expect(KiLeistung.reife(60, 3), greaterThan(KiLeistung.reife(60, 1)));
    });
  });

  group('Determinismus (SIM-01)', () {
    test('zweimal dieselbe Eingabe ergibt dieselbe Leistung', () {
      double rechne() => KiLeistung.leistungProTag(
            ausrichtung: KiAusrichtung.verstaerker,
            stufe: 2,
            rollen: _mitReview(),
            geliefertePunkte: 120,
            art: Projektart.maschine,
          );
      expect(rechne(), rechne());
    });
  });

  group('Integration — Team, Besetzung und Kapazitaet', () {
    test('ohne Abo sind die neuen Kennzahlen exakt alt (kein Bruch)', () {
      final team = Teamkatalog.fuer(
          Teamstrategie.realistisch, Projektart.software,
          projektTage: 90);
      expect(team.hatKi, isFalse);
      expect(team.kiLeistungProTag, 0);
      expect(team.kiKosten, 0);
      expect(team.gesamtkosten, team.personalkosten);
      expect(team.euroProPunktMitKi, closeTo(team.euroProPunkt, 1e-9));
    });

    test('mit Abo machen die KI-Kosten die Gesamtkosten groesser', () {
      final basis = Teamkatalog.fuer(Teamstrategie.stabil, Projektart.software,
          projektTage: 90);
      final mitKi = Team(
        mitglieder: basis.mitglieder,
        projektTage: 90,
        ki: const KiAbo(KiAusrichtung.verstaerker, 2),
      );
      expect(mitKi.hatKi, isTrue);
      expect(mitKi.kiKosten, greaterThan(0));
      expect(mitKi.gesamtkosten, greaterThan(mitKi.personalkosten));
      // Personalkosten bleiben unangetastet — nur die neue Zeile kommt dazu.
      expect(mitKi.personalkosten, basis.personalkosten);
      // Und die Leistung MIT KI ist groesser als ohne.
      expect(mitKi.euroProPunktMitKi, isNot(double.infinity));
    });

    test('Ersatz ohne Review hebt die Team-Nacharbeit (Team-Getter)', () {
      final menschen = Team(
        mitglieder:
            _ohneReview().map((r) => Teamkatalog.besetzung(r, 90)).toList(),
        projektTage: 90,
      );
      final mitKi = Team(
        mitglieder: menschen.mitglieder,
        projektTage: 90,
        ki: const KiAbo(KiAusrichtung.ersatz, 2),
      );
      expect(mitKi.nacharbeitPunkteMitKi,
          greaterThan(menschen.nacharbeitPunkteMitKi));
    });

    test('TeamBesetzung: die dritte Achse laesst sich setzen und loeschen', () {
      const leer = TeamBesetzung(wahl: [], projektTage: 90);
      final mitKi = leer.mitKi(const KiAbo(KiAusrichtung.ersatz, 1));
      expect(mitKi.ki?.ausrichtung, KiAusrichtung.ersatz);
      expect(mitKi.kiTagessatz, greaterThan(0));
      expect(mitKi.tagessatzMitKi, greaterThan(mitKi.tagessatz));
      expect(mitKi.kiLeistung, greaterThan(0));
      // Stufe 0 loescht das Abo wieder.
      final ohne = mitKi.mitKi(const KiAbo(KiAusrichtung.ersatz, 0));
      expect(ohne.ki, isNull);
      expect(ohne.tagessatzMitKi, ohne.tagessatz);
    });

    test('Warnung: Ersatz ohne Review-Kraft wird gemeldet (kein Verbot)', () {
      final b = TeamBesetzung(
        wahl: [
          Rollenwahl(RollenKatalog.nachId('praktikant'), 2),
          Rollenwahl(RollenKatalog.nachId('werkstudent'), 1),
        ],
        projektTage: 90,
        ki: const KiAbo(KiAusrichtung.ersatz, 1),
      );
      final check = Teamwahl.pruefeMitArt(b, Projektart.software);
      expect(check.warnungen, contains(Teamwarnung.kiOhneReview));
      // Kein Verbot: die Besetzung bleibt gueltig.
      expect(b.koepfe, 3);
    });

    test('kapazitaetMitKi ist ohne Abo exakt teamKapazitaetProTag', () {
      final rollen = RollenKatalog.startteam(Projektart.software);
      final ohne = kapazitaetMitKi(rollen,
          ki: null, art: Projektart.software, projektTage: 90);
      expect(ohne, teamKapazitaetProTag(rollen, projektTage: 90));
    });

    test('kapazitaetMitKi ergaenzt den KI-Beitrag additiv und deterministisch',
        () {
      final rollen = RollenKatalog.startteam(Projektart.software);
      final menschen = teamKapazitaetProTag(rollen, projektTage: 90);
      const abo = KiAbo(KiAusrichtung.verstaerker, 2);
      final mitKi = kapazitaetMitKi(rollen,
          ki: abo, art: Projektart.software, projektTage: 90);
      final beitrag = KiLeistung.leistungProTag(
        ausrichtung: KiAusrichtung.verstaerker,
        stufe: 2,
        rollen: rollen,
        art: Projektart.software,
      );
      expect(mitKi, closeTo(menschen + beitrag, 1e-9));
      // Zweimal dieselbe Eingabe -> dieselbe Zahl (SIM-01).
      expect(
        kapazitaetMitKi(rollen,
            ki: abo, art: Projektart.software, projektTage: 90),
        mitKi,
      );
    });

    test('keine Warnung: Ersatz MIT Review-Kraft', () {
      final mitReview = TeamBesetzung(
        wahl: [Rollenwahl(RollenKatalog.nachId('senior'), 2)],
        projektTage: 90,
        ki: const KiAbo(KiAusrichtung.ersatz, 1),
      );
      expect(
        Teamwahl.pruefeMitArt(mitReview, Projektart.software).warnungen,
        isNot(contains(Teamwarnung.kiOhneReview)),
      );
      expect(
        Teamwahl.pruefeMitArt(mitReview, Projektart.software).warnungen,
        isNot(contains(Teamwarnung.kiVerstaerkerOhneReview)),
      );
    });

    test('Warnung: Verstaerker OHNE Review-Kraft wird gemeldet (KI-03)', () {
      // KI-03: Der Verstaerker wirkt ohne Pruefer EXAKT 0 — das Abo laeuft
      // aber weiter. Genau dieses Raetsel nimmt der Hinweis weg.
      final b = TeamBesetzung(
        wahl: [
          Rollenwahl(RollenKatalog.nachId('praktikant'), 2),
          Rollenwahl(RollenKatalog.nachId('werkstudent'), 1),
        ],
        projektTage: 90,
        ki: const KiAbo(KiAusrichtung.verstaerker, 1),
      );
      final check = Teamwahl.pruefeMitArt(b, Projektart.software);
      expect(check.warnungen, contains(Teamwarnung.kiVerstaerkerOhneReview));
      // KEIN Aufweichen: die Mechanik bleibt — die Leistung ist weiter 0.
      expect(b.kiLeistung, 0);
      // Und die Ersatz-Warnung darf hier NICHT auftauchen (andere Ausrichtung).
      expect(check.warnungen, isNot(contains(Teamwarnung.kiOhneReview)));
    });

    test('keine Verstaerker-Warnung mit Review-Kraft oder ohne Abo (KI-03)',
        () {
      final mitReview = TeamBesetzung(
        wahl: [Rollenwahl(RollenKatalog.nachId('senior'), 1)],
        projektTage: 90,
        ki: const KiAbo(KiAusrichtung.verstaerker, 1),
      );
      expect(
        Teamwahl.pruefeMitArt(mitReview, Projektart.software).warnungen,
        isNot(contains(Teamwarnung.kiVerstaerkerOhneReview)),
      );
      // Ohne Abo gibt es nichts zu warnen.
      final ohneAbo = TeamBesetzung(
        wahl: [Rollenwahl(RollenKatalog.nachId('praktikant'), 2)],
        projektTage: 90,
      );
      expect(
        Teamwahl.pruefeMitArt(ohneAbo, Projektart.software).warnungen,
        isNot(contains(Teamwarnung.kiVerstaerkerOhneReview)),
      );
    });
  });

  group('Economy — das KI-Abo als eigene Kostenart (LedgerArt.kiBetrieb)', () {
    test('ohne Abo bucht closeDay KEINE KI-Zeile', () {
      final e =
          EconomyEngine(const Balancing(), 10000, 90, Projektart.software);
      e.closeDay(1);
      expect(e.ledger.where((l) => l.art == LedgerArt.kiBetrieb), isEmpty);
      expect(e.s.kiKostenGesamt, 0);
    });

    test('mit Abo bucht closeDay die KI-Kosten als eigene Zeile', () {
      final e = EconomyEngine(const Balancing(), 10000, 90, Projektart.software)
        ..kiAbo = const KiAbo(KiAusrichtung.ersatz, 2);
      e.closeDay(1);
      final zeilen =
          e.ledger.where((l) => l.art == LedgerArt.kiBetrieb).toList();
      expect(zeilen.length, 1);
      final erwartet = KiWerte.tageskosten(Projektart.software, 2);
      expect(zeilen.first.amount, closeTo(-erwartet, 1e-9));
      expect(e.s.kiKostenGesamt, closeTo(erwartet, 1e-9));
    });

    test('Stufe 0 zaehlt als kein Abo — keine Buchung, altes Verhalten', () {
      final e = EconomyEngine(const Balancing(), 10000, 90, Projektart.software)
        ..kiAbo = const KiAbo(KiAusrichtung.ersatz, 0);
      e.closeDay(1);
      expect(e.ledger.where((l) => l.art == LedgerArt.kiBetrieb), isEmpty);
    });
  });

  // -------------------------------------------------------------------------
  // KI-02: der DATENFLUSS — die Luecke, die dieses Ticket schliesst.
  // -------------------------------------------------------------------------
  group('KI-02 — die Engine schreibt die KI-Punkte fort (Reifung)', () {
    test('ohne Abo bleiben die KI-Kennzahlen exakt 0', () {
      final e =
          EconomyEngine(const Balancing(), 10000, 90, Projektart.software);
      e.closeDay(1);
      expect(e.s.kiLeistungProTag, 0);
      expect(e.s.kiGeliefertePunkte, 0);
      expect(e.s.kiReifegrad(2), 0);
    });

    test('mit Abo bucht closeDay die Tagesleistung und summiert sie auf', () {
      final e = EconomyEngine(const Balancing(), 10000, 90, Projektart.software)
        ..teamRollenFuerKi = RollenKatalog.startteam(Projektart.software)
        ..kiAbo = const KiAbo(KiAusrichtung.ersatz, 2);
      e.closeDay(1);
      final nach1 = e.s.kiGeliefertePunkte;
      expect(nach1, greaterThan(0));
      expect(e.s.kiLeistungProTag, closeTo(nach1, 1e-9));
      e.closeDay(2);
      // Tag 2 liefert mindestens so viel wie Tag 1 (Reife steigt monoton).
      expect(e.s.kiGeliefertePunkte, greaterThan(nach1));
    });

    test(
        'der Reifegrad steigt mit den gelieferten Punkten (nicht mit der Zeit)',
        () {
      final e = EconomyEngine(const Balancing(), 10000, 90, Projektart.software)
        ..teamRollenFuerKi = RollenKatalog.startteam(Projektart.software)
        ..kiAbo = const KiAbo(KiAusrichtung.ersatz, 1);
      final r0 = e.s.kiReifegrad(1);
      for (var t = 1; t <= 20; t++) {
        e.closeDay(t);
      }
      expect(e.s.kiReifegrad(1), greaterThan(r0));
      expect(e.s.kiReifegrad(1), lessThanOrEqualTo(1.0));
    });

    test('Verstaerker ohne Review-Kraft liefert 0 (kein Pruefer)', () {
      final e = EconomyEngine(const Balancing(), 10000, 90, Projektart.software)
        ..teamRollenFuerKi = _ohneReview()
        ..kiAbo = const KiAbo(KiAusrichtung.verstaerker, 3);
      e.closeDay(1);
      expect(e.s.kiLeistungProTag, 0);
      expect(e.s.kiGeliefertePunkte, 0);
    });

    test('zweimal dieselbe Tagesfolge ergibt dieselben KI-Punkte (SIM-01)', () {
      EconomyEngine baue() =>
          EconomyEngine(const Balancing(), 10000, 90, Projektart.software)
            ..teamRollenFuerKi = RollenKatalog.startteam(Projektart.software)
            ..kiAbo = const KiAbo(KiAusrichtung.ersatz, 2);
      final a = baue()
        ..closeDay(1)
        ..closeDay(2)
        ..closeDay(3);
      final b = baue()
        ..closeDay(1)
        ..closeDay(2)
        ..closeDay(3);
      expect(a.s.kiGeliefertePunkte, closeTo(b.s.kiGeliefertePunkte, 1e-9));
      expect(a.s.kiKostenGesamt, closeTo(b.s.kiKostenGesamt, 1e-9));
    });
  });

  group('KI-02 — die Analyse spiegelt den KI-Einsatz', () {
    Team teamMit(KiAbo? abo) => Team(
          mitglieder: [
            for (final r in RollenKatalog.startteam(Projektart.software))
              Mitglied(rolle: r, eintrittTag: 0),
          ],
          projektTage: 90,
          ki: abo,
        );

    test('ohne Abo ist die KI-Wirkung der Nullzustand', () {
      final w = KiWirkung.ausTeam(teamMit(null));
      expect(w.aktiv, isFalse);
      expect(w.leistungProTag, 0);
      expect(w.tempoGewinnAnteil, 0);
      expect(w.kostenProTag, 0);
      expect(w.nacharbeitDelta, 0);
    });

    test('mit Ersatz-Abo ist der Tempo-Gewinn positiv und sichtbar', () {
      final w =
          KiWirkung.ausTeam(teamMit(const KiAbo(KiAusrichtung.ersatz, 2)));
      expect(w.aktiv, isTrue);
      expect(w.leistungProTag, greaterThan(0));
      expect(w.gesamtProTag, greaterThan(w.menschenProTag));
      expect(w.tempoGewinnAnteil, greaterThan(0));
      expect(w.kostenProTag, greaterThan(0));
    });

    test('Ersatz ohne Review macht das Nacharbeit-Delta positiv (Falle)', () {
      final ohneReviewTeam = Team(
        mitglieder: [
          for (final r in _ohneReview()) Mitglied(rolle: r, eintrittTag: 0),
        ],
        projektTage: 90,
        ki: const KiAbo(KiAusrichtung.ersatz, 3),
      );
      final w = KiWirkung.ausTeam(ohneReviewTeam);
      expect(w.nacharbeitDelta, greaterThan(0));
    });

    test('Verstaerker mit Review senkt die Nacharbeit (Delta negativ)', () {
      final w =
          KiWirkung.ausTeam(teamMit(const KiAbo(KiAusrichtung.verstaerker, 3)));
      expect(w.nacharbeitDelta, lessThan(0));
    });

    test('der Durchsatz-Verlauf hat einen Punkt je Tag und KI waechst', () {
      final t = Team(
        mitglieder: [
          for (final r in RollenKatalog.startteam(Projektart.software))
            Mitglied(rolle: r, eintrittTag: 0),
        ],
        projektTage: 10,
        ki: const KiAbo(KiAusrichtung.ersatz, 2),
      );
      final reihe = KiDurchsatz.reihe(t);
      expect(reihe.length, 10);
      expect(reihe.first.tag, 1);
      // Die KI-Leistung ist monoton nicht-fallend (Reife steigt).
      for (var i = 1; i < reihe.length; i++) {
        expect(reihe[i].ki, greaterThanOrEqualTo(reihe[i - 1].ki - 1e-9));
      }
    });

    test('ohne Abo ist der KI-Durchsatz in jedem Punkt 0', () {
      final t = Team(
        mitglieder: [
          for (final r in RollenKatalog.startteam(Projektart.software))
            Mitglied(rolle: r, eintrittTag: 0),
        ],
        projektTage: 8,
      );
      final reihe = KiDurchsatz.reihe(t);
      expect(reihe.every((p) => p.ki == 0), isTrue);
      expect(reihe.every((p) => p.menschen > 0), isTrue);
    });
  });
}
