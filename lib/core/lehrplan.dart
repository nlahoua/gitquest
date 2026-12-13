// MEC-04 (Review 5) — Die Kampagne als LEHRPLAN.
//
// WARUM DIESE DATEI:
//   [kampagne.dart] macht aus den Szenarien einen WEG: Sterne schalten die
//   naechste Stufe frei. [lernziele.dart] sagt, WAS das Spiel lehren will,
//   und haengt jedes Ziel an eine echte Mechanik. Was fehlte, war die
//   Verbindung zwischen beidem: WARUM steht „Wachstum" hinter „Erstes
//   Produkt" und nicht umgekehrt? Welche Lektion kommt als naechste?
//
//   Diese Datei macht den Weg zum LEHRPLAN: jede Station traegt die
//   Lernziele, die sie ueber ihre EIGENEN Mechaniken erfahrbar macht — die
//   Ziele werden aus `LernzielKatalog` abgeleitet, nicht dazuerfunden. Der
//   Weg ist erst vollstaendig, wenn die Stationen ZUSAMMEN alle Lernziele
//   abdecken; die Stufe (1..n) ist die didaktische Reihenfolge.
//
//   Kein zweites Modell: die Stationen sind DIESELBEN [Szenario]-Objekte aus
//   dem Katalog, und der Fortschritt kommt aus DEMSELBEN [Rekordbuch] wie
//   die Kampagnen-Karte (SIM-02). Keine Zahl wird umgebaut.
//
// REINES Dart (Flutter-frei), SIM-01: keine Zeit, kein Zufall.

import 'kampagne.dart';
import 'lernziele.dart';
import 'szenario.dart';
import 'sterne.dart';

/// Welche Mechaniken eine Station ins Spiel bringt.
///
/// Das ist die EINE Zuordnung Szenario -> Mechanik. Sie steht bewusst hier
/// und nicht im [Szenario]: das Szenario beschreibt den RAHMEN (Art, Vertrag,
/// Team), der Lehrplan die LEKTION. Jeder Eintrag ist an den Angaben des
/// Szenarios begruendet — kein Wunschdenken. Der Waechter in
/// `test/unit/lehrplan_test.dart` prueft, dass keine Station leer bleibt und
/// dass der Weg zusammen ALLE Lernziele abdeckt.
/// Jede Stufe hat EINEN thematischen Schwerpunkt und bringt damit mindestens
/// ein Lernziel, das vorher noch nicht dran war — der Weg ist ein Aufbau, keine
/// Wiederholung. Der Waechter in `test/unit/lehrplan_test.dart` haelt das fest.
const Map<String, List<Mechanik>> stationMechaniken = {
  // Festpreis, kleines Software-Projekt, stabiles Team: der Klassiker.
  // Hier lernt man den Vertrag (Festpreisrisiko), die Kalkulation, den
  // Sprint und die Startbesetzung — alle vier an EINER kleinen Aufgabe.
  'erstes-produkt': [
    Mechanik.vertragsart,
    Mechanik.sprintPlanung,
    Mechanik.teamBesetzung,
  ],
  // Dasselbe Geschaeft (Software), aber nach Aufwand UND mit knappem
  // Startkapital: hier wird die Liquiditaet zur Entscheidung — Kredit oder
  // langsamer wachsen, und was die Kapazitaet wirklich kostet.
  'wachstum': [
    Mechanik.finanzierung,
    Mechanik.liquiditaet,
    Mechanik.rechnungZahlung,
    Mechanik.kapazitaet,
  ],
  // Ein physisches Produkt: Werkzeug/Anlage statt nur Koepfe, Stueckkosten
  // und technische Schuld als Geschwindigkeitsverlust (kein Zins).
  'maschinenbau': [
    Mechanik.investition,
    Mechanik.kostenrechnung,
    Mechanik.technischeSchuld,
  ],
  // Aufstellen und BETREIBEN: der Ertrag kommt aus dem Bestand, nicht aus
  // dem Verkauf — hier wird Reputation zu Geld (Bestandskunden). Weil das
  // Geraet fast zum Selbstkostenpreis weggeht, muss der Aufbau kalkuliert
  // werden (Mechanik angebotKalkulation).
  'anlage': [
    Mechanik.reputation,
    Mechanik.angebotKalkulation,
    Mechanik.vertragsart,
  ],
  // Der Behoerdenweg: Huerden und Qualitaet entscheiden, nicht der Kunde.
  // Die Nachbesprechung zieht die Ursachen bis zur Buchung nach.
  'medizinprodukt': [
    Mechanik.huerden,
    Mechanik.reviewNachbereitung,
    Mechanik.qualitaet,
  ],
};

/// Eine Station des Lehrplans: ein Szenario PLUS das, was es lehrt.
class LehrplanStation {
  /// Die Stufe im Weg (1-basiert) — die didaktische Reihenfolge.
  final int stufe;

  /// Dasselbe [Szenario] wie im Katalog (kein zweites Modell).
  final Szenario szenario;

  /// Die Mechaniken, die die Station ins Spiel bringt.
  final List<Mechanik> mechaniken;

  /// Die Lernziele, die daraus folgen (aus [LernzielKatalog] abgeleitet).
  final List<Lernziel> lernziele;

  const LehrplanStation({
    required this.stufe,
    required this.szenario,
    required this.mechaniken,
    required this.lernziele,
  });

  /// Der Kurztitel fuer Anzeige und Bericht.
  String get titel => 'Stufe $stufe: ${szenario.titel}';

  /// Die Lernziel-Kennungen — fuer Bericht und Tests.
  List<String> get zielIds => [for (final z in lernziele) z.id];

  /// Die eine Zeile, die die Station einem Lernenden verspricht.
  String get lektion => szenario.lehre;
}

/// Der Lehrplan der Kampagne: der Weg mit seinen Lektionen.
class Lehrplan {
  /// Die Stationen in Weg-Reihenfolge (Stufe = Index + 1).
  final List<LehrplanStation> stationen;

  const Lehrplan(this.stationen);

  /// Der Lehrplan aus dem echten Szenario-Katalog.
  ///
  /// Reine Ableitung: die Mechaniken der Station (siehe [stationMechaniken])
  /// werden ueber [LernzielKatalog.fuerMechanik] in Lernziele uebersetzt.
  /// Die Reihenfolge bleibt die des Katalogs — der Lehrplan erfindet keinen
  /// eigenen Weg.
  factory Lehrplan.standard() {
    final stationen = <LehrplanStation>[];
    for (var i = 0; i < SzenarioKatalog.alle.length; i++) {
      final s = SzenarioKatalog.alle[i];
      final mechaniken = stationMechaniken[s.id] ?? const <Mechanik>[];
      final ziele = <Lernziel>[];
      for (final m in mechaniken) {
        for (final z in LernzielKatalog.fuerMechanik(m)) {
          if (!ziele.any((e) => e.id == z.id)) ziele.add(z);
        }
      }
      stationen.add(LehrplanStation(
        stufe: i + 1,
        szenario: s,
        mechaniken: mechaniken,
        lernziele: ziele,
      ));
    }
    return Lehrplan(stationen);
  }

  /// Alle Lernziele, die der Weg zusammen lehrt (in Katalog-Reihenfolge).
  List<Lernziel> get lernziele {
    final ids = <String>{};
    for (final s in stationen) {
      for (final z in s.lernziele) {
        ids.add(z.id);
      }
    }
    return [
      for (final z in LernzielKatalog.alle)
        if (ids.contains(z.id)) z,
    ];
  }

  /// Die Lernziele, die KEINE Station lehrt — der Lehrplan hat ein Loch.
  List<Lernziel> get unabgedeckt => [
        for (final z in LernzielKatalog.alle)
          if (!_istAbgedeckt(z.id)) z,
      ];

  bool _istAbgedeckt(String id) =>
      stationen.any((s) => s.lernziele.any((z) => z.id == id));

  /// Deckt der Weg alle Lernziele ab? Das ist das Fertig-Kriterium eines
  /// Lehrplans: nichts wird versprochen, was nirgends erfahrbar ist.
  bool get vollstaendig => unabgedeckt.isEmpty;

  /// Wie viele Lernziele der Weg abdeckt (fuer die Anzeige „x von y").
  int get abgedecktAnzahl => lernziele.length;

  /// Wie viele Lernziele es ueberhaupt gibt.
  int get gesamtAnzahl => LernzielKatalog.alle.length;

  /// Wachsen die Aufgaben? Die Projektlaenge darf nicht schrumpfen — sonst
  /// waere der Weg kein Aufbau, sondern eine Sammlung.
  bool get aufsteigend {
    for (var i = 1; i < stationen.length; i++) {
      if (stationen[i].szenario.projektTage <
          stationen[i - 1].szenario.projektTage) {
        return false;
      }
    }
    return true;
  }

  /// Die Station einer Szenario-Kennung.
  LehrplanStation? fuerSzenario(String id) {
    for (final s in stationen) {
      if (s.szenario.id == id) return s;
    }
    return null;
  }

  /// Die Lernziele, die in Stufe [stufe] ZUM ERSTEN MAL vorkommen — der
  /// didaktische Fortschritt der Stufe. Leer, wenn die Stufe nichts Neues
  /// bringt.
  List<Lernziel> neueZiele(int stufe) {
    final vorher = <String>{};
    for (final s in stationen) {
      if (s.stufe == stufe) {
        return [
          for (final z in s.lernziele)
            if (!vorher.contains(z.id)) z,
        ];
      }
      for (final z in s.lernziele) {
        vorher.add(z.id);
      }
    }
    return const [];
  }

  /// Die Lernziele, die noch VOR dem Spieler liegen: was eine noch nicht
  /// gemeisterte Station lehrt. Ehrlich aus dem [Rekordbuch] abgeleitet —
  /// wer eine Stufe gemeistert hat, hat sie gehabt.
  List<Lernziel> offeneLernziele(Rekordbuch buch) {
    final offen = <String>{};
    for (final p in Kampagne.standard().wegMitStand(buch)) {
      final gemeistert = p.offen && p.besteSterne >= Sterne.maximum;
      if (gemeistert) continue;
      final st = fuerSzenario(p.szenario.id);
      if (st == null) continue;
      for (final z in st.lernziele) {
        offen.add(z.id);
      }
    }
    return [
      for (final z in LernzielKatalog.alle)
        if (offen.contains(z.id)) z,
    ];
  }

  /// Die naechste Lektion: das erste Lernziel der naechsten offenen, noch
  /// nicht gemeisterten Station. Null, wenn die Kampagne durchgespielt ist —
  /// dann ist kein Ziel mehr offen.
  Lernziel? naechsteLektion(Rekordbuch buch) {
    final kampagne = Kampagne.standard();
    if (kampagne.durchgespielt(buch)) return null;
    final naechstes = kampagne.naechstesOffenes(buch);
    final st = fuerSzenario(naechstes.id);
    if (st == null || st.lernziele.isEmpty) return null;
    return st.lernziele.first;
  }
}
