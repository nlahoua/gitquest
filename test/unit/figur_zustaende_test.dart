// Tests fuer die ACHT Figuren-Zustaende der ISO-Buehne (AAA-SZN-02, Welle 12).
//
// WARUM ES DIESE DATEI GIBT
//   Welle 11 zeigte drei Figuren-Zustaende (anwesend/belastet/abwesend).
//   AAA-SZN-02 verlangt ACHT — und zwar aus ECHTEN Spieldaten, nicht
//   erfunden. Diese Tests sind der Beleg dafuer, dass jeder der acht
//   Zustaende aus einem definierten Spielwert FOLGT und nicht geraten ist:
//   fuer jeden Zustand gibt es einen Fall, der aus klaren [BueroSzene]-
//   Werten genau diesen Zustand erzeugt.
//
//   Die Zuordnung Index -> Zustand liegt auf dem Wert
//   [BueroSzeneIsoDaten.zustandFuer] — darum kann sie hier OHNE Canvas
//   geprueft werden. Der Maler ruft dieselbe Funktion auf; zwei Kopien
//   derselben Regel waeren eine zweite Wahrheit.
//
//   Zusaetzlich: Determinismus (gleiche Eingabe -> gleiche Zustaende) —
//   die Streuung kommt aus dem Index, nicht aus Zufall (SIM-01).
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/render/buero_szene.dart';
import 'package:gitquest/render/buero_szene_iso.dart';

/// Sammelt die Zustaende aller Figuren einer Szene in Reihenfolge.
List<FigurZustand> _zustaende(BueroSzene szene) {
  final iso = BueroSzeneIsoDaten.aus(szene);
  return [for (var i = 0; i < iso.figuren; i++) iso.zustandFuer(i)];
}

/// Wie oft ein Zustand in der Szene vorkommt.
int _anzahl(BueroSzene szene, FigurZustand z) =>
    _zustaende(szene).where((e) => e == z).length;

void main() {
  group('AAA-SZN-02 — die acht Figuren-Zustaende (Welle 12)', () {
    // ---- 1. ANWESEND -----------------------------------------------------
    test('1 anwesend: ruhige Firma, keine Sonderlage -> alle stehen aufrecht',
        () {
      const szene = BueroSzene(
        teamgroesse: 4,
        stimmung: 100,
        kapitalStufe: 0,
        verzugTage: 0,
        blockierteTage: 0,
      );
      expect(_anzahl(szene, FigurZustand.anwesend), 4,
          reason: 'Ohne Druck, Verzug oder Sonderlage arbeitet das Team');
      expect(_anzahl(szene, FigurZustand.belastet), 0);
      expect(_anzahl(szene, FigurZustand.abwesend), 0);
    });

    // ---- 2. BELASTET -----------------------------------------------------
    test('2 belastet: Stimmung unter der Wohlfuehl-Schwelle -> gekruemmt', () {
      const szene = BueroSzene(
        teamgroesse: 8,
        stimmung: 20, // klar unter Druck
        kapitalStufe: 0,
        verzugTage: 0,
        blockierteTage: 0,
      );
      expect(_anzahl(szene, FigurZustand.belastet), greaterThan(0),
          reason: 'Schlechte Stimmung MUSS Belastung erzeugen');
      // Der Rest bleibt anwesend — belastet ist kein Totalzustand.
      expect(_anzahl(szene, FigurZustand.anwesend), greaterThan(0));
    });

    // ---- 3. ABWESEND -----------------------------------------------------
    test('3 abwesend: blockierte/Verzugs-Tage treiben Leute aus dem Buero', () {
      const ohne = BueroSzene(teamgroesse: 9, stimmung: 90);
      const mit = BueroSzene(
        teamgroesse: 9,
        stimmung: 90,
        blockierteTage: 3,
        verzugTage: 6,
      );
      expect(_anzahl(ohne, FigurZustand.abwesend), 0);
      expect(_anzahl(mit, FigurZustand.abwesend), greaterThan(0),
          reason: 'Blockierte/Verzugs-Tage muessen Abwesenheit erzeugen');
    });

    // ---- 4. ERSCHOEPFT ---------------------------------------------------
    test('4 erschoepft: mehrere harte Tage -> jemand bricht weg', () {
      const wenige = BueroSzene(teamgroesse: 9, stimmung: 90, harteTage: 3);
      const viele = BueroSzene(teamgroesse: 9, stimmung: 90, harteTage: 8);
      expect(_anzahl(wenige, FigurZustand.erschoepft), 0,
          reason: 'Unter der Schwelle (4 harte Tage) bricht niemand weg');
      expect(_anzahl(viele, FigurZustand.erschoepft), greaterThan(0),
          reason: 'Ab 4 harten Tagen MUSS Erschoepfung entstehen');
    });

    // ---- 5. IM GESPRAECH -------------------------------------------------
    test('5 im Gespraech: eine grosse Zeremonie -> ein Paar steht zugewandt',
        () {
      const ohne = BueroSzene(teamgroesse: 8, stimmung: 90);
      const mit = BueroSzene(teamgroesse: 8, stimmung: 90, gespraechsPaare: 1);
      expect(_anzahl(ohne, FigurZustand.imGespraech), 0);
      expect(_anzahl(mit, FigurZustand.imGespraech), 2,
          reason: 'Ein Gespraechs-PAAR = ZWEI zugewandte Figuren');
    });

    // ---- 6. FEIERND ------------------------------------------------------
    test('6 feiernd: Erfolgsmoment -> ein Teil des Teams feiert', () {
      const ohne = BueroSzene(teamgroesse: 6, stimmung: 90, feiernd: false);
      const mit = BueroSzene(teamgroesse: 6, stimmung: 90, feiernd: true);
      expect(_anzahl(ohne, FigurZustand.feiernd), 0);
      expect(_anzahl(mit, FigurZustand.feiernd), greaterThan(0),
          reason: 'Im Erfolgsmoment MUSS gefeiert werden');
      // Der Jubel ist bewusst gedeckelt: mindestens EINE Figur bleibt am
      // Platz (sonst waere [anwesend] unerreichbar). Deshalb nie ALLE.
      expect(_anzahl(mit, FigurZustand.feiernd),
          lessThan(BueroSzeneIsoDaten.aus(mit).figuren),
          reason: 'Es darf nicht das GANZE Team feiern — einer arbeitet');
    });

    // ---- 7. NEU ----------------------------------------------------------
    test('7 neu: frisch Eingearbeitete stehen unsicher im Team', () {
      const ohne = BueroSzene(teamgroesse: 8, stimmung: 90, neueFiguren: 0);
      const mit = BueroSzene(teamgroesse: 8, stimmung: 90, neueFiguren: 2);
      expect(_anzahl(ohne, FigurZustand.neu), 0);
      expect(_anzahl(mit, FigurZustand.neu), 2,
          reason: 'Team.inEinarbeitungAm(2) -> zwei neue Figuren');
    });

    // ---- 8. GEHEND -------------------------------------------------------
    test('8 gehend: Krise mit Abwanderung -> jemand verlaesst das Team', () {
      const ohne =
          BueroSzene(teamgroesse: 9, stimmung: 90, scheidendeFiguren: 0);
      const mit =
          BueroSzene(teamgroesse: 9, stimmung: 90, scheidendeFiguren: 2);
      expect(_anzahl(ohne, FigurZustand.gehend), 0);
      expect(_anzahl(mit, FigurZustand.gehend), 2,
          reason: 'Krise + Abwanderung -> zwei Abgaenge sichtbar');
    });

    // ---- Querschnitt: jeder Zustand ist EINZELN erreichbar --------------
    test('jeder der acht Zustaende ist aus echten Daten erreichbar', () {
      // WARUM NICHT EINE SZENE MIT ALLEN ACHT: Die Zustaende sind bewusst
      // priorisiert — liegt eine hohe Datenlage vor (Krise/Abwanderung),
      // verdraengt sie die niedrigeren. Eine Szene, die acht Extreme
      // gleichzeitig traegt, kann es daher nicht geben; das ist die
      // Konsequenz der Prioritaet, kein Fehler. Geprueft wird deshalb, was
      // wirklich gilt: JEDER Zustand ist aus EINER passenden echten Datenlage
      // erreichbar (die Einzel-Faelle oben belegen das bereits; dieser Test
      // fasst sie als Matrix zusammen).
      const faelle = <FigurZustand, BueroSzene>{
        FigurZustand.anwesend: BueroSzene(teamgroesse: 4, stimmung: 100),
        FigurZustand.belastet: BueroSzene(teamgroesse: 8, stimmung: 20),
        FigurZustand.abwesend:
            BueroSzene(teamgroesse: 9, stimmung: 90, blockierteTage: 3),
        FigurZustand.erschoepft:
            BueroSzene(teamgroesse: 9, stimmung: 90, harteTage: 8),
        FigurZustand.imGespraech:
            BueroSzene(teamgroesse: 8, stimmung: 90, gespraechsPaare: 1),
        FigurZustand.feiernd:
            BueroSzene(teamgroesse: 8, stimmung: 90, feiernd: true),
        FigurZustand.neu:
            BueroSzene(teamgroesse: 8, stimmung: 90, neueFiguren: 1),
        FigurZustand.gehend:
            BueroSzene(teamgroesse: 9, stimmung: 90, scheidendeFiguren: 1),
      };
      for (final eintrag in faelle.entries) {
        expect(_zustaende(eintrag.value), contains(eintrag.key),
            reason: 'Zustand ${eintrag.key} muss aus seiner Datenlage folgen');
      }
      // Und die Matrix deckt wirklich ALLE acht ab (keine vergessen).
      expect(faelle.keys.toSet(), FigurZustand.values.toSet());
    });

    // ---- Determinismus (SIM-01) -----------------------------------------
    test('Determinismus: gleiche Szene -> gleiche Zustaende (kein Zufall)', () {
      const szene = BueroSzene(
        teamgroesse: 12,
        stimmung: 35,
        blockierteTage: 2,
        harteTage: 5,
        gespraechsPaare: 1,
        neueFiguren: 1,
      );
      final a = _zustaende(szene);
      final b = _zustaende(szene);
      expect(a, equals(b),
          reason: 'Zweimal dieselbe Eingabe muss dieselbe Reihe ergeben');
      // Und die Zaehler selbst sind stabil.
      final ia = BueroSzeneIsoDaten.aus(szene);
      final ib = BueroSzeneIsoDaten.aus(szene);
      expect(ia.belasteteFiguren, ib.belasteteFiguren);
      expect(ia.abwesendeFiguren, ib.abwesendeFiguren);
      expect(ia.erschoepfteFiguren, ib.erschoepfteFiguren);
    });

    // ---- Invariante: Summe = Belegschaft ---------------------------------
    test('Invariante: jede Figur hat genau EINEN Zustand', () {
      const szene = BueroSzene(
        teamgroesse: 12,
        stimmung: 30,
        blockierteTage: 2,
        verzugTage: 4,
        harteTage: 6,
        gespraechsPaare: 1,
        neueFiguren: 2,
        scheidendeFiguren: 2,
        feiernd: true,
      );
      final liste = _zustaende(szene);
      final iso = BueroSzeneIsoDaten.aus(szene);
      expect(liste.length, iso.figuren,
          reason: 'Es gibt genau so viele Zustaende wie Figuren');
      // Kein Zustand darf negativ sein, und die benannten Bloecke duerfen die
      // Belegschaft nicht uebersteigen.
      final summe = iso.scheidendeFiguren +
          iso.abwesendeFiguren +
          iso.erschoepfteFiguren +
          iso.gespraechsPaare * 2 +
          iso.neueFiguren +
          iso.belasteteFiguren;
      expect(summe, lessThanOrEqualTo(iso.figuren),
          reason: 'Die Zaehler duerfen sich nicht ueberlappen');
    });
  });
}
