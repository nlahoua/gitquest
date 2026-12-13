// OEK-16 (Review 5): Geschaeftsmodelle je Projektart.
//
// Der Test haelt fest, dass die vier Projektarten NICHT nur verschieden
// teuer sind, sondern VERSCHIEDENE Geschaefte: einmalig (Software,
// Maschine) gegen bestandsgebunden (Anlage, Medizinprodukt) — und dass die
// Zulassung den Bestandsertrag wirklich blockiert.
//
// Reine Daten und reine Rechnung — kein UI, kein Geraet (SIM-01).

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/geschaeftsmodell.dart';
import 'package:gitquest/core/projektart.dart';

void main() {
  group('OEK-16 — jedes Geschaeft hat einen Namen', () {
    test('jede Projektart hat genau ein Modell', () {
      expect(Geschaeftsmodell.alle.length, Projektart.values.length);
      for (final art in Projektart.values) {
        final m = Geschaeftsmodell.fuer(art);
        expect(m.art, art);
      }
    });

    test('Name, Kurzbeschreibung und Quellen sind gesetzt', () {
      final namen = <String>{};
      for (final m in Geschaeftsmodell.alle) {
        expect(m.name.trim(), isNotEmpty);
        expect(namen.add(m.name), isTrue, reason: 'Doppelter Name: ${m.name}');
        expect(m.kurz.length, greaterThan(20),
            reason: '${m.name}: die Kurzbeschreibung ist keine Worthuelle.');
        expect(m.quellen, isNotEmpty,
            reason: '${m.name}: ein Geschaeft ohne Ertragsquelle.');
        for (final q in m.quellen) {
          expect(q.bezeichnung.trim(), isNotEmpty);
          expect(q.erlaeuterung.length, greaterThan(20),
              reason: '${q.bezeichnung}: die Erklaerung ist keine Worthuelle.');
        }
      }
    });
  });

  group('OEK-16 — einmalig gegen wiederkehrend', () {
    test('Software und Maschine verdienen einmalig', () {
      for (final art in [Projektart.software, Projektart.maschine]) {
        final m = Geschaeftsmodell.fuer(art);
        expect(m.ertragsarten, [Ertragsart.einmalig],
            reason: '${m.name} lebt vom Verkauf, nicht vom Bestand.');
        expect(m.mehrkundenFaehig, isFalse);
      }
    });

    test('Anlage und Medizinprodukt verdienen am Bestand', () {
      for (final art in [Projektart.anlage, Projektart.medizinprodukt]) {
        final m = Geschaeftsmodell.fuer(art);
        expect(m.ertragsarten.length, 2,
            reason: '${m.name}: Einstieg UND Betrieb.');
        expect(m.ertragsarten, contains(Ertragsart.wiederkehrend));
        expect(m.mehrkundenFaehig, isTrue);
      }
    });

    test('Mehrkundenfaehigkeit folgt dem Bestand, nicht der Art-Zahl', () {
      for (final m in Geschaeftsmodell.alle) {
        expect(m.mehrkundenFaehig, m.art.lebtVomBestand);
      }
    });
  });

  group('OEK-16 — die Hochrechnung ist ehrlich', () {
    test('ohne Einheiten bleibt alles bei 0 (keine Leerbuchung)', () {
      final b = Geschaeftsmodell.fuer(Projektart.anlage)
          .hochrechnung(grundertrag: 10000, einheiten: 0, monat: 12);
      expect(b.einmalig, 0);
      expect(b.wiederkehrend, 0);
      expect(b.gesamt, 0);
    });

    test('Software bringt NUR den einmaligen Ertrag — der Bestand ist 0', () {
      final m = Geschaeftsmodell.fuer(Projektart.software);
      final b = m.hochrechnung(grundertrag: 10000, einheiten: 1, monat: 36);
      expect(b.einmalig, 10000);
      expect(b.wiederkehrend, 0);
      expect(b.bestandTraegt, isFalse);
    });

    test('beim Betreibermodell holt der Betrieb den Aufbau ein', () {
      // Das ist der Kernsatz der Anforderung: derselbe Kunde, andere Art —
      // beim Anlagenbau ist der Einstieg klein und der Bestand gross.
      final m = Geschaeftsmodell.fuer(Projektart.anlage);
      final frueh = m.hochrechnung(grundertrag: 10000, einheiten: 1, monat: 1);
      final spaet = m.hochrechnung(grundertrag: 10000, einheiten: 1, monat: 36);

      expect(frueh.einmalig, lessThan(10000),
          reason: 'der Aufbau ist bewusst niedrig angesetzt');
      expect(spaet.wiederkehrend, greaterThan(spaet.einmalig),
          reason: 'nach 36 Monaten traegt der Betrieb den Aufbau');
      expect(spaet.bestandTraegt, isTrue);
      expect(frueh.bestandTraegt, isFalse);
    });

    test('der Bestandsertrag waechst mit Monat UND Einheiten', () {
      final m = Geschaeftsmodell.fuer(Projektart.anlage);
      final eins = m.hochrechnung(grundertrag: 10000, einheiten: 1, monat: 3);
      final zwei = m.hochrechnung(grundertrag: 10000, einheiten: 2, monat: 3);
      expect(zwei.wiederkehrend, closeTo(eins.wiederkehrend * 2, 0.001));
      expect(zwei.einmalig, closeTo(eins.einmalig * 2, 0.001));
    });

    test('ohne Zulassung kein Bestandsertrag beim Medizinprodukt', () {
      final m = Geschaeftsmodell.fuer(Projektart.medizinprodukt);
      final ohne = m.hochrechnung(grundertrag: 10000, einheiten: 1, monat: 12);
      final mit = m.hochrechnung(
          grundertrag: 10000, einheiten: 1, monat: 12, erledigt: ['zulassung']);
      expect(ohne.wiederkehrend, 0,
          reason: 'verboten ist verboten — kein Ertrag ohne Freigabe');
      expect(mit.wiederkehrend, greaterThan(0));
    });

    test('die Rechnung ist deterministisch (SIM-01)', () {
      final m = Geschaeftsmodell.fuer(Projektart.medizinprodukt);
      final a = m.hochrechnung(
          grundertrag: 10000, einheiten: 2, monat: 9, erledigt: ['zulassung']);
      final b = m.hochrechnung(
          grundertrag: 10000, einheiten: 2, monat: 9, erledigt: ['zulassung']);
      expect(a.einmalig, b.einmalig);
      expect(a.wiederkehrend, b.wiederkehrend);
    });
  });
}
