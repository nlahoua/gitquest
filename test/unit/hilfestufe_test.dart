// LRN-07 (Review 5): Hilfen, die mit dem Können abnehmen.
//
// Der Test hält fünf Dinge fest:
//   1. Am Anfang ist die Hilfe VOLL — und ohne Antworten schaltet nichts ab
//      (die Quote 0 von 0 ist kein Beweis für Können).
//   2. Die Rampe baut in der Reihenfolge ab, in der man Hilfe abbaut: erst
//      die Tipps, dann die Rahmung, zuletzt der Beleg.
//   3. Die Abbau-Richtung ist MONOTON: mehr Können zeigt NIE mehr Hilfe,
//      und keine Stufe zeigt eine Schicht, die eine frühere nicht hat.
//   4. Von unten ist die Rampe offen: wer wieder daneben liegt, bekommt die
//      Hilfe zurück (keine Einbahnstraße).
//   5. Die Spieler-Texte tragen echte Umlaute und die Messung wird immer
//      mitgenannt — geholfen wird begründet, nicht kommentarlos.
//
// Reine Werte — kein UI, kein Geraet, kein Random (SIM-01).

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/abschluss.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/hilfestufe.dart';
import 'package:gitquest/core/lernziele.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/vorhersage.dart';
import 'package:gitquest/core/wissenscheck.dart';

void main() {
  group('LRN-07 — Stufe aus dem Können', () {
    test('ohne Antworten bleibt die Hilfe ausführlich', () {
      const k = Koennen();
      expect(k.quote, 0,
          reason: '"nichts geantwortet" ist keine '
              'perfekte Leistung');
      expect(k.istAussagekraeftig, isFalse);
      expect(HilfeRegler.stufeFuer(k), Hilfestufe.ausfuehrlich);
      expect(HilfeRegler.umfangFuer(k).schichten, 3);
      expect(HilfeRegler.hinweisFuer(k), contains('Noch keine Antwort'));
    });

    test('unter der Mindestzahl bleibt die Hilfe ausführlich', () {
      // Zwei von zwei richtig ist eine blütenweisse Weste — aber noch kein
      // Beleg. Aus zwei Würfen leitet das Spiel kein Können ab.
      const k = Koennen(beantwortet: 2, richtig: 2);
      expect(k.istAussagekraeftig, isFalse);
      expect(HilfeRegler.stufeFuer(k), Hilfestufe.ausfuehrlich);
      expect(HilfeRegler.umfangFuer(k).schichten, 3);
    });

    test('sicheres Können schaltet die vorgeführte Hilfe ab', () {
      const k = Koennen(beantwortet: 3, richtig: 3);
      expect(k.quote, 1.0);
      expect(HilfeRegler.stufeFuer(k), Hilfestufe.aus);
      expect(HilfeRegler.umfangFuer(k).istLeer, isTrue);
      expect(HilfeRegler.hinweisFuer(k), contains('Die Hilfen sind aus.'));
    });

    test('solides Können macht die Hilfe knapp — der Beleg bleibt', () {
      const k = Koennen(beantwortet: 4, richtig: 2); // 50 %
      expect(HilfeRegler.stufeFuer(k), Hilfestufe.knapp);
      final u = HilfeRegler.umfangFuer(k);
      expect(u.beleg, isTrue,
          reason: 'Der Beleg ist die Sache selbst — er fällt zuletzt');
      expect(u.rahmung, isFalse);
      expect(u.tipps, isFalse);
    });

    test('wer daneben liegt, bekommt die Hilfe zurück', () {
      const k = Koennen(beantwortet: 4, richtig: 1); // 25 %
      expect(HilfeRegler.stufeFuer(k), Hilfestufe.ausfuehrlich);
      expect(HilfeRegler.umfangFuer(k).schichten, 3);
    });

    test('genau an den Schwellen entscheidet die benannte Konstante', () {
      expect(HilfeRegler.sichereQuote, 0.8);
      expect(HilfeRegler.solideQuote, 0.5);
      // 4 von 5 = 80 % — exakt auf der Schwelle, also "sicher".
      expect(HilfeRegler.stufeFuer(const Koennen(beantwortet: 5, richtig: 4)),
          Hilfestufe.aus);
      // 1 von 4 = 25 % — unter der solide-Schwelle.
      expect(HilfeRegler.stufeFuer(const Koennen(beantwortet: 4, richtig: 1)),
          Hilfestufe.ausfuehrlich);
    });
  });

  group('LRN-07 — die Rampe ist geordnet und monoton', () {
    test('mehr Treffer zeigen nie mehr Hilfe', () {
      for (var beantwortet = 0; beantwortet <= 12; beantwortet++) {
        var vorher = -1;
        var vorherSchichten = 99;
        for (var richtig = 0; richtig <= beantwortet; richtig++) {
          final k = Koennen(beantwortet: beantwortet, richtig: richtig);
          final index = HilfeRegler.stufeFuer(k).index;
          final schichten = HilfeRegler.umfangFuer(k).schichten;
          expect(index, greaterThanOrEqualTo(vorher),
              reason: 'bei $richtig/$beantwortet darf die Stufe nicht '
                  'zurückfallen');
          expect(schichten, lessThanOrEqualTo(vorherSchichten),
              reason: 'bei $richtig/$beantwortet darf die Hilfe nicht '
                  'wieder wachsen');
          vorher = index;
          vorherSchichten = schichten;
        }
      }
    });

    test('keine Stufe zeigt eine Schicht, die eine frühere nicht hat', () {
      const stufen = Hilfestufe.values;
      for (var i = 0; i < stufen.length; i++) {
        for (var j = 0; j < i; j++) {
          final frueh = stufen[j].umfang;
          final spaet = stufen[i].umfang;
          if (spaet.tipps) {
            expect(frueh.tipps, isTrue,
                reason: '${stufen[j].name} muss '
                    'Tipps zeigen, wenn ${stufen[i].name} sie zeigt');
          }
          if (spaet.rahmung) {
            expect(frueh.rahmung, isTrue);
          }
          if (spaet.beleg) {
            expect(frueh.beleg, isTrue);
          }
        }
      }
    });

    test('die Abbau-Reihenfolge ist Tipp -> Rahmung -> Beleg', () {
      // Ausführlich: alles. Knapp: nur der Beleg. Aus: nichts.
      expect(Hilfestufe.ausfuehrlich.umfang.tipps, isTrue);
      expect(Hilfestufe.knapp.umfang.tipps, isFalse);
      expect(Hilfestufe.knapp.umfang.beleg, isTrue);
      expect(Hilfestufe.aus.umfang.beleg, isFalse);
    });

    test('derselbe Stand ergibt dieselbe Stufe (SIM-01)', () {
      const k = Koennen(beantwortet: 7, richtig: 5);
      final a = HilfeRegler.stufeFuer(k);
      final b = HilfeRegler.stufeFuer(k);
      expect(a, b);
      expect(HilfeRegler.hinweisFuer(k), HilfeRegler.hinweisFuer(k));
    });

    test('kein Random, kein DateTime in der Spiellogik (SIM-01)', () {
      // Nur CODE-Muster pruefen, keine Kommentare: die Datei DARF erklaeren,
      // dass sie keinen Zufall benutzt.
      final quelle = File('lib/core/hilfestufe.dart').readAsStringSync();
      expect(quelle.contains('Random('), isFalse);
      expect(quelle.contains('math.Random'), isFalse);
      expect(quelle.contains('DateTime.now'), isFalse);
    });
  });

  group('LRN-07 — das Können kommt aus dem Spiel, nicht aus einer Meinung', () {
    test('aus der Vorhersage-Bilanz (LRN-03)', () {
      final bilanz = VorhersageBilanz();
      bilanz.verbuche(
        const Vorhersage(
          id: 'f1',
          frage: 'Wie hart?',
          optionen: ['Leicht', 'Schwer'],
          richtig: 0,
          aufloesung: 'Leicht.',
          beleg: 'Steht am Tag fest.',
        ),
        0,
      );
      bilanz.verbuche(
        const Vorhersage(
          id: 'f2',
          frage: 'Wie hart?',
          optionen: ['Leicht', 'Schwer'],
          richtig: 1,
          aufloesung: 'Schwer.',
          beleg: 'Steht am Tag fest.',
        ),
        0,
      );
      final k = Koennen.ausVorhersage(bilanz);
      expect(k.beantwortet, 2);
      expect(k.richtig, 1);
      expect(k.falsch, 1);
    });

    test('aus dem Wissenscheck (LRN-05)', () {
      final check = WissenscheckKatalog.aus(
        umsatz: 2500,
        aufwand: 2200,
        ergebnis: 300,
        firmenwert: 800,
        geplanteTage: 90,
        tatsaechlicheTage: 104,
        huerden: 3,
        verloreneTage: 6,
        eigenkapital: 4000,
        schulden: 1500,
        rueckstellungen: 500,
        kasse: 4500,
      );
      final ergebnis = WissenscheckErgebnis();
      // Alles richtig beantworten — die richtige Antwort steht in der Frage.
      for (final f in check) {
        ergebnis.beantworte(f, f.richtig);
      }
      final k = Koennen.ausWissenscheck(ergebnis);
      expect(k.beantwortet, check.length);
      expect(k.richtig, check.length);
      expect(HilfeRegler.stufeFuer(k), Hilfestufe.aus);
    });

    test('aus beiden Quellen: addiert, nicht gemittelt', () {
      final vorhersage = VorhersageBilanz();
      vorhersage.verbuche(
        const Vorhersage(
          id: 'v1',
          frage: 'Reicht es?',
          optionen: ['Ja', 'Nein'],
          richtig: 0,
          aufloesung: 'Ja.',
          beleg: 'Rechnung.',
        ),
        0,
      );
      final check = WissenscheckErgebnis();
      check.beantworte(
        const WissensFrage(
          id: 'w1',
          lernziel: 'LZ-14',
          kennzahl: Kennzahl.ergebnis,
          leitfrage: 'Was ist das Ergebnis?',
          frage: 'Wie hoch ist das Ergebnis?',
          optionen: ['300', '800'],
          richtig: 0,
          aufloesung: '300 EUR.',
          beleg: 'Ergebnis = Erträge − Aufwendungen.',
        ),
        0,
      );
      final k = Koennen.ausQuellen(
        vorhersage: vorhersage,
        wissenscheck: check,
      );
      expect(k.beantwortet, 2, reason: '1 Vorhersage + 1 Check-Frage');
      expect(k.richtig, 2);
    });

    test('plus() zählt beide Quellen zusammen', () {
      const a = Koennen(beantwortet: 3, richtig: 2);
      const b = Koennen(beantwortet: 5, richtig: 3);
      final summe = a.plus(b);
      expect(summe.beantwortet, 8);
      expect(summe.richtig, 5);
      expect(summe.falsch, 3);
    });
  });

  group('LRN-07 — Spieler-Texte', () {
    test('die Stufennamen tragen echte Umlaute', () {
      final namen = [for (final s in Hilfestufe.values) s.name];
      expect(namen, contains('Ausführlich'));
      expect(
          namen.any(
              (n) => n.contains('ae') || n.contains('oe') || n.contains('ue')),
          isFalse,
          reason: 'Ersatzschreibungen statt echter Umlaute');
    });

    test('der Hinweis nennt immer die Messung', () {
      for (var richtig = 0; richtig <= 4; richtig++) {
        for (var beantwortet = richtig; beantwortet <= 6; beantwortet++) {
          if (beantwortet == 0) continue;
          final text = HilfeRegler.hinweisFuer(
            Koennen(beantwortet: beantwortet, richtig: richtig),
          );
          expect(text, contains('$richtig von $beantwortet'),
              reason: 'die Hilfe verschwindet nicht kommentarlos');
          expect(
              text.contains('ae') || text.contains('oe') || text.contains('ue'),
              isFalse,
              reason: 'Ersatzschreibungen im Anzeigetext: $text');
        }
      }
    });
  });

  group('LRN-07 — der Abschluss-Report reicht die Stufe durch', () {
    // Ein kleiner, aber echter Spielverlauf (wie in den LRN-05/06-Tests).
    Firma firmaMitBuchungen() {
      final eng = EconomyEngine(const Balancing(), 10000, 90);
      eng.buche(1, 'Merge: Auth-Flow', 'size 3 * basis', 2500, LedgerArt.merge);
      eng.buche(2, 'Fixkosten Tag 2', '220 EUR/Tag', -220, LedgerArt.fixkosten);
      eng.buche(3, 'Huerde: CI rot', 'verlorene Arbeitstage', -1800,
          LedgerArt.huerde);
      return Firma(
        'Testfirma',
        eng,
        projektart: Projektart.software,
        startKapital: 10000,
      );
    }

    test('ohne Antworten bleibt der Report bei ausführlicher Hilfe', () {
      final report = AbschlussReport.aus(firmaMitBuchungen());
      expect(report.hilfestufe(), Hilfestufe.ausfuehrlich);
      expect(report.hilfeHinweis(), contains('Noch keine Antwort'));
    });

    test('ein bestandener Wissenscheck schaltet die Hilfe ab', () {
      final report = AbschlussReport.aus(firmaMitBuchungen());
      final ergebnis = WissenscheckErgebnis();
      for (final f in report.wissenscheck) {
        ergebnis.beantworte(f, f.richtig);
      }
      expect(report.hilfestufe(wissenscheckErgebnis: ergebnis), Hilfestufe.aus);
      expect(report.hilfeHinweis(wissenscheckErgebnis: ergebnis),
          contains('Die Hilfen sind aus'));
    });

    test('Vorhersagen und Wissenscheck zählen zusammen', () {
      final report = AbschlussReport.aus(firmaMitBuchungen());
      final vorhersage = VorhersageBilanz();
      // Zwei richtige, eine falsche Vorhersage — 2 von 3 = 67 %, also knapp.
      for (final (i, richtig) in [true, true, false].indexed) {
        vorhersage.verbuche(
          Vorhersage(
            id: 'v$i',
            frage: 'Wie hart?',
            optionen: const ['Leicht', 'Schwer'],
            richtig: 0,
            aufloesung: 'Leicht.',
            beleg: 'Steht am Tag fest.',
          ),
          richtig ? 0 : 1,
        );
      }
      expect(report.hilfestufe(vorhersage: vorhersage), Hilfestufe.knapp);
    });
  });
}
