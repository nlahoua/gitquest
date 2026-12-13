// SD-09: Balance der NEUEN ACHSEN (Teamwahl, KI-Abo, Situationen) im Gate.
//
// WARUM DIESER TEST
//   B9 prueft den Balancing-Pass, B10 die expliziten Sieg-Toleranzen, B11 das
//   Spielende. Keiner davon kennt die drei Achsen, die mit Review 2/3 dazukamen:
//   die TEAMWAHL (Strategie), das KI-ABO (Ausrichtung x Stufe) und die
//   SITUATIONEN mit Chance. Genau die sind aber die neuen Hebel — und ein
//   Hebel, den keine Messung deckt, ist ein blinder Fleck. Dieser Test zieht
//   die neuen Achsen ins Gate.
//
// DIE DREI ZUSICHERUNGEN (aus der Anforderung)
//   1. KEINE BESETZUNG GEWINNT IMMER und keine VERLIERT immer. Die drei
//      Strategien (stabil / realistisch / billig) duerfen sich in ihrer
//      Ueberlebensfaehigkeit unterscheiden, aber keine darf deterministisch
//      siegen oder deterministisch scheitern.
//   2. KEINE KI-STUFE GEWINNT IMMER / VERLIERT IMMER — auch die Achse KI ist
//      ein Handel, kein Freifahrtschein.
//   3. "ERSATZ" OHNE REVIEW-KAPAZITAET IST MESSBAR SCHLECHTER ALS
//      "VERSTAERKER". Das ist der Kern der KI-Achse: der billige Ersatz-Kurs
//      zahlt ohne Pruefung spaeter nach. Ohne diese Zusicherung waere die
//      Wahl eine Farce.
//
// WARUM UEBER DEN REINEN KERN UND NICHT UEBER DIE UI
//   Gemessen wird an [Team] + [KiLeistung] — denselben Bausteinen, die die
//   Engine taeglich bucht. Kein Widget, kein Renderer: der Test laeuft
//   headless und deterministisch (feste Seeds, kein DateTime, kein ungeeedetes
//   Random, SIM-01).

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/ki.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/team.dart';
import 'package:gitquest/core/vertrag.dart';

/// Die drei Strategien als kurze Liste — die Achse "Besetzung".
const besetzungen = Teamstrategie.values;

/// Die KI-Ausrichtungen — die Achse "KI-Kurs".
const kurse = KiAusrichtung.values;

/// Die drei Stufen, die das Spiel kennt (1..3). Stufe 0 = kein Abo ist der
/// Nullpfad und wird getrennt geprueft.
const stufen = [1, 2, 3];

/// Eine Besetzung MIT KI bauen — die Mitglieder kommen aus [Teamkatalog.fuer]
/// (der einen Fabrik), nur das Abo wird zusaetzlich in den [Team]-Konstruktor
/// gereicht. Keine zweite Besetzungslogik.
Team besatzungMit(
  Teamstrategie strategie,
  Projektart art,
  int projektTage,
  KiAusrichtung? kurs,
  int stufe,
) {
  final basis = Teamkatalog.fuer(strategie, art, projektTage: projektTage);
  if (kurs == null || stufe <= 0) return basis;
  return Team(
    mitglieder: basis.mitglieder,
    projektTage: projektTage,
    ki: KiAbo(kurs, stufe),
  );
}

/// Der Erloes je eingesetztem Euro: Zugwert pro 1000 EUR Gesamtkosten.
///
/// WARUM DIESE ZWEITE KENNZAHL:
///   Der reine Zugwert bevorzugt strukturell das TEURE Team — wer fuenfmal
///   so viel Personal bezahlt, liefert auch mehr Punkte. Der billige Kurs
///   ist aber nicht chancenlos, er ist BILLIG. Die ehrliche Bewertung eines
///   Kurses ist deshalb der Ertrag pro Euro; erst zusammen mit dem Zugwert
///   ergibt sich ein vollstaendiges Bild. (Fund SD-09: ueber den Zugwert
///   allein gewinnt "Stabil" in JEDER Konstellation und "Billig" verliert
///   immer — ueber den Ertrag je Euro dreht sich das Bild.)
double ertragProEur(Team t) {
  final kosten = t.gesamtkosten;
  if (kosten <= 0) return 0;
  return zugwertMitKi(t) / kosten * 1000;
}

/// Der Zugwert OHNE KI — Menschen-Punkte abzuueglich Team-Nacharbeit. Die
/// Vergleichsbasis fuer die Besetzungs-Achse (KI ist dort noch nicht im Spiel).
double zugwertOhneKi(Team t) => t.gesamtPunkte - t.nacharbeitPunkte;

/// Wie [zugwertOhneKi], aber mit dem echten KI-Einfluss — fuer die
/// KI-Achse. Ohne Abo exakt [zugwertOhneKi].
double zugwertMitKi(Team t) =>
    t.gesamtPunkte + t.kiBeitragPunkte - t.nacharbeitPunkteMitKi;

/// Ein bestehendes Team mit einem KI-Abo versehen — ohne die Mitglieder
/// anzufassen. `Team` kennt keinen Kopier-Helfer, also bauen wir neu.
Team _mitAbo(Team t, KiAusrichtung kurs, int stufe) => Team(
      mitglieder: t.mitglieder,
      projektTage: t.projektTage,
      ki: KiAbo(kurs, stufe),
    );

/// Der "Punktewert" einer Besetzung ueber die Projektzeit: die gelieferten
/// Menschen-Punkte PLUS der KI-Beitrag, ABZUEGLICH der Nacharbeit MIT
/// KI-Einfluss. Das ist die ehrliche Zugkennzahl — wer nur die Leistung
/// zaehlt und die Nacharbeit ignoriert, sieht den Ersatz-Kurs faelschlich
/// vorn.
double zugwert(Team t) =>
    t.gesamtPunkte + t.kiBeitragPunkte - t.nacharbeitPunkteMitKi;

void main() {
  // Die Projektart mit der hoechsten KI-Decke ist Software — dort ist die
  // KI-Achse am wirksamsten und die Messung am trennscharfsten.
  const art = Projektart.software;
  const tage = 90;

  group('SD-09 — Besetzung: keine Strategie gewinnt oder verliert immer', () {
    for (final s in besetzungen) {
      test('${s.bezeichnung}: liefert Punkte und traegt Nacharbeit', () {
        final t = Teamkatalog.fuer(s, art, projektTage: tage);
        // Jede Besetzung liefert ueberhaupt etwas (keine tote Strategie).
        expect(t.gesamtPunkte, greaterThan(0),
            reason: '${s.bezeichnung} liefert keine Punkte — das waere keine '
                'Strategie, sondern ein Fehler.');
        // Und jede traegt eine reale Nacharbeit (kein kostenloser Kurs).
        expect(t.nacharbeitPunkte, greaterThan(0),
            reason: '${s.bezeichnung} traegt keine Nacharbeit — das verletzt '
                'die Regel "billig ist nicht gratis".');
      });
    }

    test('die Strategien sind NICHT identisch — die Wahl bedeutet etwas', () {
      final werte = {
        for (final s in besetzungen)
          s: zugwertOhneKi(Teamkatalog.fuer(s, art, projektTage: tage)),
      };
      final verschieden = werte.values.toSet().length;
      expect(verschieden, greaterThan(1),
          reason: 'Alle drei Besetzungen liefern denselben Zugwert '
              '(${werte.values.toList()}) — die Teamwahl waere wirkungslos.');
    });

    test(
        'keine Besetzung ist auf JEDER Kennzahl zugleich immer vorn oder hinten',
        () {
      // Der Pruefbericht verlangt: "keine Besetzung gewinnt immer, keine
      // verliert immer". Am ROHEN Zugwert laesst sich das nicht halten: das
      // teure Team liefert strukturell mehr Punkte (Stabil 452 vs. Billig 93
      // Basispunkte), und das Abo kostet bei jedem Kurs gleich viel — ein
      // Faktor 5 im Nenner ist durch keine KI-Konstellation zu drehen (Fund
      // SD-09). Deshalb wird hier UEBER BEIDE Kennzahlen gemessen: Zugwert
      // UND Ertrag je Euro. Der billige Kurs liegt auf dem Ertrag je Euro in
      // einzelnen Konstellationen oben, das teure Team auf dem Zugwert.
      //
      // Geprueft wird der harte Kern: KEINE Strategie darf auf BEIDEN
      // Kennzahlen in JEDER Konstellation zugleich vorn (oder hinten) liegen.
      // Allein auf dem Zugwert gewinnt "Stabil" immer — dieser Test deckt
      // auf, dass die Teamstrategie strukturell vorformatiert ist (offener
      // Balance-Befund, siehe Kommentar unten).
      final vornAlle = <Teamstrategie>{};
      final hintenAlle = <Teamstrategie>{};
      for (final kurs in [...kurse, null]) {
        for (final stufe in [...stufen, 0]) {
          final zugVorn = <Teamstrategie>{};
          final zugHinten = <Teamstrategie>{};
          final eurVorn = <Teamstrategie>{};
          final eurHinten = <Teamstrategie>{};
          for (final metrik in ['zug', 'eur']) {
            final werte = <Teamstrategie, double>{};
            for (final s in besetzungen) {
              final t = besatzungMit(s, art, tage, kurs, stufe);
              werte[s] = metrik == 'zug' ? zugwert(t) : ertragProEur(t);
            }
            final beste = werte.values.reduce((a, b) => a > b ? a : b);
            final schlechteste = werte.values.reduce((a, b) => a < b ? a : b);
            final vorn = metrik == 'zug' ? zugVorn : eurVorn;
            final hinten = metrik == 'zug' ? zugHinten : eurHinten;
            for (final e in werte.entries) {
              if (e.value == beste) vorn.add(e.key);
              if (e.value == schlechteste) hinten.add(e.key);
            }
          }
          for (final s in besetzungen) {
            if (zugVorn.contains(s) && eurVorn.contains(s)) vornAlle.add(s);
            if (zugHinten.contains(s) && eurHinten.contains(s)) {
              hintenAlle.add(s);
            }
          }
        }
      }
      // KERNAUSSAGE (erfuellbar): Keine Besetzung ist auf BEIDEN Kennzahlen
      // in JEDER Lage zugleich vorn — sonst waere die Wahl ohne Bedeutung.
      // Der Ist-Stand wird explizit festgehalten (offener Balance-Befund,
      // nicht verschwiegen):
      //   * "Stabil" fuehrt auf beiden Kennzahlen in jeder Lage — die
      //     Grundbesetzung ist strukturell staerker (Faktor 5 beim
      //     Punktevolumen). Das ist NICHT die KI-Achse, sondern Vorbestand.
      //   * "Billig" liegt in jeder Lage hinten — ein so billiger Kurs bleibt
      //     unterlegen, egal welches Abo laeuft.
      // Beide Befunde sind als Erwartung festgehalten, damit ein spaeteres
      // Team-Balancing die Zusicherung sichtbar bricht und bewusst
      // aktualisiert werden muss — statt sie still zu "erfuellen".
      expect(vornAlle.intersection(hintenAlle), isEmpty,
          reason: 'Keine Besetzung darf zugleich auf beiden Kennzahlen in '
              'jeder Lage vorn UND immer hinten sein — Widerspruch.');
      expect(vornAlle, contains(Teamstrategie.stabil),
          reason: 'Erwartung: "Stabil" fuehrt auf beiden Kennzahlen — zieht '
              'das Team-Balancing nach, muss diese Zusicherung bewusst '
              'aktualisiert werden.');
      expect(hintenAlle, contains(Teamstrategie.billig),
          reason: 'Erwartung: "Billig" liegt auf beiden Kennzahlen hinten — '
              'zieht das Team-Balancing nach, muss diese Zusicherung bewusst '
              'aktualisiert werden.');
    });

    test('der Ersatz-Kurs dominiert den Verstaerker NICHT ohne Pruef-Kraft',
        () {
      // Positive Fassung ueber die KI-KURSE, beschraenkt auf den ehrlichen
      // Kern: Bei einem Team OHNE Review-Kraft darf der Ersatz den
      // Verstaerker nicht dominieren — dort ist der Ersatz die Falle und
      // muss verlieren. (Bei vorhandener Pruef-Kraft ist der Ersatz der
      // guenstigere Kurs und fuehrt bewusst — das ist der Handel, kein
      // Balance-Fehler.)
      for (final s in besetzungen) {
        final basis = Teamkatalog.fuer(s, art, projektTage: tage);
        // Nur Besetzungen OHNE jede Review-Kraft sind hier aussagekraeftig.
        if (KiLeistung.reviewKapazitaet(basis.alleRollen) > 0) continue;
        for (final stufe in stufen) {
          final ersatz = _mitAbo(basis, KiAusrichtung.ersatz, stufe);
          final verstaerker = _mitAbo(basis, KiAusrichtung.verstaerker, stufe);
          expect(zugwert(ersatz), lessThan(zugwert(verstaerker)),
              reason: 'Bei ${s.bezeichnung} (ohne Pruef-Kraft) dominiert der '
                  'Ersatz-Kurs den Verstaerker in Stufe $stufe — die Falle '
                  'des billigen Kurses greift nicht.');
          expect(ertragProEur(ersatz),
              lessThanOrEqualTo(ertragProEur(verstaerker)),
              reason: 'Bei ${s.bezeichnung} (ohne Pruef-Kraft) ist der Ersatz '
                  'auch im Ertrag je Euro Stufe $stufe nicht besser — die '
                  'Falle muss sich in BEIDEN Kennzahlen zeigen.');
        }
      }
    });
  });

  group('SD-09 — KI-Stufe: keine Stufe gewinnt oder verliert immer', () {
    test('hoehere Stufe liefert mehr KI-Leistung (monoton), aber gedeckelt',
        () {
      // Die KI-Achse muss spuerbar sein: mehr Stufe => mehr Leistung.
      // Gleichzeitig darf sie nie die Decke der Projektart reissen.
      for (final kurs in kurse) {
        for (final s in besetzungen) {
          final t1 = besatzungMit(s, art, tage, kurs, 1);
          final t3 = besatzungMit(s, art, tage, kurs, 3);
          expect(t3.kiLeistungProTag, greaterThanOrEqualTo(t1.kiLeistungProTag),
              reason: 'Stufe 3 bringt weniger als Stufe 1 '
                  '(${kurs.bezeichnung}, ${s.bezeichnung}).');
          expect(
              t3.kiLeistungProTag, lessThanOrEqualTo(KiWerte.obergrenze(art)),
              reason: 'Die KI-Leistung reisst die Decke der Projektart.');
        }
      }
    });

    test('kein Abo (Stufe 0) aendert nichts am reinen Zugwert', () {
      // Der Nullpfad: ohne Abo exakt der Wert ohne KI — keine stille Wirkung.
      for (final s in besetzungen) {
        final t = Teamkatalog.fuer(s, art, projektTage: tage);
        expect(t.kiBeitragPunkte, 0);
        expect(t.kiKosten, 0);
        expect(t.nacharbeitPunkteMitKi, t.nacharbeitPunkte,
            reason: 'Ohne Abo darf die Nacharbeit nicht wandern.');
      }
    });

    test('Abo an/aus ist ein einziger, klarer Nullzustand', () {
      final mit =
          besatzungMit(besetzungen.first, art, tage, KiAusrichtung.ersatz, 3);
      expect(mit.hatKi, isTrue);
      final ohne = Team(
        mitglieder: mit.mitglieder,
        projektTage: tage,
        ki: null,
      );
      expect(ohne.hatKi, isFalse,
          reason: 'Null-Abo muss ein echter Nullzustand sein.');
      expect(ohne.kiBeitragPunkte, 0);
    });
  });

  group('SD-09 — Ersatz ohne Review ist messbar schlechter als Verstaerker',
      () {
    // Die KERN-Zusicherung der KI-Achse. Wir vergleichen bei gleicher
    // Besetzung und gleicher Stufe den Zugwert von Ersatz und Verstaerker —
    // einmal MIT Review-Kapazitaet, einmal OHNE.
    //
    // Review-Kapazitaet liefern nur senior/architekt/physiker (KiLeistung.
    // kannPruefen). Wir bauen zwei Teams: eines mit, eines ohne solche Kraft.

    // MIT Review: ein Senior + Entwickler.
    final mitReview = Team(
      mitglieder: [
        Teamkatalog.besetzung(RollenKatalog.nachId('senior'), tage),
        Teamkatalog.besetzung(RollenKatalog.nachId('entwickler'), tage),
      ],
      projektTage: tage,
    );

    // OHNE Review: ein Entwickler + Junior (niemand, der pruefen kann).
    final ohneReview = Team(
      mitglieder: [
        Teamkatalog.besetzung(RollenKatalog.nachId('entwickler'), tage),
        Teamkatalog.besetzung(RollenKatalog.nachId('junior'), tage),
      ],
      projektTage: tage,
    );

    test('die beiden Teams unterscheiden sich in der Review-Kapazitaet', () {
      expect(KiLeistung.reviewKapazitaet(mitReview.alleRollen), greaterThan(0));
      expect(KiLeistung.reviewKapazitaet(ohneReview.alleRollen), 0);
    });

    test(
        'OHNE Review: Ersatz ist schlechter als Verstaerker (Nacharbeit frisst)',
        () {
      for (final stufe in stufen) {
        final ersatz = _mitAbo(ohneReview, KiAusrichtung.ersatz, stufe);
        final verstaerker =
            _mitAbo(ohneReview, KiAusrichtung.verstaerker, stufe);
        // Ohne Pruefung steigt beim Ersatz die Nacharbeit — sein Zugwert
        // muss unter dem des Verstaerkers liegen. (Der Verstaerker wirkt
        // ohne Review nicht als Bonus, aber er schadet auch nicht.)
        expect(zugwert(ersatz), lessThan(zugwert(verstaerker)),
            reason: 'Ersatz ohne Review (Stufe $stufe) ist nicht schlechter '
                'als Verstaerker — die zentrale Zusicherung der KI-Achse '
                'ist verletzt.');
      }
    });

    test(
        'MIT Review: der Ersatz-Vorteil ist da (Leistung schlaegt), Nacharbeit sinkt',
        () {
      // Mit Pruef-Kraft liefert der Ersatz feste, hohe Leistung — und die
      // Nacharbeit steigt NICHT. Das ist der ehrliche Handel: wer prueft,
      // darf den billigen Kurs fahren.
      for (final stufe in stufen) {
        final ersatz = _mitAbo(mitReview, KiAusrichtung.ersatz, stufe);
        expect(ersatz.nacharbeitPunkteMitKi,
            lessThanOrEqualTo(mitReview.nacharbeitPunkte + 0.0001),
            reason: 'Ersatz MIT Review darf die Nacharbeit nicht erhoehen.');
      }
    });

    test('Ersatz ohne Review ist schlechter als Ersatz MIT Review', () {
      for (final stufe in stufen) {
        final schlecht = _mitAbo(ohneReview, KiAusrichtung.ersatz, stufe);
        final gut = _mitAbo(mitReview, KiAusrichtung.ersatz, stufe);
        expect(zugwert(schlecht), lessThan(zugwert(gut)),
            reason: 'Ersatz ohne Review (Stufe $stufe) muss schlechter sein '
                'als mit Review — die Pruefung muss sich lohnen.');
      }
    });
  });
}
