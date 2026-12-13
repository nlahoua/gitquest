// Scrum — Sprints, Zeremonien und der Kalender.
//
// Scrum ist hier KEIN zweites Modell neben der Wirtschafts-Engine. Es ist
// der Zeitrahmen, in dem die vorhandenen Ereignisse stattfinden:
//
//   * Ein Sprint ist ein Fenster von Tagen. Das Quartal besteht aus mehreren
//     Sprints — genau wie im echten Projekt.
//   * Die Zeremonien (Planning, Daily, Review, Retro) sind Tage im Kalender.
//     An diesen Tagen passiert etwas MESSBARES: Review und Retro buchen
//     Kapital und veraendern Kennzahlen ueber die Engine.
//   * Der Nutzer KANN eine Zeremonie auslassen. Das ist die eigentliche
//     Lektion: Eine ausgelassene Retro ist kurzfristig gratis und kostet
//     mittelfristig Qualitaet — und damit mehr, als sie gekostet haette.
//
// SIM-01: Alles aus dem Tag abgeleitet. Kein ungeseedetes Random. Ein Sprint
// hat immer dieselbe Laenge, dieselben Zeremonientage, dieselben Ergebnisse.

import 'economy.dart';

/// Art einer Zeremonie. Die deutschen Begriffe sind die ueblichen.
enum ZeremonieArt {
  /// Sprint Planning: Umfang festlegen.
  planning,

  /// Daily Standup: kurzer Abgleich.
  daily,

  /// Sprint Review: Ergebnis dem Kunden zeigen.
  review,

  /// Retrospektive: Prozess verbessern.
  retro,

  /// Refinement: Backlog vorsortieren (kein Pflichttermin).
  refinement,
}

/// Eine Zeremonie an einem konkreten Tag.
class Zeremonie {
  final int tag;
  final ZeremonieArt art;
  final String titel;
  final String leitung;

  /// Was der Nutzer tun kann. Leer = Pflicht (die Zeremonie laeuft von selbst).
  final String aktion;

  /// Kurzbeschreibung, warum dieser Termin existiert.
  final String zweck;

  const Zeremonie({
    required this.tag,
    required this.art,
    required this.titel,
    required this.leitung,
    required this.zweck,
    this.aktion = '',
  });

  /// Dauer in Stunden — fuer die Kalenderdarstellung.
  int get stunden => switch (art) {
        ZeremonieArt.planning => 2,
        ZeremonieArt.daily => 1,
        ZeremonieArt.review => 2,
        ZeremonieArt.retro => 2,
        ZeremonieArt.refinement => 1,
      };

  /// Grobe Tageszeit, damit der Kalender glaubwuerdig wirkt.
  String get uhrzeit => switch (art) {
        ZeremonieArt.daily => '09:15',
        ZeremonieArt.refinement => '14:00',
        ZeremonieArt.planning => '10:00',
        ZeremonieArt.review => '15:00',
        ZeremonieArt.retro => '16:30',
      };

  /// Kann der Nutzer diesen Termin auslassen?
  /// Planning, Review und Retro sind waehlbar — die Lektion des Spiels.
  bool get auslassbar => switch (art) {
        ZeremonieArt.daily => false,
        ZeremonieArt.planning => true,
        ZeremonieArt.review => true,
        ZeremonieArt.retro => true,
        ZeremonieArt.refinement => true,
      };
}

/// Ein Sprint. Kennt seinen Zeitraum, seinen Zielumfang und seinen Zustand.
class Sprint {
  final int nummer;
  final int startTag;
  final int endTag;
  final String ziel;

  const Sprint({
    required this.nummer,
    required this.startTag,
    required this.endTag,
    required this.ziel,
  });

  int get laenge => endTag - startTag + 1;

  /// Ist [tag] in diesem Sprint?
  bool enthaelt(int tag) => tag >= startTag && tag <= endTag;

  /// Fortschritt 0..1 innerhalb des Sprints.
  double fortschritt(int tag) =>
      ((tag - startTag + 1) / laenge).clamp(0.0, 1.0);
}

/// Der Sprint-Plan: zerlegt die Projektperiode in gleich lange Sprints und
/// setzt die Zeremonien an die richtigen Tage.
///
/// Das ist bewusst KEIN Zufall: die Sprintlaenge ist Konfiguration, und
/// jeder Sprint hat denselben Rhythmus. Ein Team kann den Rhythmus lernen.
///
/// WICHTIG — [Projektplan]: Der Plan kennt BEIDES:
///   * die GEPLANTE Periode (was dem Kunden zugesagt war) und
///   * die TATSAECHLICHE Periode (geplant + Verlaengerung durch Huerden).
/// Die Sprints laufen ueber die tatsaechliche Periode, sonst waere der
/// Kalender genau dann leer, wenn das Projekt am meisten Aufmerksamkeit
/// braucht: im Rueckstand.
class ScrumPlan {
  /// Laenge eines Sprints in Tagen. Zwei Wochen sind der uebliche Takt.
  final int sprintTage;

  /// Die GEPLANTE Projektperiode in Tagen — das zugesagte Release-Datum.
  final int quartalsTage;

  /// Die TATSAECHLICHE Projektperiode: geplant plus Verlaengerung.
  /// Waechst, wenn Huerden das Release verschieben.
  final int tatsaechlicheTage;

  /// Sollen Dailies im Kalender stehen? Bei Sprintlaenge 10 waeren es
  /// 8 Stueck je Sprint — fuer die Uebersicht zu viel.
  final bool mitDailies;

  final int _sprintAnzahl;

  /// Die Sprints der tatsaechlichen Periode.
  final List<Sprint> sprints;

  /// Alle Zeremonien, aufsteigend nach Tag.
  final List<Zeremonie> zeremonien;

  ScrumPlan._(this.sprintTage, this.quartalsTage, this.tatsaechlicheTage,
      this.mitDailies, this.sprints, this.zeremonien)
      : _sprintAnzahl = sprints.length;

  /// Baut den Plan fuer eine Projektperiode.
  ///
  /// [sprintTage] wird so gekappt, dass die Periode ohne Restsprint aufgeht.
  /// Ein angeschnittenes Ende waere unsauber: der letzte Sprint haette dann
  /// eine Review ohne Retro. Lieber ein paar Tage kuerzer planen.
  factory ScrumPlan.fuer(
    int projektTage, {
    int sprintTage = 10,
    bool mitDailies = false,
  }) {
    final tage = sprintTage.clamp(1, projektTage);
    final anzahl = (projektTage / tage).floor().clamp(1, 999);

    final sprints = <Sprint>[];
    for (int i = 0; i < anzahl; i++) {
      sprints.add(Sprint(
        nummer: i + 1,
        startTag: i * tage + 1,
        endTag: (i + 1) * tage,
        ziel: _zielFuer(i + 1),
      ));
    }

    final zeremonien = <Zeremonie>[];
    for (final s in sprints) {
      zeremonien.addAll(_zeremonienFuer(s, mitDailies: mitDailies));
    }
    zeremonien.sort((a, b) => a.tag.compareTo(b.tag));

    return ScrumPlan._(
        tage, projektTage, projektTage, mitDailies, sprints, zeremonien);
  }

  /// Erweitert den Plan um [zusatzTage] — durch Huerden verschobene Tage.
  ///
  /// Die Zeremonien der BESTEHENDEN Sprints bleiben unveraendert: ein
  /// bereits geplantes Review wird nicht nachtraeglich verschoben, nur weil
  /// ein neuer Sprint hinten dran haengt. Das ist der Unterschied zwischen
  /// „Plan aendern" und „Verzug aufholen".
  ScrumPlan verlaengertUm(int zusatzTage) {
    if (zusatzTage <= 0) return this;

    final neuesZiel = tatsaechlicheTage + zusatzTage;
    final anzahl = (neuesZiel / sprintTage).floor().clamp(1, 999);

    final sprints = <Sprint>[
      ...this.sprints,
      for (int i = _sprintAnzahl; i < anzahl; i++)
        Sprint(
          nummer: i + 1,
          startTag: i * sprintTage + 1,
          endTag: (i + 1) * sprintTage,
          ziel: _zielFuer(i + 1),
        ),
    ];

    final zeremonien = <Zeremonie>[
      ...this.zeremonien,
      for (final s in sprints.skip(_sprintAnzahl))
        ..._zeremonienFuer(s, mitDailies: mitDailies),
    ];
    zeremonien.sort((a, b) => a.tag.compareTo(b.tag));

    return ScrumPlan._(
        sprintTage, quartalsTage, neuesZiel, mitDailies, sprints, zeremonien);
  }

  int get sprintAnzahl => _sprintAnzahl;

  /// Der Sprint, der [tag] enthaelt. Null, wenn der Tag ausserhalb liegt
  /// (z. B. ein Resttag am Quartalsende).
  Sprint? sprintFuer(int tag) {
    for (final s in sprints) {
      if (s.enthaelt(tag)) return s;
    }
    return null;
  }

  /// Die Zeremonien eines einzelnen Tages.
  List<Zeremonie> zeremonienAm(int tag) => [
        for (final z in zeremonien)
          if (z.tag == tag) z
      ];

  /// Die Zeremonien eines Sprints.
  List<Zeremonie> zeremonienIm(Sprint s) => [
        for (final z in zeremonien)
          if (s.enthaelt(z.tag)) z
      ];

  /// Der naechste Termin ab [tag] (inklusive).
  Zeremonie? naechste(int tag) {
    for (final z in zeremonien) {
      if (z.tag >= tag) return z;
    }
    return null;
  }

  /// Tage bis zum naechsten Sprintende ab [tag].
  int? tageBisSprintende(int tag) {
    final s = sprintFuer(tag);
    return s == null ? null : s.endTag - tag;
  }

  /// Zeremonien eines Sprints: Planning am ersten Tag, Review und Retro am
  /// letzten Tag. Dazu ein Refinement in der Mitte. Das ist der Standardtakt.
  static List<Zeremonie> _zeremonienFuer(Sprint s, {bool mitDailies = false}) {
    final liste = <Zeremonie>[
      Zeremonie(
        tag: s.startTag,
        art: ZeremonieArt.planning,
        titel: 'Sprint Planning (Sprint ${s.nummer})',
        leitung: 'Team + Product Owner',
        zweck: 'Umfang fuer Sprint ${s.nummer} festlegen: ${s.ziel}',
        aktion: 'Umfang bestaetigen',
      ),
    ];

    // Refinement in der Sprintmitte — nur bei genug Tagen sinnvoll.
    if (s.laenge >= 6) {
      liste.add(Zeremonie(
        tag: s.startTag + (s.laenge ~/ 2) - 1,
        art: ZeremonieArt.refinement,
        titel: 'Backlog Refinement',
        leitung: 'Team',
        zweck: 'Offene Tickets vorsortieren und schaetzen.',
        aktion: 'Backlog sortieren',
      ));
    }

    liste.addAll([
      Zeremonie(
        tag: s.endTag - 1,
        art: ZeremonieArt.review,
        titel: 'Sprint Review (Sprint ${s.nummer})',
        leitung: 'Team + Kunde',
        zweck: 'Ergebnis zeigen. Der Kunde entscheidet, was bleibt.',
        aktion: 'Review abhalten',
      ),
      Zeremonie(
        tag: s.endTag,
        art: ZeremonieArt.retro,
        titel: 'Retrospektive (Sprint ${s.nummer})',
        leitung: 'Team',
        zweck: 'Prozess verbessern. Ohne Retro wiederholen sich die Fehler.',
        aktion: 'Retro abhalten',
      ),
    ]);

    // Dailies: taeglich zwischen Planning und Review. Standardmaessig aus,
    // weil die Liste sonst den Kalender ueberlagert.
    if (mitDailies && s.laenge > 2) {
      for (int t = s.startTag + 1; t <= s.endTag - 2; t++) {
        liste.add(Zeremonie(
          tag: t,
          art: ZeremonieArt.daily,
          titel: 'Daily Standup',
          leitung: 'Team',
          zweck: 'Kurzer Abgleich: was lief, was blockiert.',
        ));
      }
    }

    return liste;
  }

  static String _zielFuer(int nummer) => switch (nummer) {
        1 => 'Grundgeruest und erste Features',
        2 => 'Kernfunktionen tragfaehig machen',
        3 => 'Integration und Stabilitaet',
        4 => 'Haertung und Release-Vorbereitung',
        _ => 'Weiterentwicklung und Politur',
      };
}

/// Wirkung einer Zeremonie auf die Firma. Die Zeremonien sind NICHT
/// folgenlos — sonst waere der Kalender Dekoration.
///
/// Fairness: Jede Zeremonie kostet (Zeit/Geld) und bringt etwas (Qualitaet,
/// Reputation, weniger Bugs). Auslassen spart jetzt und kostet spaeter.
class ZeremonieWirkung {
  /// Kosten in EUR — die Zeit des Teams.
  final double kosten;

  /// Veraenderung der Qualitaet.
  final double qualitaet;

  /// Veraenderung der Reputation.
  final double reputation;

  /// Veraenderung der offenen Bugs.
  final int bugs;

  /// Anteil der Tech-Debt-Tilgung (0..1) — Retros bauen Schulden ab.
  final double tilgung;

  /// Was der Nutzer sieht: warum diese Zeremonie zaehlt.
  final String wirkung;

  const ZeremonieWirkung({
    required this.kosten,
    this.qualitaet = 0,
    this.reputation = 0,
    this.bugs = 0,
    this.tilgung = 0,
    required this.wirkung,
  });

  /// Standardwirkung je Art. Die Werte sind am Quartalsbudget kalibriert:
  /// alle Zeremonien zusammen kosten rund ein Achtel des Umsatzes.
  static ZeremonieWirkung fuer(ZeremonieArt art) => switch (art) {
        ZeremonieArt.planning => const ZeremonieWirkung(
            kosten: 160,
            qualitaet: 1.5,
            wirkung: 'Klare Ziele senken die Nacharbeit.',
          ),
        ZeremonieArt.daily => const ZeremonieWirkung(
            kosten: 60,
            qualitaet: 0.3,
            bugs: -1,
            wirkung: 'Früh erkannte Blocker kosten weniger.',
          ),
        ZeremonieArt.review => const ZeremonieWirkung(
            kosten: 220,
            reputation: 2.0,
            qualitaet: 0.8,
            wirkung: 'Der Kunde sieht Fortschritt und bleibt an Bord.',
          ),
        ZeremonieArt.retro => const ZeremonieWirkung(
            kosten: 240,
            qualitaet: 2.5,
            tilgung: 0.08,
            wirkung: 'Prozessfehler behoben senken die technischen Schulden.',
          ),
        ZeremonieArt.refinement => const ZeremonieWirkung(
            kosten: 110,
            qualitaet: 0.6,
            bugs: -1,
            wirkung: 'Vorsortierte Tickets werden schneller fertig.',
          ),
      };
}

/// Wendet Zeremonien auf die Engine an — ueber dieselbe Buchhaltung wie
/// alles andere (SIM-02, SIM-05).
extension ScrumAnwendung on EconomyEngine {
  /// GP-LOOP-03: Der Schluessel einer Zeremonie im Buchungs-Guard.
  static String zeremonieSchluessel(Zeremonie z) => '${z.tag}:${z.art.name}';

  /// GP-LOOP-03: Wurde diese Zeremonie bereits gebucht (gehalten oder
  /// ausgelassen)? Genau EINMAL je Zeremonie — auch nach Wiederaufnahme.
  bool istZeremonieGebucht(Zeremonie z) =>
      zeremonienGebucht.contains(zeremonieSchluessel(z));

  /// Markiert eine Zeremonie als gebucht — fuer die Rekonstruktion aus dem
  /// Spielstand (analog [markiereBeantwortet]).
  void markiereZeremonieGebucht(String schluessel) =>
      zeremonienGebucht.add(schluessel);

  /// GP-LOOP-03: Die bereits gebuchten Zeremonien-Schluessel. Der Spielstand
  /// speichert sie, damit eine wiederhergestellte Partie keine Zeremonie
  /// erneut bucht.
  List<String> get gebuchteZeremonien => zeremonienGebucht.toList();

  /// Haelt eine Zeremonie ab und bucht die Wirkung.
  void halteZeremonieAb(Zeremonie z) {
    // GP-LOOP-03: Genau-einmal-Buchung. Zweiter Aufruf ist ein No-Op.
    final schluessel = zeremonieSchluessel(z);
    if (zeremonienGebucht.contains(schluessel)) return;
    zeremonienGebucht.add(schluessel);
    final w = ZeremonieWirkung.fuer(z.art);

    if (w.qualitaet != 0) {
      s.setzeFuerEngine(quality: (s.quality + w.qualitaet).clamp(0, 100));
    }
    if (w.reputation != 0) {
      s.setzeFuerEngine(
        reputation: (s.reputation + w.reputation).clamp(0, 100),
      );
    }
    if (w.bugs != 0) {
      s.setzeFuerEngine(openBugs: (s.openBugs + w.bugs).clamp(0, 999));
    }
    if (w.tilgung > 0 && s.techDebt > 0) {
      // OEK-05 (Review 5): Zeremonien wirken auf die TECHNISCHE Schuld
      // (Kennzahl), nicht auf die Finanzschuld.
      s.setzeFuerEngine(techDebt: s.techDebt * (1 - w.tilgung));
    }

    buche(
      z.tag,
      'Zeremonie: ${z.titel}',
      '${z.art.name} — ${w.kosten.toStringAsFixed(0)} EUR Teamzeit',
      -w.kosten,
      LedgerArt.zeremonie,
    );
  }

  /// Eine AUSGELASSENE Zeremonie. Kurzfristig gratis, mittelfristig teuer.
  ///
  /// Das ist die zentrale Lektion des Spiels: Wer die Retro auslaesst, spart
  /// an diesem Tag Geld — und zahlt ueber den naechsten Sprint mit
  /// Qualitaet und Schulden. Die Strafe ist bewusst NUR ein Teil der
  /// gesparten Zeit: Auslassen soll eine schlechte Entscheidung sein, kein
  /// Selbstmord.
  ///
  /// #119: Eine ausgelassene Zeremonie ist KEINE Einnahme. Gebucht wird nur
  /// der Restwert, der fuers Feuerloeschen draufgeht (40 % der Kosten) — als
  /// Ausgabe. Die Ersparnis (60 %) ergibt sich aus dem Vergleich mit dem
  /// Abhalten der Zeremonie; sie wird als eigene Kennzahl gezaehlt
  /// ([EngineState.zeremonienErsparnis]), nicht als Hauptbuchbetrag.
  void lasseZeremonieAus(Zeremonie z) {
    // GP-LOOP-03: Genau-einmal-Buchung. Zweiter Aufruf ist ein No-Op.
    final schluessel = zeremonieSchluessel(z);
    if (zeremonienGebucht.contains(schluessel)) return;
    zeremonienGebucht.add(schluessel);
    final w = ZeremonieWirkung.fuer(z.art);

    // Die Zeit war nicht umsonst: 40 % gehen fuers Feuerloeschen drauf.
    final feuerloeschen = w.kosten * 0.4;
    final ersparnis = w.kosten * 0.6;

    // Der verpasste Nutzen schlaegt als Qualitaet und Schulden durch.
    final qualityVerlust = switch (z.art) {
      ZeremonieArt.planning => 1.8,
      ZeremonieArt.review => 1.2,
      ZeremonieArt.retro => 2.8, // Ohne Retro wiederholen sich die Fehler.
      ZeremonieArt.refinement => 0.9,
      ZeremonieArt.daily => 0.5,
    };

    s.setzeFuerEngine(
      quality: (s.quality - qualityVerlust).clamp(0, 100),
      // OEK-05 (Review 5): Ausgelassene Zeremonien bauen TECHNISCHE Schuld
      // auf (reine Kennzahl) — kein Bankkredit.
      techDebt: s.techDebt + (z.art == ZeremonieArt.retro ? 400.0 : 120.0),
      zeremonienErsparnis: s.zeremonienErsparnis + ersparnis,
    );

    buche(
      z.tag,
      'Übersprungen: ${z.titel}',
      'Feuerlöschen ${feuerloeschen.toStringAsFixed(0)} EUR — '
          'gespart ${ersparnis.toStringAsFixed(0)} EUR, '
          'Qualität -${qualityVerlust.toStringAsFixed(1)}',
      -feuerloeschen,
      LedgerArt.zeremonieAusgelassen,
    );
  }
}
