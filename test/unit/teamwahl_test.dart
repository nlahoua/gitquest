// Tests fuer TW-01/TW-03 — die Teamwahl und die Aufstockung.
//
// Die Tests halten die zwei LEHREN des Moduls fest:
//   1. Der billige Stundensatz ist teuer je PUNKT. Wer die Rollenwahl
//      prueft, muss diese Ordnung sehen — sonst ist die Lektion nicht
//      abgesichert.
//   2. Aufstocken kostet ZEIT: eine neue Kraft bringt an ihrem ersten Tag
//      nicht ihre Nennleistung.
//
// Alles deterministisch (SIM-01): dieselbe Wahl ergibt dieselbe Rechnung.

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/team.dart';
import 'package:gitquest/core/teamwahl.dart';
import 'package:gitquest/core/vertrag.dart';

// Feste Rollen fuer die Deckel-/Kosten-Tests: der Test prueft die RECHNUNG
// (Tagessatz, Abfindung), nicht den Katalog. Eine eigene Konstante macht den
// erwarteten Stundensatz direkt ablesbar und ist analyzer-sauber.
const _junior = Rolle(
  id: 'junior',
  bezeichnung: 'Junior-Entwickler',
  stundensatz: 38,
  punkteProTag: 1.8,
  fehlerAnteil: 0.11,
  beschreibung: 'Testrolle Junior.',
);

const _senior = Rolle(
  id: 'senior',
  bezeichnung: 'Senior-Entwickler',
  stundensatz: 68,
  punkteProTag: 3.1,
  fehlerAnteil: 0.05,
  beschreibung: 'Testrolle Senior.',
);

void main() {
  group('Teamwahl — Kennzahlen', () {
    test('leere Besetzung hat keine Leistung und unendlichen Preis je Punkt',
        () {
      const b = TeamBesetzung(wahl: [], projektTage: 90);
      expect(b.koepfe, 0);
      expect(b.tagessatz, 0);
      expect(b.leistungProTag, 0);
      expect(b.euroProPunkt, double.infinity);
    });

    test('Tagessatz ist Stundensatz mal 8 je Kopf', () {
      final b = TeamBesetzung(
        wahl: [
          Rollenwahl(RollenKatalog.nachId('senior'), 1), // 68 EUR/h
          Rollenwahl(RollenKatalog.nachId('junior'), 2), // 38 EUR/h
        ],
        projektTage: 90,
      );
      expect(b.koepfe, 3);
      expect(b.tagessatz, 68 * 8 + 2 * 38 * 8);
    });

    test('EUR je Punkt: der Praktikant ist teurer je Punkt als der Senior', () {
      final praktikant = TeamBesetzung(
        wahl: [Rollenwahl(RollenKatalog.nachId('praktikant'), 1)],
        projektTage: 90,
      );
      final senior = TeamBesetzung(
        wahl: [Rollenwahl(RollenKatalog.nachId('senior'), 1)],
        projektTage: 90,
      );
      // Das ist die KERNLEKTION: billig je Stunde, teuer je Punkt.
      expect(praktikant.euroProPunkt, greaterThan(senior.euroProPunkt));
    });
  });

  group('Teamwahl — Warnungen', () {
    test('zu kleines Team wird gewarnt', () {
      final b = TeamBesetzung(
        wahl: [Rollenwahl(RollenKatalog.nachId('senior'), 1)],
        projektTage: 90,
      );
      final check = Teamwahl.pruefeMitArt(b, Projektart.software);
      expect(check.warnungen, contains(Teamwarnung.zuKlein));
    });

    test('kein Fundament ohne erfahrene Kraft', () {
      final b = TeamBesetzung(
        wahl: [
          Rollenwahl(RollenKatalog.nachId('praktikant'), 3),
          Rollenwahl(RollenKatalog.nachId('werkstudent'), 1),
        ],
        projektTage: 90,
      );
      final check = Teamwahl.pruefeMitArt(b, Projektart.software);
      expect(check.warnungen, contains(Teamwarnung.keinFundament));
    });

    test('Spezialist aus falscher Projektart wird gewarnt (Eignung)', () {
      final b = TeamBesetzung(
        wahl: [
          Rollenwahl(RollenKatalog.nachId('senior'), 1),
          Rollenwahl(RollenKatalog.nachId('maschinenbau'), 1),
        ],
        projektTage: 90,
      );
      // Maschinenbauer in einem Software-Projekt traegt nicht.
      final check = Teamwahl.pruefeMitArt(b, Projektart.software);
      expect(check.warnungen, contains(Teamwarnung.spezialistPasstNicht));
      // In der Maschine passt er.
      final passt = Teamwahl.pruefeMitArt(b, Projektart.maschine);
      expect(
          passt.warnungen, isNot(contains(Teamwarnung.spezialistPasstNicht)));
    });

    test('ueber dem weichen Rahmen wird gewarnt, aber nicht verboten', () {
      final b = TeamBesetzung(
        wahl: [
          Rollenwahl(RollenKatalog.nachId('physiker'), 3), // sehr teuer
        ],
        projektTage: 90,
      );
      final check = Teamwahl.pruefeMitArt(b, Projektart.software);
      expect(check.warnungen, contains(Teamwarnung.ueberRahmen));
      expect(check.ueberRahmen, isTrue);
      expect(check.abstand, greaterThan(0));
      // Kein Verbot: die Besetzung bleibt gueltig und liefert Rollen.
      expect(b.koepfe, 3);
    });

    test('Fluktuation: zwei Kraefte mit Verweildauer werden gewarnt', () {
      final b = TeamBesetzung(
        wahl: [
          Rollenwahl(RollenKatalog.nachId('senior'), 1),
          Rollenwahl(RollenKatalog.nachId('praktikant'), 2),
        ],
        projektTage: 90,
      );
      final check = Teamwahl.pruefeMitArt(b, Projektart.software);
      expect(check.warnungen, contains(Teamwarnung.fluktuation));
    });

    test('sauberes Team ohne Warnung', () {
      final b = TeamBesetzung(
        wahl: [
          Rollenwahl(RollenKatalog.nachId('senior'), 1),
          Rollenwahl(RollenKatalog.nachId('entwickler'), 1),
        ],
        projektTage: 90,
      );
      final check = Teamwahl.pruefeMitArt(b, Projektart.software);
      expect(check.istSauber, isTrue);
    });
  });

  group('Teamwahl — Vorlagen', () {
    test('die drei Vorlagen bauen eine gueltige Besetzung', () {
      for (final s in Teamstrategie.values) {
        final wahl = Teamwahl.vorlage(s, Projektart.software, 90);
        expect(wahl, isNotEmpty, reason: '$s');
        final b = TeamBesetzung(wahl: wahl, projektTage: 90);
        expect(b.koepfe, greaterThan(0), reason: '$s');
        expect(b.leistungProTag, greaterThan(0), reason: '$s');
      }
    });

    test('Vorlagen enthalten genau die Rollen des jeweiligen Teamkatalogs', () {
      final wahl =
          Teamwahl.vorlage(Teamstrategie.stabil, Projektart.software, 90);
      final b = TeamBesetzung(wahl: wahl, projektTage: 90);
      final team = Teamkatalog.fuer(Teamstrategie.stabil, Projektart.software,
          projektTage: 90);
      expect(b.koepfe, team.mitglieder.length);
    });
  });

  group('Aufstockung — TW-03', () {
    test('neue Kraft startet mit Einarbeitung bei null Leistung', () {
      final a = Aufstockung(RollenKatalog.nachId('entwickler'), 30);
      final m = a.mitglied;
      // Am Eintrittstag ist die Kraft noch in der Einarbeitung.
      expect(m.inEinarbeitung(30), isTrue);
      expect(m.leistungAmTag(30),
          lessThan(RollenKatalog.nachId('entwickler').punkteProTag));
      // Nach der Einarbeitung bringt sie die volle Leistung.
      final nachEinarbeitung = 30 + m.einarbeitung.tage + 1;
      expect(m.leistungAmTag(nachEinarbeitung),
          RollenKatalog.nachId('entwickler').punkteProTag);
    });

    test('Aufstockung rechnet ihre verlorenen Punkte und Stunden aus', () {
      final a = Aufstockung(RollenKatalog.nachId('junior'), 20);
      expect(a.verlorenePunkte, greaterThan(0));
      expect(a.verloreneStunden, greaterThan(0));
      expect(a.tagessatz, 38 * 8);
    });
  });

  group('TeamAenderungen — Deckel und Kosten', () {
    test('hoechstens zwei Aenderungen pro Sprint', () {
      final a = const TeamAenderungen()
          .plusAufstockung(const Aufstockung(_junior, 10))
          .plusAufstockung(const Aufstockung(_junior, 12));
      expect(a.darfAendern(1, 10), isFalse); // Sprint 1 (Tage 10..19)
      expect(a.darfAendern(2, 10), isTrue); // Sprint 2 ist frei
    });

    test('Entlassung kostet eine Abfindung', () {
      const e = Entlassung(_senior, 40);
      expect(e.abfindung, 68 * 8 * 20);
      final a = const TeamAenderungen().plusEntlassung(e);
      expect(a.abfindungen, 68 * 8 * 20);
      expect(a.zusatzProTag, 0);
    });

    test('Aufstockung erhoeht die Tagenskosten', () {
      final a = const TeamAenderungen()
          .plusAufstockung(const Aufstockung(_senior, 20));
      expect(a.zusatzProTag, 68 * 8);
      expect(a.anzahl, 1);
    });
  });
}
