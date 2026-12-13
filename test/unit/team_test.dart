// Tests fuer das Team ueber die Zeit (team.dart).
//
// WAS HIER GEPRUEFT WIRD — und warum:
// Das Team ist die zweite grosse Lektion des Spiels. Die erste ist, dass
// ein billiger Stundensatz NICHT billig ist. Die zweite ist, dass ein
// Wechsel nicht nur eine Stelle kostet, sondern ZEIT: wer geht, nimmt
// Wissen mit, und wer kommt, braucht Einarbeitung — die man bezahlt,
// ohne dass sie Punkte bringt.
//
// Der Test, auf den es ankommt, ist [billig ist je Punkt der TEUERSTE
// Kurs]. Er ist die Widerlegung der Intuition. Wenn er faellt, ist die
// ganze Teamstrategie-Achse des Spiels kaputt — dann waere "billig" eine
// sinnvolle Wahl, und die Lektion faende nie statt.

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/team.dart';
import 'package:gitquest/core/vertrag.dart';

void main() {
  group('Einarbeitung — die Rechnung, die niemand aufstellt', () {
    test('verlorene Punkte wachsen mit der Dauer und sinken mit der Erfahrung',
        () {
      const lang = Einarbeitung(tage: 15, leistungsAnteil: 0.3);
      const kurz = Einarbeitung(tage: 3, leistungsAnteil: 0.7);
      // Derselbe Mensch, zwei Einarbeitungen: die lange kostet mehr.
      expect(lang.verlorenePunkte(2.0), greaterThan(kurz.verlorenePunkte(2.0)));
    });

    test('ein voll leistender Neuer verliert nichts', () {
      const keine = Einarbeitung(tage: 10, leistungsAnteil: 1.0);
      expect(keine.verlorenePunkte(3.0), 0);
      expect(keine.verloreneStunden(), 0);
    });

    test('die verlorenen Stunden sind bezahlte, aber unproduktive Zeit', () {
      // 8 Stunden am Tag — das ist die Zahl, die auf der Rechnung steht.
      const e = Einarbeitung(tage: 10, leistungsAnteil: 0.5);
      expect(e.verloreneStunden(), 10 * 8 * 0.5);
    });

    test('Erfahrung verkuerzt die Einarbeitung — gemessen am Katalog', () {
      final senior =
          Teamkatalog.einarbeitungFuer(RollenKatalog.nachId('senior'));
      final junior =
          Teamkatalog.einarbeitungFuer(RollenKatalog.nachId('junior'));
      final prakti =
          Teamkatalog.einarbeitungFuer(RollenKatalog.nachId('praktikant'));
      expect(senior.tage, lessThan(junior.tage));
      expect(junior.tage, lessThan(prakti.tage));
      // Und wer schneller eingearbeitet ist, bringt in der Zeit mehr.
      expect(senior.leistungsAnteil, greaterThan(junior.leistungsAnteil));
    });
  });

  group('Mitglied — Anwesenheit und Leistung ueber die Zeit', () {
    final rolle = RollenKatalog.nachId('entwickler'); // 2,4 P/Tag

    test('vor dem Eintritt leistet niemand etwas', () {
      final m = Mitglied(
        rolle: rolle,
        eintrittTag: 10,
        einarbeitung: Teamkatalog.einarbeitungFuer(rolle),
      );
      expect(m.istAmTag(9), isFalse);
      expect(m.leistungAmTag(9), 0);
    });

    test('in der Einarbeitung leistet er nur einen Anteil', () {
      final m = Mitglied(
        rolle: rolle,
        eintrittTag: 0,
        einarbeitung: Teamkatalog.einarbeitungFuer(rolle),
      );
      final e = m.einarbeitung;
      final inEinarbeitung = m.leistungAmTag(e.tage - 1);
      final danach = m.leistungAmTag(e.tage);
      expect(m.inEinarbeitung(e.tage - 1), isTrue);
      expect(m.inEinarbeitung(e.tage), isFalse);
      expect(inEinarbeitung, lessThan(danach));
      expect(danach, closeTo(rolle.punkteProTag, 0.001));
      // Die Leistung in der Einarbeitung ist genau der Anteil.
      expect(inEinarbeitung,
          closeTo(rolle.punkteProTag * e.leistungsAnteil, 0.001));
    });

    test('nach dem Austritt leistet niemand mehr etwas', () {
      final m = Mitglied(
        rolle: rolle,
        eintrittTag: 0,
        austrittTag: 30,
        einarbeitung: Teamkatalog.einarbeitungFuer(rolle),
      );
      expect(m.istAmTag(29), isTrue);
      expect(m.istAmTag(30), isFalse);
      expect(m.leistungAmTag(30), 0);
      expect(m.wechselt, isTrue);
    });

    test('wer bis zum Ende bleibt, wechselt nicht', () {
      final m = Mitglied(
        rolle: rolle,
        eintrittTag: 0,
        einarbeitung: Teamkatalog.einarbeitungFuer(rolle),
      );
      expect(m.wechselt, isFalse);
      expect(m.austrittTag, isNull);
    });

    test('die Anwesenheit ist auf den Projektzeitraum begrenzt', () {
      final m = Mitglied(
        rolle: rolle,
        eintrittTag: 0,
        austrittTag: 200, // laenger als das Projekt
        einarbeitung: Teamkatalog.einarbeitungFuer(rolle),
      );
      // Wer nach dem Projektende austritt, war trotzdem nur bis zum Ende da.
      expect(m.anwesenheitBis(90), 90);
    });
  });

  group('Team — die Besetzung ueber die Zeit rechnen', () {
    test('die Nennleistung ist der Gesamtertrag ohne jeden Abzug', () {
      // KORREKTUR EINES EIGENEN TESTFEHLERS (2026-09-27):
      // Hier stand `closeTo(summe der punkteProTag, 0.001)` mit 5.5 als
      // Erwartung — und fiel mit ACTUAL 495 rot. 5,5 P/Tag * 90 Tage =
      // 495. `nennLeistung` summiert JEDEN TAG JEDER PERSON, ist also
      // eine Menge ueber die Projektzeit, keine Rate je Tag. Mein Test
      // hatte die falsche Einheit; das Modul war richtig.
      //
      // Die richtige Aussage: die Nennleistung ist die Summe der
      // Tagesleistungen ohne Einarbeitungs- oder Wechselabzug.
      final t = Teamkatalog.fuer(
        Teamstrategie.stabil,
        Projektart.software,
        projektTage: 90,
      );
      var erwartet = 0.0;
      for (var tag = 0; tag < 90; tag++) {
        for (final m in t.mitglieder) {
          if (m.istAmTag(tag)) erwartet += m.rolle.punkteProTag;
        }
      }
      expect(t.nennLeistung, closeTo(erwartet, 0.001));
      // Und sie liegt ueber der tatsaechlichen Leistung — das ist der
      // Abzug, den Einarbeitung und Wechsel kosten.
      expect(t.nennLeistung, greaterThan(t.gesamtPunkte));
    });

    test(
        'die Gesamtleistung ist KLEINER als die Nennleistung — Einarbeitung kostet',
        () {
      for (final s in Teamstrategie.values) {
        final t = Teamkatalog.fuer(s, Projektart.software, projektTage: 90);
        expect(t.gesamtPunkte, lessThan(t.nennLeistung),
            reason: 'Strategie ${s.bezeichnung}: irgendwo muss '
                'Einarbeitung verloren gehen');
        expect(t.leistungsVerlust, greaterThan(0));
      }
    });

    test('der Leistungsverlust ist nie groesser als die Nennleistung', () {
      for (final s in Teamstrategie.values) {
        for (final art in Projektart.values) {
          final t = Teamkatalog.fuer(s, art, projektTage: art.empfohleneTage);
          expect(t.verlustAnteil, inInclusiveRange(0.0, 1.0));
        }
      }
    });

    test('der Wechsel ist ein Ereignis, nicht eine Zahl', () {
      final t = Teamkatalog.fuer(
        Teamstrategie.billig,
        Projektart.software,
        projektTage: 90,
      );
      expect(t.wechselAnzahl, greaterThan(0),
          reason: 'Der billige Kurs lebt von Wechseln — sonst waere '
              'die Lektion nicht da');
      expect(t.ereignisTage, isNotEmpty);
      // Jeder Ereignistag liegt im Projekt.
      for (final tag in t.ereignisTage) {
        expect(tag, inInclusiveRange(0, 90));
      }
    });

    test('der stabile Kurs kennt keinen einzigen Wechsel', () {
      for (final art in Projektart.values) {
        final t = Teamkatalog.fuer(
          Teamstrategie.stabil,
          art,
          projektTage: art.empfohleneTage,
        );
        expect(t.wechselAnzahl, 0,
            reason: 'Stabil heisst stabil — ohne Wechsel, ohne '
                'Nachfolger-Einarbeitung');
      }
    });

    test('die Koepfe nehmen ab, wenn jemand geht', () {
      // Beim billigen Kurs geht ein Praktikant nach 25 Tagen und wird
      // ersetzt. Direkt nach dem Austritt und vor dem Eintritt des
      // Nachfolgers muss die Kopfzahl kurzzeitig kleiner werden — sonst
      // waere der Wechsel nur auf dem Papier.
      final t = Teamkatalog.fuer(
        Teamstrategie.billig,
        Projektart.software,
        projektTage: 90,
      );
      final werte = [for (var d = 0; d <= 90; d++) t.koepfeAm(d)];
      final minimum = werte.reduce((a, b) => a < b ? a : b);
      final maximum = werte.reduce((a, b) => a > b ? a : b);
      expect(minimum, lessThan(maximum),
          reason: 'Ein Wechsel ohne Luecke waere kein Wechsel');
    });
  });

  group('Teamstrategie — die Lektion in Zahlen', () {
    // Alle drei Kurse auf demselben Projekt, damit der Vergleich fair ist.
    double euroProPunkt(Teamstrategie s, Projektart art) =>
        Teamkatalog.fuer(s, art, projektTage: art.empfohleneTage).euroProPunkt;

    test('billig ist je Stunde der guenstigste Kurs — das ist der Koeder', () {
      final stabil = Teamkatalog.fuer(Teamstrategie.stabil, Projektart.software,
          projektTage: 90);
      final billig = Teamkatalog.fuer(Teamstrategie.billig, Projektart.software,
          projektTage: 90);
      expect(billig.satz, lessThan(stabil.satz),
          reason: 'Billig MUSS beim Stundensatz guenstiger aussehen — '
              'sonst gaebe es die Falle nicht');
    });

    test('billig ist je PUNKT der teuerste Kurs — die Widerlegung', () {
      // DER TEST, AUF DEN ES ANKOMMT (GEMESSEN 2026-09-27):
      // Stabil 179 EUR/P, Realistisch 185 EUR/P, Billig 206 EUR/P.
      // Die Ordnung muss monoton sein: billiger Satz -> teurer je Punkt.
      final stabil = euroProPunkt(Teamstrategie.stabil, Projektart.software);
      final realistisch =
          euroProPunkt(Teamstrategie.realistisch, Projektart.software);
      final billig = euroProPunkt(Teamstrategie.billig, Projektart.software);
      expect(billig, greaterThan(stabil),
          reason: 'Der billige Kurs muss je Punkt teurer sein — '
              'sonst stimmt die Einarbeitungsrechnung nicht. '
              'Aktuell: billig ${billig.toStringAsFixed(1)}, '
              'stabil ${stabil.toStringAsFixed(1)} EUR/P');
      expect(realistisch, inInclusiveRange(stabil, billig),
          reason: 'Realistisch liegt zwischen stabil und billig — '
              'das ist der ehrliche Mittelweg');
    });

    test('der Verlustanteil steigt mit der Fluktuation', () {
      final stabil = Teamkatalog.fuer(Teamstrategie.stabil, Projektart.software,
          projektTage: 90);
      final billig = Teamkatalog.fuer(Teamstrategie.billig, Projektart.software,
          projektTage: 90);
      expect(billig.verlustAnteil, greaterThan(stabil.verlustAnteil),
          reason: 'Mehr Wechsel = mehr Einarbeitung = mehr verlorene '
              'Leistung');
    });

    test('der billige Kurs hat den hoeheren Fehleranteil JE PUNKT', () {
      // KORREKTUR EINES EIGENEN TESTFEHLERS (2026-09-27):
      // Hier stand `billig.nacharbeitPunkte > stabil.nacharbeitPunkte` —
      // und fiel rot: 16,27 gegen 30,32.
      //
      // Der Fund ist lehrreich, deshalb steht er hier: `nacharbeitPunkte`
      // ist eine ABSOLUTE Menge ueber alle Tage, kein Anteil. Der stabile
      // Kurs liefert viel mehr Punkte, also faellt auch bei kleinerem
      // Fehleranteil eine groessere absolute Nacharbeit an. Die beiden
      // Zahlen zu vergleichen war meine falsche Frage.
      //
      // Die QUALITAET eines Teams vergleicht man ueber den gewichteten
      // Fehleranteil (RollenKatalog.teamNacharbeit) — und die WIRKUNG
      // ueber euroProPunkt, in dem Nacharbeit, Wechsel und Einarbeitung
      // schon eingerechnet sind.
      final billig = Teamkatalog.fuer(Teamstrategie.billig, Projektart.software,
          projektTage: 90);
      final stabil = Teamkatalog.fuer(Teamstrategie.stabil, Projektart.software,
          projektTage: 90);

      // 1. Die Qualitaet: billig arbeitet fehlerhafter, je Punkt.
      expect(RollenKatalog.teamNacharbeit(billig.alleRollen),
          greaterThan(RollenKatalog.teamNacharbeit(stabil.alleRollen)),
          reason: 'Praktikanten machen mehr Fehler je Punkt als Senioren');

      // 2. Die Wirkung: und deshalb ist billig je Punkt teurer, obwohl
      //    es je Punkt MEHR Nacharbeit hat UND mehr Punkte liefert.
      expect(billig.nacharbeitPunkte, greaterThan(0));
      expect(billig.euroProPunkt, greaterThan(stabil.euroProPunkt),
          reason: 'Die vergleichbare Kennzahl ist euroProPunkt, nicht '
              'die absolute Nacharbeit');
    });

    test('jeder Kurs liefert fuer jede Projektart ein sinnvolles Team', () {
      for (final s in Teamstrategie.values) {
        for (final art in Projektart.values) {
          final t = Teamkatalog.fuer(s, art, projektTage: art.empfohleneTage);
          expect(t.mitglieder, isNotEmpty);
          expect(t.gesamtPunkte, greaterThan(0),
              reason: '${s.bezeichnung} auf ${art.bezeichnung} liefert '
                  'keine Leistung');
          expect(t.euroProPunkt.isFinite, isTrue);
          expect(t.urteil(), isNotEmpty);
        }
      }
    });

    test('das Urteil nennt einen Vor- und einen Nachteil', () {
      for (final s in Teamstrategie.values) {
        final t = Teamkatalog.fuer(s, Projektart.software, projektTage: 90);
        expect(t.urteil().length, greaterThan(40),
            reason: '${s.bezeichnung}: ein Urteil ohne Begruendung '
                'ist keine Lektion');
      }
    });

    test('die drei Strategien beschreiben sich unterschiedlich', () {
      final texte = Teamstrategie.values.map((s) => s.beschreibung).toSet();
      expect(texte.length, Teamstrategie.values.length,
          reason: 'Zwei Strategien mit demselben Text waeren eine');
    });
  });

  group('Teamkatalog — Besetzung ist deterministisch (SIM-01)', () {
    test('zweimal bauen ergibt dasselbe Team', () {
      for (final s in Teamstrategie.values) {
        final a = Teamkatalog.fuer(s, Projektart.software, projektTage: 90);
        final b = Teamkatalog.fuer(s, Projektart.software, projektTage: 90);
        expect(a.gesamtPunkte, b.gesamtPunkte);
        expect(a.wechselAnzahl, b.wechselAnzahl);
        expect(a.euroProPunkt, b.euroProPunkt);
      }
    });

    test('die Verweildauer sinkt mit dem Preis — das ist die Ursache', () {
      final prakti =
          Teamkatalog.verweildauerFuer(RollenKatalog.nachId('praktikant'));
      final werk =
          Teamkatalog.verweildauerFuer(RollenKatalog.nachId('werkstudent'));
      final senior =
          Teamkatalog.verweildauerFuer(RollenKatalog.nachId('senior'));
      expect(prakti, isNotNull);
      expect(werk, isNotNull);
      expect(prakti!, lessThan(werk!));
      // Wer teuer ist, bleibt — sonst waere die Investition sinnlos.
      expect(senior, isNull);
    });

    test('ein Austritt liegt nie nach dem Projektende', () {
      for (final s in Teamstrategie.values) {
        final t = Teamkatalog.fuer(s, Projektart.software, projektTage: 60);
        for (final m in t.mitglieder) {
          if (m.austrittTag != null) {
            expect(m.austrittTag!, lessThanOrEqualTo(60));
          }
        }
      }
    });
  });
}
