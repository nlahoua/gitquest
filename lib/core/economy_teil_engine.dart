// ARC-07: Teil der Wirtschafts-Engine (`economy.dart`) — Klasse EconomyEngine und Review-Aufzeichnungen.
part of 'economy.dart';

class EconomyEngine {
  final Balancing b;

  // #102: Nach aussen nur lesbar; intern ueber _ledger veraendert.
  final List<LedgerEntry> _ledger = [];
  List<LedgerEntry> get ledger => UnmodifiableListView(_ledger);

  final EngineState s;
  int _streak = 0;
  int _letzterMiniTag = -999; // Tag des letzten Mini-Merges (SIM-03)
  int _letzterTag = 0; // Tag der zuletzt abgeschlossenen Buchung

  /// OEK-01 (Review 5): Wie viele Lieferungen (Merges) der Kunde seit dem
  /// letzten Meilenstein abgenommen hat. Ein Release zahlt NUR, wenn dieser
  /// Zaehler > 0 ist — sonst entstuende Geld ohne gelieferte Leistung, also
  /// genau der Kalender-Hebel („Geld aus Wochen-Skript"), der raus musste.
  /// Damit gilt das Review-Gate: eine Partie ohne gelieferte Story endet mit
  /// 0 EUR Umsatz.
  int _lieferungenSeitMeilenstein = 0;

  /// Spaß-Strategie 1: Bereits GETROFFENE Entscheidungen (Entscheidungs-Ids).
  /// Der Guard gegen Mehrfachauswahl laeuft hierueber — eine Entscheidung
  /// darf nur einmal beantwortet werden.
  final Set<String> _beantwortet = {};

  /// CR-05: Bereits BEANTWORTETE Code-Raetsel (Raetsel-Ids). Der Guard
  /// verhindert, dass ein Raetsel zweimal beantwortet (und damit zweimal
  /// gebucht) wird.
  final Set<String> _beantworteteRaetsel = {};

  /// CR-10: Die RICHTIG geloesten Code-Raetsel (Raetsel-Ids). Getrennt von
  /// [_beantworteteRaetsel], damit die Statistik „geloest vs. versucht"
  /// ehrlich bleibt: ein Versuch ist nicht automatisch eine Loesung.
  final Set<String> _geloesteRaetsel = {};

  /// FIX-01: Bereits beantwortete Review-Anfrage-Tage.
  final Set<int> _erledigteReviewTage = {};

  /// CR-07: Die Schwierigkeits-Stufe der Code-Raetsel (1..3). Sie lebt in der
  /// Engine, damit sie nach jeder Antwort fortschreitet und aus dem
  /// Spielstand wiederhergestellt werden kann (VER-01).
  RaetselStufe _raetselStufe = RaetselStufe();

  /// CR-07: Die aktuelle Raetsel-Stufe (1..3).
  int get raetselStufe => _raetselStufe.stufe;

  /// FIX-03: Der Sprint des letzten Stufenaufstiegs.
  int get raetselLetzterAufstiegSprint => _raetselStufe.letzterAufstiegSprint;

  /// VER-01 / FIX-03: Stellt die Stufe aus dem Spielstand wieder her.
  void setzeRaetselStufe(int stufe, [int letzterAufstiegSprint = -1]) =>
      _raetselStufe = RaetselStufe(stufe.clamp(1, 3), letzterAufstiegSprint);

  /// CR-06: Die Tages-Personalkosten — dieselbe Quelle wie in [closeDay]
  /// (Besetzung x 8h x Stundensatz), mit Rueckfall auf den Fixkosten-Block
  /// ohne gewaehlte Besetzung. Der Bonus eines Raetsels waechst damit ehrlich
  /// mit der Firma statt auf einem festen Wert zu ruhen.
  double get tagesPersonalkosten {
    final besetzung = teamRollenFuerKi;
    if (besetzung.isEmpty) {
      return b.fixkostenBei(s.reputation) *
          (projektart?.fixkostenFaktor ?? 1.0);
    }
    return besetzung.fold(0.0, (sum, r) => sum + 8 * r.stundensatz);
  }

  /// GP-LOOP-03: Zeremonien, die bereits GEHALTEN oder AUSGELASSEN wurden.
  /// Schluessel ist Tag+Art ("12:retro"). Der Guard verhindert, dass eine
  /// Zeremonie zweimal gebucht wird — egal ob ueber UI oder Wiederaufnahme.
  ///
  /// Nicht privat: die Zeremonie-Buchung liegt in einer Extension auf
  /// [EconomyEngine] (scrum.dart) und muss auf den Guard zugreifen.
  final Set<String> zeremonienGebucht = {};

  /// #95: Alle angewendeten Ereignisse in Reihenfolge. Die Werkzeug-Ansichten
  /// speisen sich hieraus statt aus hartcodierten Demo-Listen.
  final List<SimEvent> _ereignisse = [];
  List<SimEvent> get ereignisse => UnmodifiableListView(_ereignisse);

  /// [startKapital] erlaubt der UI, das Startkapital aus der
  /// [SpielKonfiguration] zu setzen (#96). [geplanteTage] ist die beim Start
  /// gewaehlte Projektperiode; daraus ergibt sich die tatsaechliche Periode,
  /// die Huerden nach hinten schieben koennen.
  ///
  /// GP-LOOP-07: [projektart] haengt die Oekonomie an die Projektart —
  /// Huerdenkosten und Fixkosten skalieren mit ihr. Ohne die Art bleibt
  /// das Spiel bei den Software-Werten (Rueckfall fuer Tests).
  Projektart? projektart;

  /// KI-01: Das aktive KI-Abo des Teams. `null` = KEIN Abo — und dann
  /// bucht [closeDay] exakt wie bisher (keine Zeile, keine Zahl aendert
  /// sich). Die Engine spiegelt hier nur, was der Aufrufer beim Start
  /// gewaehlt hat; sie rechnet die KI NICHT selbst aus (das tut [KiLeistung]).
  KiAbo? kiAbo;

  /// KI-02: Die Rollen des GEWAEHLTEN Teams — die Grundlage der Review-
  /// Kapazitaet fuer die KI-Leistung.
  ///
  /// WARUM DIE ENGINE DIE ROLLEN BRAUCHT:
  ///   Die KI-Reifung und die Verstaerker-Wirkung haengen an der Zahl der
  ///   pruefenden Kraefte (Senior/Architekt/Physiker). Ohne diese Liste
  ///   koennte [closeDay] die Tagesleistung nicht ausrechnen. Sie kommt aus
  ///   der Startbesetzung; ohne Wahl ist sie leer — dann wirkt die
  ///   Verstaerker-KI ehrlich gar nicht (kein Pruefer) und der Ersatz
  ///   liefert seine feste Grundleistung.
  List<Rolle> teamRollenFuerKi = const [];

  /// SD-01: Die geltenden TEAM-REGELN als TAGES-WIRKUNG. Sie wirken TAEGLICH
  /// in [closeDay] — Merge, Bug und Review sind keine Einzelklicks mehr,
  /// sondern die dauerhafte Haltung des Teams (SP-01).
  ///
  /// WARUM ALS FUNKTION UND NICHT ALS TEAM-REGELSATZ:
  ///   Der Regelsatz (lib/core/team_regeln.dart) importiert `economy.dart`.
  ///   Wuerde die Engine ihn zurueckimportieren, entstuende ein Zyklus. Die
  ///   Engine bleibt daher frei von der Team-Regel-DOMAENE: der Aufrufer
  ///   reicht die bereits berechnete Tageswirkung herein (eine kleine
  ///   Datenstruktur, siehe [TeamTagesWirkung]). Damit liest die Engine die
  ///   Regeln WIRKLICH — die Regel aendert den Tagesausgang messbar.
  ///
  /// null = keine Regel verdrahtet: der Tag schliesst bitgleich wie vorher
  /// (alle bestehenden Tests bleiben gruen). Erst wer Regeln SETZT, sieht
  /// eine Wirkung.
  TeamTagesWirkung? Function(int tag)? teamRegelnWirkung;

  EconomyEngine(
      [this.b = const Balancing(),
      double startKapital = 10000,
      int geplanteTage = 90,
      this.projektart])
      : s = EngineState(capital: startKapital, projektTage: geplanteTage);

  void _book(
    int day,
    String cause,
    String formula,
    double amount,
    LedgerArt art, {
    List<String> kette = const [],
  }) {
    // OEK-11 (Review 5): Die Wirkungstabelle ENTSCHEIDET, ob die Buchung die
    // Kasse bewegt — nicht mehr blind jeder Betrag. Eine Rueckstellung
    // (altBug) ist Aufwand im Ergebnis, aber (noch) KEIN Geldabfluss: sie
    // darf `capital` nicht anfassen. Damit gilt: `capital` ist die KASSE.
    //
    // Der Eintrag ins Hauptbuch behaelt trotzdem den vollen [amount] — das
    // ERGEBNIS summiert ihn ueber `ergebnisAus` (nur erfolgswirksame Arten),
    // und `capitalAfter` traegt den Kassenstand NACH der Buchung (der sich
    // bei einer reinen Rueckstellung nicht aendert).
    final w = wirkungVon(art);
    if (w.kasse) {
      s.setzeFuerEngine(capital: s.capital + amount);
    }
    if (day > _letzterTag) _letzterTag = day;
    _ledger.add(LedgerEntry(day, cause, formula, amount, s.capital,
        art: art, kette: kette));
  }

  /// SIM-05: Oeffentliche Buchung fuer Module ausserhalb der Engine
  /// (Huerden, Zeremonien, Planung). Ohne sie muesste die Logik die
  /// Buchhaltung nachbauen — Formel und Kontostand kaemen dann auseinander.
  ///
  /// #121: [art] ist die Kategorie der Buchung. Der [cause] bleibt
  /// Anzeigetext und wird NICHT mehr ausgewertet.
  void buche(
    int day,
    String cause,
    String formula,
    double amount,
    LedgerArt art, {
    List<String> kette = const [],
  }) =>
      _book(day, cause, formula, amount, art, kette: kette);

  /// Stellt gespeicherte Hauptbuch-Einträge beim Laden eines Spielstands
  /// wieder her, ohne die Kasse erneut zu verändern.
  void stelleLedgerWiederHer(List<LedgerEntry> eintraege) {
    _ledger
      ..clear()
      ..addAll(eintraege);
  }

  /// Rechnet die Faktoren der Merge-Einnahme aus, OHNE den Zustand zu aendern.
  /// Gibt den Betrag und die Faktorwerte zurueck, damit die Formel exakt den
  /// gebuchten Wert beschreibt (#87).
  ({double betrag, double fR, double fQ, double faktor, double qVorher})
      _mergeRechnung(int size, bool isMini) {
    final fR = 0.5 + s.reputation / 100;
    final qVorher = s.quality;
    final fQ = (0.5 + (qVorher / 100) * b.qualitaetsGewicht + 0.2) *
        b.qualitaetsBonus(qVorher);
    double mS = size.toDouble();
    double faktor = 1.0;
    if (isMini) {
      faktor = max(pow(b.miniPrDeckel, _streak).toDouble(), 0.05);
      mS *= faktor;
    }
    final betrag = b.basisWert * fR * fQ * mS * 0.1;
    return (
      betrag: betrag,
      fR: fR,
      fQ: fQ,
      faktor: faktor,
      qVorher: qVorher,
    );
  }

  /// Verbucht einen Merge. Serie, Buchung und Qualitaet an einer Stelle,
  /// damit Betrag und Formel denselben Zustand sehen (#87).
  void _merge(int day, String titel, int size) {
    final isMini = size == 1;
    if (isMini) {
      // Zeitbasierte Serie: nur Mini-PRs im Fenster zaehlen (#93).
      if (day - _letzterMiniTag <= b.miniSerieFensterTage) {
        _streak++;
      } else {
        _streak = 1;
      }
      _letzterMiniTag = day;
    } else {
      _streak = 0;
      _letzterMiniTag = -999;
    }

    final r = _mergeRechnung(size, isMini);
    s.setzeFuerEngine(merged: s.merged + 1);
    // OEK-01: Diese Lieferung steht jetzt zur Abnahme (zahlt der Kunde am
    // Meilenstein ab).
    _lieferungenSeitMeilenstein++;

    // Formel aus den Werten VOR dem Qualitaets-Update bauen (#87).
    final deckel =
        isMini ? ' * m_S(0.35^$_streak=${r.faktor.toStringAsFixed(3)})' : '';
    final formel = 'U=${b.basisWert.toStringAsFixed(0)}'
        ' * f_R(${s.reputation.toStringAsFixed(0)})=${r.fR.toStringAsFixed(2)}'
        ' * f_Q(${r.qVorher.toStringAsFixed(1)})=${r.fQ.toStringAsFixed(3)}'
        '$deckel * size=$size * 0.1';

    s.setzeFuerEngine(
        quality:
            min(100, s.quality + b.mergeQualitaetsZuwachs(r.qVorher, isMini)));

    // OEK-01 (Review 5): Ein Merge ist die GELIEFERTE und ABGENOMMENE
    // Leistung — genau das, was der Kundenvertrag bezahlt. Geld entsteht
    // deshalb HIER und nur hier (plus der ereignisgebundenen [abnahme] fuer
    // Meilensteine). Der fruehere Kalender-Erloes (Launch-Bonus beim Release)
    // zahlte dagegen fuer den Wochenrhythmus statt fuer Arbeit und ist raus
    // (OEK-12).
    //
    // Die Formel bleibt erhalten, damit der Betrag nachrechenbar ist (#87).
    _book(
      day,
      'Merge: $titel',
      formel,
      r.betrag,
      LedgerArt.merge,
    );
  }

  /// OEK-01 (Review 5): DIE EINNAHME — der Kunde nimmt gelieferte Arbeit ab.
  ///
  /// WARUM GENAU HIER UND NICHT BEIM MERGE:
  ///   Einnahmen duerfen nur aus KUNDENVERTRAEGEN entstehen. Ein Merge ist
  ///   Arbeit im eigenen Haus; erst die Abnahme durch den Kunden macht aus
  ///   ihr Geld. Diese Methode bucht deshalb den vereinbarten Auftragswert
  ///   bei erreichtem Meilenstein/Release.
  ///
  /// WAS GEBUCHT WIRD:
  ///   [betrag] fliesst in die KASSE und zaehlt im ERGEBNIS (Buchungsart
  ///   [LedgerArt.abnahme]). [formel] beschreibt die Herkunft fuer das
  ///   Hauptbuch. Der Betrag wird nicht neu erfunden — der Aufrufer reicht
  ///   den aus dem Vertrag/[Kunde] abgeleiteten Wert herein (eine Wahrheit).
  void abnahme(
    int day,
    String titel,
    double betrag, {
    String formel = 'Kundenabnahme',
  }) {
    if (betrag <= 0) return; // keine Abnahme ohne Wert — keine Leerbuchung
    _book(day, 'Abnahme: $titel', formel, betrag, LedgerArt.abnahme);
    s.setzeFuerEngine(
      reputation: min(100, s.reputation + 1),
    );
  }

  /// OEK-15 (Review 5): DIE GELDFOLGE DES KUNDEN — die Kundenlaune als Preis.
  ///
  /// Ein begeisterter Kunde zahlt einen Aufschlag (Anerkennung), ein
  /// veraergerter behaelt einen Teil ein. Die Richtung entscheidet die
  /// Buchungsart: positiv = [LedgerArt.kundenbonus], negativ =
  /// [LedgerArt.einbehalt]. Beide bewegen Geld UND zaehlen im Ergebnis — es
  /// ist ein echter Erloes bzw. eine echte Erloesminderung.
  ///
  /// Bei einem neutralen Kunden (zufrieden) ist der Saldo 0: es gibt KEINE
  /// Leerbuchung und keinen stillen Balancing-Hebel.
  void kundenfolge(int day, Kundengeldfolge folge) {
    if (folge.saldo == 0) return;
    final bonus = folge.saldo > 0;
    _book(
      day,
      bonus
          ? 'Kundenbonus: ${folge.stufe.bezeichnung}'
          : 'Einbehalt: ${folge.stufe.bezeichnung}',
      folge.begruendung,
      folge.saldo,
      bonus ? LedgerArt.kundenbonus : LedgerArt.einbehalt,
    );
  }

  /// OEK-15 (Review 5): DIE GELDFOLGE DES WETTBEWERBS — das Rennen ums
  /// Release. Wer zuerst liefert, holt den Markt-Bonus; wer zu spaet kommt,
  /// verliert einen Teil als Preis-Druck.
  ///
  /// Richtung wie bei [kundenfolge]: positiv = [LedgerArt.marktbonus],
  /// negativ = [LedgerArt.preisdruck]. Kein Bonus-Rennen, kein Geld.
  void wettbewerbsfolge(int day, Wettbewerbsgeldfolge folge) {
    if (folge.saldo == 0) return;
    final bonus = folge.saldo > 0;
    _book(
      day,
      bonus ? 'Markt-Bonus' : 'Preis-Druck',
      folge.begruendung,
      folge.saldo,
      bonus ? LedgerArt.marktbonus : LedgerArt.preisdruck,
    );
  }

  /// OEK-06 (Review 5): Ein DARLEHEN aufnehmen.
  ///
  /// WARUM UEBER DAS HAUPTBUCH:
  ///   Bisher war eine Schuld ein direkt gesetzter Wert — und damit die
  ///   einzige Bilanzposition ohne Buchungssatz. Die Bilanz ging nur auf,
  ///   solange sich die Schulden NICHT aenderten. Mit dieser Buchung waechst
  ///   die AKTIVA (Kasse) und die PASSIVA (Verbindlichkeit) im selben Zug —
  ///   ein Darlehen ist kein Gewinn und zaehlt deshalb NICHT im Ergebnis.
  void darlehen(int day, double betrag) {
    if (betrag <= 0) return;
    s.setzeFuerEngine(debt: s.debt + betrag);
    _book(
      day,
      'Darlehen',
      'Aufnahme ${betrag.toStringAsFixed(0)} EUR (Verbindlichkeit)',
      betrag,
      LedgerArt.kredit,
    );
  }

  /// OEK-06: Ein Darlehen TILGEN — Geld aus der Kasse, Verbindlichkeit ab.
  /// Getilgt wird hoechstens bis zur bestehenden Schuld (kein negativer
  /// Kredit). Auch die Tilgung ist KEIN Aufwand (der Zins ist der Aufwand).
  void tilge(int day, double betrag) {
    if (betrag <= 0 || s.debt <= 0) return;
    final t = min(betrag, s.debt);
    s.setzeFuerEngine(debt: s.debt - t);
    _book(
      day,
      'Tilgung',
      'Rueckzahlung ${t.toStringAsFixed(0)} EUR (Verbindlichkeit)',
      -t,
      LedgerArt.tilgung,
    );
  }

  /// SIM-05: Tagesabschluss. Bucht die anteiligen Tech-Debt-Zinsen und die
  /// taeglichen Fixkosten. Erst dadurch kann das Kapital dauerhaft sinken und
  /// eine Insolvenz entstehen (#93).
  ///
  /// #117: `techDebtZins` ist ein JAHRESZINS (Default 4 % p. a.). Der Zins
  /// wird an genau einer Stelle auf den Tag umgerechnet: Jahreszins / 365.
  /// Vorher stand hier /30 (Monat -> Tag), was die Schuld ~12-mal teurer
  /// machte, als die Formel im Hauptbuch nahelegt.
  void closeDay(int day) {
    // OEK-05 (Review 5): Verzinst wird nur die FINANZSCHULD (`debt`), nicht
    // die technische Schuld. Technische Schuld ist eine Kennzahl ohne Zins.
    // Ohne Finanzschuld faellt hier gar kein Zins an.
    if (s.debt > 0) {
      final zins = s.debt * b.techDebtZins / 365;
      _book(
        day,
        'Finanzschuld-Zins',
        'Jahreszins ${(b.techDebtZins * 100).toStringAsFixed(1)}% / 365 = ${zins.toStringAsFixed(2)}',
        -zins,
        LedgerArt.zins,
      );
    }
    // OEK-02 (Review 5): Die laufenden Kosten kommen aus der BESETZUNG,
    // nicht mehr aus einem Pauschalblock.
    //
    // WARUM DAS DER KERN VON OEK-02 IST:
    //   Der alte Block (`tagesFixkosten` 460 EUR/Tag fuer ALLE) war ein
    //   versteckter Schwierigkeitsregler: wer billig besetzte, zahlte
    //   DENSELBEN Tagesssatz. Erst wenn die Gehaelter aus den gewaehlten
    //   Rollen folgen, wirkt die Teamwahl aufs Geld — die Kernlektion.
    //
    // ZWEI GETRENNTE BLOCKE (bewusst sichtbar je eigene Zeile):
    //   * [LedgerArt.personal] — Gehaelter = Personen x 8h x Stundensatz.
    //     Die Quelle ist [teamRollenFuerKi] (die gewaehlte Besetzung,
    //     dieselbe Liste, die schon die Kapazitaet treibt).
    //   * [LedgerArt.miete] — Bueros/Werkzeug, besetzungsunabhaengig.
    //
    // RUECKFALL OHNE BESETZUNG (leere Liste): Dann gibt es keine gewaehlten
    // Rollen — die alte Pauschalrechnung greift bitgleich weiter. So bleibt
    // jeder bestehende Test ohne Teamwahl unveraendert gruen.
    final besetzung = teamRollenFuerKi;
    final personalBrutto = besetzung.isEmpty
        ? 0.0
        : besetzung.fold(0.0, (sum, r) => sum + 8 * r.stundensatz);
    final mietBlockBrutto = b.mieteProTag *
        (1 - b.fixkostenReputationsRabatt * (s.reputation / 100)) *
        (projektart?.fixkostenFaktor ?? 1.0);
    // Mit gewaehlter Besetzung: Personal + Miete. Ohne: der alte Pauschalblock
    // (damit die Besetzungs-Bruecke rueckwaerts kompatibel bleibt).
    final fixkostenBrutto = besetzung.isEmpty
        ? b.fixkostenBei(s.reputation) * (projektart?.fixkostenFaktor ?? 1.0)
        : personalBrutto + mietBlockBrutto;
    // SD-08: Eine Scope-Kuerzung streicht Umfang DAUERHAFT — und damit auch
    // laufende Fixkosten (weniger offene Arbeit, kleineres Team, schlankerer
    // Betrieb). Der Nachlass sinkt nie unter 0: mehr als die Bruttokosten
    // kann eine Kuerzung nicht sparen.
    final nachlass = s.fixkostenNachlass.clamp(0.0, fixkostenBrutto);
    final fixkosten = fixkostenBrutto - nachlass;
    if (besetzung.isNotEmpty) {
      // OEK-02: ZWEI ehrliche Zeilen statt einer Sammelzeile.
      final personal = personalBrutto *
          (fixkostenBrutto > 0 ? fixkosten / fixkostenBrutto : 1.0);
      final miete = fixkosten - personal;
      _book(
        day,
        'Personalkosten',
        'Gehälter aus Besetzung: ${besetzung.length} Rollen × 8h '
            '= ${personal.toStringAsFixed(0)} EUR/Tag'
            '${nachlass > 0 ? ' (Scope-Nachlass −${nachlass.toStringAsFixed(0)})' : ''}',
        -personal,
        LedgerArt.personal,
      );
      if (mietBlockBrutto > 0) {
        _book(
          day,
          'Miete',
          'Miete + Werkzeug = ${mietBlockBrutto.toStringAsFixed(0)}'
              '${b.fixkostenReputationsRabatt > 0 ? ' (Ruf ${s.reputation.toStringAsFixed(0)} senkt)' : ''}',
          -miete,
          LedgerArt.miete,
        );
      }
    } else if (fixkostenBrutto > 0) {
      final artZuschlag =
          (projektart != null && projektart!.fixkostenFaktor != 1.0)
              ? ' · ${projektart!.bezeichnung} ×${projektart!.fixkostenFaktor}'
              : '';
      final nachlassHinweis = nachlass > 0
          ? ' − Scope-Nachlass ${nachlass.toStringAsFixed(0)}'
          : '';
      if (fixkosten > 0) {
        _book(
          day,
          'Tagesfixkosten',
          'Miete + Gehälter = ${fixkostenBrutto.toStringAsFixed(0)}'
              '${b.fixkostenReputationsRabatt > 0 ? ' (Ruf ${s.reputation.toStringAsFixed(0)} senkt)' : ''}'
              '$artZuschlag$nachlassHinweis'
              ' = ${fixkosten.toStringAsFixed(0)}',
          -fixkosten,
          LedgerArt.fixkosten,
        );
      } else if (nachlass > 0) {
        // Die Kuerzung deckt den ganzen Fixkostenblock: es entsteht KEINE
        // Ausgabe. Die Buchung mit Betrag 0 haelt die Wirkung trotzdem im
        // Hauptbuch fest (nachvollziehbar, #87).
        _book(
          day,
          'Tagesfixkosten',
          'Miete + Gehälter = ${fixkostenBrutto.toStringAsFixed(0)}'
              '$artZuschlag — voll durch Scope-Nachlass '
              '${nachlass.toStringAsFixed(0)} gedeckt',
          0,
          LedgerArt.fixkosten,
        );
      }
    }

    // OEK-10 (Review 5): Aktivierte Investitionen werden ueber ihre
    // Nutzungsdauer ABGESCHRIEBEN — der Aufwand ohne Geldabfluss. Die faellige
    // Summe ist rein aus dem Hauptbuch abgeleitet; gebucht wird nur die
    // Differenz zu dem, was schon abgeschrieben ist. So bleibt die Rechnung
    // nach jedem Neustart exakt und die Bilanz ausgeglichen (Aktiva -
    // Anlagevermoegen = Eigenkapital sinkt im gleichen Schritt).
    final faellig = abschreibungFaellig(_ledger, day);
    final abschreibungOffen = faellig - abschreibungGebucht(_ledger);
    if (abschreibungOffen > 0.005) {
      _book(
        day,
        'Abschreibung',
        'Anlagegut über $abschreibungNutzungsdauerTage Tage: '
            '${abschreibungOffen.toStringAsFixed(0)} EUR',
        -abschreibungOffen,
        LedgerArt.abschreibung,
      );
    }

    // KI-01: Das KI-Abo ist eine EIGENE, laufende Kostenart — sichtbar als
    // eigener Eintrag [LedgerArt.kiBetrieb], getrennt von Miete/Gehaeltern.
    // Nur buchen, wenn ein AKTIVES Abo gesetzt ist; ohne Abo entsteht
    // KEINE Zeile und keine Zahl (die alten Tests bleiben gruen).
    final abo = kiAbo;
    if (abo != null && abo.istAktiv) {
      final art = projektart ?? Projektart.software;
      final kosten = abo.tageskosten(art);
      if (kosten > 0) {
        _book(
          day,
          'KI-Abo (${abo.ausrichtung.bezeichnung}, Stufe ${abo.stufeBegrenzt})',
          'KI-Betrieb = ${kosten.toStringAsFixed(0)} EUR/Tag',
          -kosten,
          LedgerArt.kiBetrieb,
        );
        s.setzeFuerEngine(
          kiKostenGesamt: s.kiKostenGesamt + kosten,
        );
      }

      // KI-02: Die KI LIEFERT auch — ihre Tagesleistung ist der Punktestand,
      // mit dem sie reift (und der in den Durchsatz eingeht).
      //
      // WARUM HIER UND NICHT IN DER UI:
      //   Die Reifung geschieht ueber GELIEFERTE PUNKTE. Wer sie
      //   fortschreibt, muss den echten Punktestand kennen — das kann nur
      //   die Engine, die die Tage schliesst. Die UI hat diesen Wert bisher
      //   immer als 0 hereingereicht; die KI blieb damit ewig "frisch".
      //
      // Der Rollen-Bezug (Review-Kapazitaet) kommt aus den GEWAEHLTEN
      // Rollen. Fehlt er (kein Team gewaehlt), ist die Liste leer und die
      // KI wirkt — genau wie im Modell beschrieben — nur als Ersatz ohne
      // Review-Bonus (Verstaerker: 0). Das ist ehrlich, nicht ein Fehler.
      final rollen = teamRollenFuerKi;
      final leistung = KiLeistung.leistungProTag(
        ausrichtung: abo.ausrichtung,
        stufe: abo.stufeBegrenzt,
        rollen: rollen,
        geliefertePunkte: s.kiGeliefertePunkte,
        art: art,
      );
      s.setzeFuerEngine(
        kiLeistungProTag: leistung,
        kiGeliefertePunkte: s.kiGeliefertePunkte + leistung,
      );
    } else {
      // Ohne Abo ist die KI-Tagesleistung exakt 0 — der Nullpfad bleibt
      // bitgleich zum Vorzustand.
      s.setzeFuerEngine(kiLeistungProTag: 0);
    }

    // SD-01: Die TEAM-REGELN wirken jeden Tag. Sie sind die dauerhafte
    // Haltung des Teams (Merge, Bug, Review) — kein Einzelklick, sondern
    // der Tagesrhythmus selbst. Der Aufrufer liefert die bereits berechnete
    // Tageswirkung (die Engine kennt die Regel-Domaene nicht, siehe Feld).
    //
    // WARUM UEBER `_book` UND NICHT DIREKT:
    //   Jede Regelwirkung soll eine ECHTE, nachvollziehbare Hauptbuchzeile
    //   haben — Kapitalaenderung, Formel, Kontostand danach. Nur so ist
    //   eine Regel im Spiel ueberpruefbar (nicht bloss eine stille Zahl).
    final regelWirkung = teamRegelnWirkung?.call(day);
    if (regelWirkung != null && regelWirkung.hatWirkung) {
      s.setzeFuerEngine(
        quality: (s.quality + regelWirkung.qualitaet).clamp(0, 100),
        reputation: (s.reputation + regelWirkung.reputation).clamp(0, 100),
        openBugs: max(0, s.openBugs + regelWirkung.bugs),
        techDebt: max(0, s.techDebt + regelWirkung.techDebt),
      );
      // Kapital ueber _book fortschreiben — sonst liefe der Kontostand davon.
      _book(
        day,
        'Team-Regeln',
        regelWirkung.formel,
        regelWirkung.kapital,
        LedgerArt.teamRegel,
      );
    }
  }

  /// Spaß-Strategie 1: Bucht die Wahl des Spielers DETERMINISTISCH.
  ///
  /// Die Wirkung der Option (Kapital/Qualitaet/Reputation/Bugs/Debt/Tage)
  /// wird genau einmal gebucht — auch bei Wirkung 0, damit das Hauptbuch
  /// die Entscheidung als Ereignis nachvollziehbar festhaelt (#87).
  ///
  /// Rueckgabe: true = gebucht, false = bereits beantwortet ODER unbekannte
  /// Option. Der Guard verhindert Mehrfachauswahl derselben Entscheidung.
  bool entscheide(Entscheidung e, String optionsId) {
    if (_beantwortet.contains(e.id)) return false;
    final o = e.option(optionsId);
    if (o == null) return false;

    _beantwortet.add(e.id);
    s.ergaenzeEntscheidung(optionsId);

    final w = o.wirkung;
    // BAL-06 / BAL-09: Geplante Mehrarbeit (w.tage > 0 bei Refactoring/Nachtrag)
    // verschiebt projektTage; schnelle Abkürzungen (w.techDebt >= 800) bei bereits
    // hoher technischer Schuld (>= 2000) lösen ungeplante Nacharbeit (+1 Tag
    // Release-Verzug) aus, gedeckelt auf 50 % der geplanten Projektperiode.
    final geplanteTage = max(1, s.projektTage - s.releaseVerzug);
    final maxVerzug = (geplanteTage * 0.5).floor();
    final nacharbeitVerzug = (w.techDebt >= 800 && s.techDebt >= 2400) ? 1 : 0;
    final neuerVerzug =
        (s.releaseVerzug + nacharbeitVerzug).clamp(0, maxVerzug);
    final verzugDelta = neuerVerzug - s.releaseVerzug;
    final neueProjektTage = s.projektTage + w.tage + verzugDelta;

    // Alle Werte AUSSER dem Kapital direkt setzen. Das Kapital wird
    // bewusst NICHT hier gesetzt: `_book` schreibt es fort und traegt die
    // Buchung ins Hauptbuch ein. Sonst wuerde der Kapital-Delta zweimal
    // gebucht (einmal direkt, einmal ueber _book).
    s.setzeFuerEngine(
      quality: (s.quality + w.qualitaet).clamp(0, 100),
      reputation: (s.reputation + w.reputation).clamp(0, 100),
      openBugs: max(0, s.openBugs + w.bugs),
      techDebt: max(0, s.techDebt + w.techDebt),
      releaseVerzug: neuerVerzug,
      projektTage: neueProjektTage,
      // OEK-06: Eine Finanzierung veraendert die FINANZSCHULD — eine Aufnahme
      // erhoeht sie, eine Tilgung senkt sie (nie unter 0).
      debt: max(0, s.debt + w.debt),
    );
    // Kapital ueber _book fortschreiben, damit capitalAfter stimmt und die
    // Buchung im Hauptbuch steht (SIM-02). Die ART kommt aus der Option: eine
    // Spielerwahl bucht als [LedgerArt.entscheidung], ein Darlehen dagegen als
    // [LedgerArt.kredit] (Geld OHNE Erfolg) — sonst zaehlte es als Gewinn.
    final formelText = verzugDelta > 0
        ? '${o.formel} · +$verzugDelta Tage Verzug (Nacharbeit wegen hoher Tech-Debt)'
        : o.formel;
    _book(e.tag, o.buchungCause, formelText, w.kapital, o.art);
    _letzterTag = e.tag > _letzterTag ? e.tag : _letzterTag;
    return true;
  }

  /// True, wenn diese Entscheidung bereits beantwortet wurde (Guard).
  bool istBeantwortet(String entscheidungsId) =>
      _beantwortet.contains(entscheidungsId);

  /// Setzt eine Entscheidungs-ID als beantwortet — fuer die Rekonstruktion
  /// aus dem Spielstand. Ohne das koennte eine wiederhergestellte Partie
  /// eine bereits getroffene Wahl erneut anbieten/buchen.
  void markiereBeantwortet(String entscheidungsId) =>
      _beantwortet.add(entscheidungsId);

  /// Die IDs der bereits BEANTWORTETEN Entscheidungen (nicht die der
  /// Optionen). Der Spielstand speichert SOWOHL die Options-IDs (Score)
  /// als auch diese IDs (Wiederaufnahme-Guard) — sonst koennte eine
  /// bereits getroffene Wahl nach dem Neustart erneut gebucht werden.
  List<String> get beantworteteEntscheidungen =>
      UnmodifiableListView(_beantwortet.toList());

  /// SP-02: PRs, deren Bug durch ein richtig gelöstes Review verhindert wurde.
  final Set<String> _verhindertePrBugs = {};

  /// SP-02: PRs, bei denen ein Bug durch ein falsches Review durchgerutscht ist.
  final Set<String> _durchgerutschtePrBugs = {};

  /// SP-03: Aufzeichnungen aller beantworteten Reviews.
  final List<ReviewAufzeichnung> _reviewAufzeichnungen = [];

  /// SP-03: Aufzeichnungen der sichtbaren Folgen von Reviews.
  final List<ReviewFolge> _reviewFolgen = [];

  /// SP-03: Liefert alle Review-Aufzeichnungen.
  List<ReviewAufzeichnung> get reviewAufzeichnungen =>
      UnmodifiableListView(_reviewAufzeichnungen);

  /// SP-03: Liefert alle sichtbaren Review-Folgen.
  List<ReviewFolge> get reviewFolgen => UnmodifiableListView(_reviewFolgen);

  /// SP-03: Liefert alle Review-Hinweise für einen bestimmten Tag (Tagesrückblick).
  List<String> reviewHinweiseFuerTag(int tag) =>
      _reviewFolgen.where((f) => f.folgeTag == tag).map((f) => f.text).toList();

  /// SP-03: Liefert alle Review-Hinweise innerhalb eines Tagesbereichs (z. B. Sprint).
  List<String> reviewHinweiseFuerBereich(int startTag, int endTag) =>
      _reviewFolgen
          .where((f) => f.folgeTag >= startTag && f.folgeTag <= endTag)
          .map((f) => f.text)
          .toList();

  /// SP-02: Liefert zurück, ob der Bug für einen PR durch ein Review verhindert wurde.
  bool istPrBugVerhindert(String prTitel) =>
      _verhindertePrBugs.contains(prTitel);

  /// SP-02: Liefert die Liste aller PRs mit durch Review verhinderten Bugs.
  List<String> get verhindertePrBugs =>
      UnmodifiableListView(_verhindertePrBugs.toList());

  /// SP-02: Liefert die Liste aller PRs mit durchgerutschten Bugs.
  List<String> get durchgerutschtePrBugs =>
      UnmodifiableListView(_durchgerutschtePrBugs.toList());

  /// Zahl der offenen Bugs im aktuellen Zustand.
  int get openBugs => s.openBugs;

  /// SPS-04: Freischaltung "kein-altbug" — verhindert den ersten Alt-Bug zu Beginn.
  int altBugSchild = 0;

  /// CR-05 / SP-02 / SP-03: Beantwortet ein Code-Raetsel.
  /// Richtig gelöst senkt das Bug-Risiko des PR (verhindert Bug) und hebt
  /// die Qualität leicht. Falsch gelöst erhöht das Bug-Risiko (+1 Bug).
  /// Geld fließt nur indirekt (weniger Gewährleistung / Rückstellung).
  ///
  /// Rueckgabe: true = gebucht, false = schon beantwortet.
  bool beantworteRaetsel({
    required String raetselId,
    required int gewaehlt,
    required int richtig,
    required double bonus,
    required int tag,
    required String titel,
    int? anfrageTag,
    int sprintTage = 10,
  }) {
    if (_beantworteteRaetsel.contains(raetselId)) return false;
    _beantworteteRaetsel.add(raetselId);
    _erledigteReviewTage.add(anfrageTag ?? tag);
    // CR-07 / FIX-03: Die Antwort verschiebt die Schwierigkeits-Stufe.
    final sprintDauer = sprintTage > 0 ? sprintTage : 10;
    final sprint = (anfrageTag ?? tag) ~/ sprintDauer;
    final istKorrekt = gewaehlt == richtig;
    final reviewTag = anfrageTag ?? tag;

    _reviewAufzeichnungen.add(ReviewAufzeichnung(
      raetselId: raetselId,
      prTitel: titel,
      tag: reviewTag,
      richtig: istKorrekt,
    ));

    _raetselStufe.meldeAntwort(
      richtig: istKorrekt,
      sprint: sprint,
      alleThemenGesehen: CodeRaetselKatalog.alleThemenGesehen(
        stufe: _raetselStufe.stufe,
        beantwortet: _beantworteteRaetsel,
      ),
    );

    if (istKorrekt) {
      _geloesteRaetsel.add(raetselId);
      _verhindertePrBugs.add(titel);
      final hinweis =
          'Dein Review am Tag $reviewTag hat den Fehler in ‚$titel‘ gefunden – kein Rückruf.';
      _reviewFolgen.add(ReviewFolge(
        prTitel: titel,
        reviewTag: reviewTag,
        folgeTag: reviewTag,
        verhindert: true,
        text: hinweis,
      ));

      // SP-02: Hebt Qualität leicht an (Bug-Risiko wird über _verhindertePrBugs gesenkt)
      s.setzeFuerEngine(
        quality: min(100, s.quality + b.reviewQualitaetPlus),
      );

      if (b.reviewBargeldBonus && bonus > 0) {
        const formel = 'Bonus = Stufe x Basis (ein Viertel der Personalkosten)';
        _book(tag, 'Code-Review: $titel ($raetselId) gelöst', formel, bonus,
            LedgerArt.reviewBonus);
      } else {
        _book(
          tag,
          'Code-Review: $titel ($raetselId) bestanden',
          hinweis,
          0.0,
          LedgerArt.review,
        );
      }
    } else {
      // SP-02 / SP-03: Falsch gelöst -> Bug rutscht durch, erhöht Bug-Risiko
      _durchgerutschtePrBugs.add(titel);
      final hinweis =
          'Dieser Bug wäre im Review an Tag $reviewTag sichtbar gewesen.';
      _reviewFolgen.add(ReviewFolge(
        prTitel: titel,
        reviewTag: reviewTag,
        folgeTag: reviewTag,
        verhindert: false,
        text: hinweis,
      ));
      s.setzeFuerEngine(
        openBugs: s.openBugs + 1,
        quality: max(0, s.quality - 0.5),
      );
      _book(
        tag,
        'Code-Review: $titel ($raetselId) unvollständig',
        hinweis,
        0.0,
        LedgerArt.review,
      );
    }
    return true;
  }

  /// True, wenn dieses Raetsel bereits beantwortet wurde (CR-05).
  bool istRaetselBeantwortet(String raetselId) =>
      _beantworteteRaetsel.contains(raetselId);

  /// Die IDs der beantworteten Raetsel (fuer den Spielstand).
  List<String> get beantworteteRaetsel =>
      UnmodifiableListView(_beantworteteRaetsel.toList());

  /// FIX-01: Die Tage der bereits beantworteten Review-Anfragen.
  List<int> get erledigteReviewTage =>
      UnmodifiableListView(_erledigteReviewTage.toList());

  /// CR-10: Die IDs der RICHTIG geloesten Raetsel (fuer die Statistik).
  List<String> get geloesteRaetsel =>
      UnmodifiableListView(_geloesteRaetsel.toList());

  /// Setzt ein Raetsel als beantwortet — fuer die Rekonstruktion aus dem
  /// Spielstand (sonst koennte ein bereits beantwortetes Raetsel erneut
  /// angeboten werden).
  void markiereRaetselBeantwortet(String raetselId) =>
      _beantworteteRaetsel.add(raetselId);

  /// FIX-01: Setzt einen Review-Tag als erledigt — fuer die Spielstand-Rekonstruktion.
  void markiereReviewTagErledigt(int tag) => _erledigteReviewTage.add(tag);

  /// Setzt ein Raetsel als geloest — fuer die Statistik-Rekonstruktion (CR-10).
  void markiereRaetselGeloest(String raetselId) =>
      _geloesteRaetsel.add(raetselId);

  /// Alle getroffenen Entscheidungen (OptionsIds) — fuer Progressions-Score.
  List<String> get getroffeneEntscheidungen =>
      UnmodifiableListView(s.entscheidungen);

  /// Schliesst einen offenen Bug und bucht die Wirkung (SIM-02).
  ///
  /// Der Gegenpol zu [EventType.bugAged]: die Bug-Last sinkt, der Ruf
  /// steigt, und die Massnahme kostet Geld — "irgendwann muss es jemand
  /// bezahlen". [tag] ist der Buchungstag, [size] S/M/L des Bugs.
  void schliesseBug(int tag, String title, int size) {
    // OEK-11: Erst die Rueckstellung verbrauchen (falls eine offen ist), DANN
    // den Fix buchen — der Verbrauch bucht die Auszahlung, der Fix selbst
    // bleibt der reine Hinweis (Gewaehrleistung ohne Einnahme).
    _verbraucheRueckstellung(tag, title, size);
    _ereignisse.add(SimEvent(tag, EventType.bugFixed, title, size));
    s.setzeFuerEngine(
      openBugs: max(0, s.openBugs - 1),
      reputation: min(100, s.reputation + 2),
    );
    _book(tag, 'Bug behoben: $title', 'Reputation +2', size * 50.0,
        LedgerArt.bugBehoben);
  }

  /// Das REVIEW-GATE schliesst die Bugs eines Sprints.
  ///
  /// Ein echtes Team bearbeitet die im Sprint gemeldeten Bugs — im Review
  /// werden sie abgenommen. Die Last sinkt damit bei NORMALEM Arbeiten,
  /// ohne dass der Spieler bei jeder Einzelmeldung klicken muss. Das ist
  /// der Gegendruck zum Aufbau (siehe [bugAged]).
  ///
  /// Pro geschlossenem Bug entsteht eine Buchung [LedgerArt.bugBehoben]
  /// (dieselbe wie beim manuellen Fix — die Quelle ist dasselbe Ereignis).
  /// Rueckgabe: die Titel der geschlossenen Bugs.
  List<String> reviewSchliesstSprintBugs(int tag, Iterable<SimEvent> imSprint) {
    final geschlossen = <String>[];
    // Nur die TATSAECHLICH offenen: pro Titel zaehlt die Anzahl der
    // Meldungen gegen die Anzahl der Schliessungen. Wer schon zu ist,
    // wird nicht doppelt gebucht.
    final offen = _offeneBugTitel();
    for (final e in imSprint) {
      if (e.type != EventType.bugAged) continue;
      final n = offen[e.title] ?? 0;
      if (n <= 0) continue;
      offen[e.title] = n - 1;
      schliesseBug(tag, e.title, e.size);
      geschlossen.add(e.title);
    }
    return geschlossen;
  }

  /// Ein ALT-Bug, der einen Sprint ueberlebt hat, wird zwangsweise
  /// geschlossen — er kann nicht ewig liegen. Das kostet Geld (der
  /// teuerste Fix, weil er zu spaet kommt), senkt aber die Last.
  ///
  /// OEK-11 (Review 5): Bei der Meldung wurde der Aufwand bereits als
  /// RUECKSTELLUNG gebucht ([LedgerArt.altBug], Aufwand ohne Geldabfluss).
  /// Hier — beim tatsaechlichen spaeten Fix — wird sie VERBRAUCHT: genau ihr
  /// Betrag verlaesst als AUSZAHLUNG die Kasse ([LedgerArt.altBugZahlung],
  /// Geld ohne Erloes), die Rueckstellung faellt auf NULL. Der AUFPREIS des
  /// spaeten Fixes (der Fix kostet das Doppelte) ist GEWAEHRLEISTUNG
  /// ([LedgerArt.gewaehrleistung]) — ein echter Aufwand ohne neue Einnahme.
  /// Vorher lief der ganze Betrag ueber die Rueckstellung; die wurde dadurch
  /// NEGATIV und die Buchhaltung erzaehlte einen Aufwand, den es nicht gab.
  ///
  /// Rueckgabe: die Titel der eskalierten Bugs.
  List<String> eskaliereAlteBugs(int tag, int aelterTage) {
    final eskaliert = <String>[];
    final grenze = tag - aelterTage;
    final offen = _offeneBugTitel();
    // Snapshot: die Schleife haengt bugFixed-Events an _ereignisse an,
    // waehrend sie darueber laeuft — das waere eine concurrent modification.
    final gemeldet = [
      for (final e in _ereignisse)
        if (e.type == EventType.bugAged) e,
    ];
    // Reihenfolge = Melde-Reihenfolge: die aeltesten zuerst.
    for (final e in gemeldet) {
      if (e.day > grenze) continue;
      final n = offen[e.title] ?? 0;
      if (n <= 0) continue;
      offen[e.title] = n - 1;
      // OEK-11: Die gebildete Rueckstellung wird VERBRAUCHT (genau ihr
      // Betrag, Geld ohne zweiten Aufwand) — vor dem Verbuchen des Fixes.
      final rueckstellung = _verbraucheRueckstellung(tag, e.title, e.size);
      _ereignisse.add(SimEvent(tag, EventType.bugFixed, e.title, e.size));
      s.setzeFuerEngine(openBugs: max(0, s.openBugs - 1));
      // Der spaete Fix ist teurer als der fruehe (Faktor 2) und bringt
      // KEINEN Ruf-Gewinn — die Nachlaessigkeit war sichtbar. Der Aufpreis
      // ueber die Rueckstellung hinaus ist GEWAEHRLEISTUNG: ein echter
      // Aufwand MIT Geldabfluss, aber OHNE neue Einnahme (Fehler nach der
      // Abnahme). Er traegt den Erfolg, damit die Bilanz ausgeglichen bleibt.
      final aufpreis = b.schnellzugKosten(e.size * 360.0) - rueckstellung;
      if (aufpreis > 0) {
        _book(
          tag,
          'Alt-Bug eskaliert: ${e.title}',
          'Gewährleistung: später Fix kostet Aufpreis',
          -aufpreis,
          LedgerArt.gewaehrleistung,
        );
      }
      eskaliert.add(e.title);
    }
    return eskaliert;
  }

  /// Die Titel offener Bugs als MULTISET (Meldungen minus Schliessungen).
  ///
  /// Mehrere Bugs koennen denselben Titel tragen ("Neue Anforderung" kommt
  /// im Demo wiederholt vor). Deshalb zaehlt eine Map Titel -> offene
  /// Anzahl, KEIN Set: sonst wuerde das Schliessen eines Titels alle
  /// gleichnamigen Meldungen verschlucken.
  Map<String, int> _offeneBugTitel() {
    final offen = <String, int>{};
    for (final e in _ereignisse) {
      if (e.type == EventType.bugAged) {
        offen[e.title] = (offen[e.title] ?? 0) + 1;
      } else if (e.type == EventType.bugFixed) {
        final n = (offen[e.title] ?? 0) - 1;
        if (n <= 0) {
          offen.remove(e.title);
        } else {
          offen[e.title] = n;
        }
      }
    }
    return offen;
  }

  /// OEK-11 (Review 5): Ist fuer diesen Titel eine Rueckstellung OFFEN?
  ///
  /// Gemeldet (bugAged) minus verbraucht (bugFixed) — dieselbe Multiset-Logik
  /// wie [_offeneBugTitel]. Nur wenn eine Rueckstellung offen ist, darf ihre
  /// Auszahlung gebucht werden; ein Fix ohne Meldung kostet kein Geld.
  bool _rueckstellungOffen(String title) {
    var gemeldet = 0;
    var verbraucht = 0;
    for (final e in _ereignisse) {
      if (e.type == EventType.bugAged && e.title == title) gemeldet++;
      if (e.type == EventType.bugFixed && e.title == title) verbraucht++;
    }
    return gemeldet > verbraucht;
  }

  /// OEK-11 (Review 5): VERBRAUCHT die Rueckstellung eines Bugs bei der
  /// Behebung — genau ihr Betrag, als Auszahlung OHNE zweiten Aufwand
  /// ([LedgerArt.altBugZahlung]: Geld ohne Erfolg). Der Aufwand steht schon
  /// bei der Bildung ([LedgerArt.altBug]).
  ///
  /// Rueckgabe: der verbrauchte Betrag (0, wenn keine Rueckstellung offen ist).
  double _verbraucheRueckstellung(int tag, String title, int size) {
    if (!_rueckstellungOffen(title)) return 0;
    final betrag = b.schnellzugKosten(size * 180.0);
    _book(
      tag,
      'Rückstellung verbraucht: $title',
      'Rückstellung $size*180 wird bei der Behebung zahlbar',
      -betrag,
      LedgerArt.altBugZahlung,
    );
    return betrag;
  }

  void apply(SimEvent e) {
    // OEK-11: Die Rueckstellung wird vor dem Verbuchen des Fixes verbraucht —
    // sonst zaehlte der Fix schon als Verbrauch und die Auszahlung entfiele.
    if (e.type == EventType.bugFixed) {
      _verbraucheRueckstellung(e.day, e.title, e.size);
    }
    _ereignisse.add(e);
    // GF-02: Jedes Signal, das Git Flow beruehrt, wird als Ereignis in den
    // Verlauf gelegt — daraus baut `GitFlow.aus` den Versionsgraphen.
    final art = _gitFlowArtFuer(e.type);
    if (art != null) {
      s.ergaenzeRepoVerlauf(GitFlowEreignis(e.day, art, e.title, e.size));
    }
    switch (e.type) {
      case EventType.featureMerged:
        _merge(e.day, e.title, e.size);
        break;
      case EventType.bugFixed:
        s.setzeFuerEngine(
          openBugs: max(0, s.openBugs - 1),
          reputation: min(100, s.reputation + 2),
        );
        _book(e.day, 'Bug behoben: ${e.title}', 'Reputation +2', e.size * 50.0,
            LedgerArt.bugBehoben);
        break;
      case EventType.bugAged:
        if (altBugSchild > 0) {
          altBugSchild--;
          break;
        }
        // SP-02 / SP-03: Wenn der Bug für diesen PR im Review verhindert wurde, tritt er nicht auf!
        if (istPrBugVerhindert(e.title)) {
          final aufz = _reviewAufzeichnungen.lastWhere(
            (a) => a.prTitel == e.title && a.richtig,
            orElse: () => ReviewAufzeichnung(
              raetselId: '',
              prTitel: e.title,
              tag: e.day,
              richtig: true,
            ),
          );
          final hinweis =
              'Dein Review am Tag ${aufz.tag} hat den Fehler in ‚${e.title}‘ gefunden – kein Rückruf.';
          _book(
            e.day,
            'Bug verhindert: ${e.title}',
            hinweis,
            0.0,
            LedgerArt.review,
          );
          break;
        }
        final istDurchgerutscht = _durchgerutschtePrBugs.contains(e.title);
        final aufz = _reviewAufzeichnungen.lastWhere(
          (a) => a.prTitel == e.title && !a.richtig,
          orElse: () => ReviewAufzeichnung(
            raetselId: '',
            prTitel: e.title,
            tag: e.day,
            richtig: false,
          ),
        );
        final grund = istDurchgerutscht
            ? 'Dieser Bug wäre im Review an Tag ${aufz.tag} sichtbar gewesen.'
            : 'Rückstellung ${e.size}*180';
        s.setzeFuerEngine(openBugs: s.openBugs + 1);
        s.setzeFuerEngine(reputation: max(0, s.reputation - 1.5));
        _book(
          e.day,
          'Alt-Bug: ${e.title}',
          grund,
          -b.schnellzugKosten(e.size * 180.0),
          LedgerArt.altBug,
        );
        break;
      case EventType.reviewDone:
        s.setzeFuerEngine(reviews: s.reviews + 1);
        s.setzeFuerEngine(quality: min(100, s.quality + 0.8));
        _book(
            e.day, 'Review: ${e.title}', 'Qualität +0.8', 0, LedgerArt.review);
        break;
      case EventType.reverted:
        // SP-02 / SP-03: Wenn der Bug im Review verhindert wurde, entfällt auch ein Rückruf
        if (istPrBugVerhindert(e.title)) {
          final aufz = _reviewAufzeichnungen.lastWhere(
            (a) => a.prTitel == e.title && a.richtig,
            orElse: () => ReviewAufzeichnung(
              raetselId: '',
              prTitel: e.title,
              tag: e.day,
              richtig: true,
            ),
          );
          final hinweis =
              'Dein Review am Tag ${aufz.tag} hat den Fehler in ‚${e.title}‘ gefunden – kein Rückruf.';
          _book(
            e.day,
            'Rückruf verhindert: ${e.title}',
            hinweis,
            0.0,
            LedgerArt.review,
          );
          break;
        }
        s.setzeFuerEngine(reverted: s.reverted + 1);
        s.setzeFuerEngine(
          quality: max(0, s.quality - 3),
          reputation: max(0, s.reputation - 2),
        );
        _book(
          e.day,
          'Rückruf: ${e.title}',
          'Revert-Kosten',
          -(e.size * 350.0),
          LedgerArt.rueckruf,
        );
        break;
      case EventType.ciRed:
        s.setzeFuerEngine(ciGreen: false);
        _book(e.day, 'CI rot: ${e.title}', 'Blockierte Fertigung', -400,
            LedgerArt.ciRot);
        break;
      case EventType.release:
        // OEK-01/OEK-12 (Review 5): Das Release ist ein EREIGNIS (Szene,
        // Ticker, Ruf). Bezahlt wird der MEILENSTEIN — aber nur, wenn der
        // Kunde seither GELIEFERTE Leistung abnehmen konnte. Ohne Lieferung
        // gibt es kein Geld (Gate: „ohne gelieferte Story 0 EUR"). Der
        // fruehere pauschale „Launch-Bonus" ohne diese Bedingung war der
        // Kalender-Hebel, der aus dem Review entfernt werden musste.
        s.setzeFuerEngine(ciGreen: true);
        final meilenstein = 1200 + s.reputation * 15;
        s.setzeFuerEngine(reputation: min(100, s.reputation + 3));
        if (_lieferungenSeitMeilenstein > 0) {
          _book(
            e.day,
            'Meilenstein-Abnahme: ${e.title}',
            'Kundenabnahme von $_lieferungenSeitMeilenstein '
                '${_lieferungenSeitMeilenstein == 1 ? 'Lieferung' : 'Lieferungen'}',
            meilenstein,
            LedgerArt.abnahme,
          );
        }
        _lieferungenSeitMeilenstein = 0;
        break;
      case EventType.techDebt:
        final added = e.size * 4000.0;
        // OEK-05 (Review 5): Aufbau TECHNISCHER Schuld — reine Kennzahl.
        // Sie bewegt kein Geld, traegt keinen Zins und wirkt NICHT auf die
        // Insolvenz. Vorher lief sie als `debt` (Finanzschuld) und wurde
        // verzinzt; das war oekonomisch falsch.
        s.setzeFuerEngine(techDebt: s.techDebt + added);
        _book(
          e.day,
          'Tech-Debt: ${e.title}',
          'Technische Schuld +${added.toInt()} (Kennzahl)',
          0,
          LedgerArt.techDebt,
        );
        break;
      case EventType.refactoring:
        // OEK-05/OEK-12 (Review 5): Refactoring senkt die TECHNISCHE SCHULD
        // (Kennzahl) und hebt die Qualitaet. Es tilgt KEINE Finanzschuld und
        // erzeugt KEINEN Umsatz — der fruehere Geld-Erloes war ein falscher
        // Balancing-Hebel (Bugfix/Refactoring als Einnahmequelle).
        final tilgung = min(s.techDebt, e.size * 2000.0);
        s.setzeFuerEngine(techDebt: s.techDebt - tilgung);
        s.setzeFuerEngine(quality: min(100, s.quality + 0.5 * e.size));
        _book(
          e.day,
          'Refactoring: ${e.title}',
          'Tech-Debt -${tilgung.toStringAsFixed(0)} (size ${e.size}*2000)',
          0,
          LedgerArt.refactoring,
        );
        break;
      case EventType.securityAlarm:
        s.setzeFuerEngine(reputation: max(0, s.reputation - 1));
        _book(
          e.day,
          'Security-Alarm: ${e.title}',
          'Pflicht-Audit',
          -(e.size * 900.0),
          LedgerArt.security,
        );
        break;
      case EventType.bigOrder:
        // BALANCING-PASS 2026-10-02: Der Grossauftrag haengt jetzt AUCH am
        // Ruf ([grossauftragReputationsGewicht]): eine Firma mit gutem Namen
        // bekommt die lukrativen Auftraege (Ziel 2). Bei 0.0 altes Verhalten.
        final order = e.size *
            2500 *
            (0.5 + s.quality / 100) *
            (1 + b.grossauftragReputationsGewicht * (s.reputation / 100));
        s.setzeFuerEngine(reputation: min(100, s.reputation + 1));
        _book(
          e.day,
          'Grossauftrag: ${e.title}',
          'Sondereinnahme ${e.size}*2500*f_Q*f_R',
          order,
          LedgerArt.grossauftrag,
        );
        break;
    }
  }

  /// VER-03: Fuehrt eine Git-Flow-Aktion des Spielers aus.
  ///
  /// Haengt das passende [GitFlowEreignis] an den Verlauf — die eigentliche
  /// Wirkung (Graph, Version, Zweige) baut [GitFlow.aus] daraus. Die Kosten
  /// werden als kleine Team-Zeit-Buchung abgebildet; die Vorschau (UI) nennt
  /// dieselben Zahlen.
  ///
  /// Rueckgabe: true, wenn die Aktion erlaubt war und ausgefuehrt wurde.
  bool fuehreGitFlowAktion({
    required GitFlowAktion aktion,
    required int tag,
    required String titel,
  }) {
    final graph = GitFlow.aus(s.repoVerlauf.isEmpty
        ? GitFlow.ersatzVerlauf(merges: s.merged, reverted: s.reverted)
        : s.repoVerlauf);
    if (!GitFlow.aktionErlaubt(graph, aktion, reverted: s.reverted)) {
      return false;
    }
    final art = switch (aktion) {
      GitFlowAktion.releaseErstellen => GitFlowEreignisArt.releaseErstellt,
      GitFlowAktion.releaseAbschliessen => GitFlowEreignisArt.release,
      GitFlowAktion.hotfixStarten => GitFlowEreignisArt.revert,
      GitFlowAktion.hotfixAbschliessen => GitFlowEreignisArt.hotfix,
    };
    s.ergaenzeRepoVerlauf(GitFlowEreignis(tag, art, titel, 1));
    _book(tag, 'Git Flow: $titel', 'Git-Flow-Aktion (Teamzeit)',
        -b.schnellzugKosten(120.0), LedgerArt.entscheidung);
    return true;
  }

  /// VER-03: Die Vorschau-Wirkung einer Git-Flow-Aktion — dieselben Zahlen,
  /// die der Knopf vor dem Ausfuehren zeigt (Kosten, Zeit, Risiko).
  (double kosten, int tage, double risiko) gitFlowVorschau(
      GitFlowAktion aktion) {
    return switch (aktion) {
      GitFlowAktion.releaseErstellen => (b.schnellzugKosten(120.0), 1, 0.15),
      GitFlowAktion.releaseAbschliessen => (b.schnellzugKosten(180.0), 1, 0.25),
      GitFlowAktion.hotfixStarten => (b.schnellzugKosten(240.0), 2, 0.35),
      GitFlowAktion.hotfixAbschliessen => (b.schnellzugKosten(150.0), 1, 0.2),
    };
  }
}

/// GF-02: Ordnet einem Engine-Ereignis die passende Git-Flow-Aktion zu.
///
/// Nicht jedes Ereignis beruehrt Git Flow (z. B. Review, Bug-Aging) — die
/// liefern null und erscheinen nicht im Versionsgraphen. Die Abbildung folgt
/// der Tabelle in Abschnitt 6.
GitFlowEreignisArt? _gitFlowArtFuer(EventType t) {
  switch (t) {
    case EventType.featureMerged:
      return GitFlowEreignisArt.feature;
    case EventType.refactoring:
      return GitFlowEreignisArt.refactoring;
    case EventType.release:
      return GitFlowEreignisArt.release;
    case EventType.reverted:
      return GitFlowEreignisArt.revert;
    case EventType.ciRed:
      return GitFlowEreignisArt.ciRed;
    case EventType.bugFixed:
      return GitFlowEreignisArt.fix;
    default:
      return null;
  }
}

/// SP-03: Aufzeichnung eines im Spiel beantworteten Code-Reviews.
class ReviewAufzeichnung {
  final String raetselId;
  final String prTitel;
  final int tag;
  final bool richtig;

  const ReviewAufzeichnung({
    required this.raetselId,
    required this.prTitel,
    required this.tag,
    required this.richtig,
  });
}

/// SP-03: Eine sichtbare Folge eines Code-Reviews im Projektverlauf.
class ReviewFolge {
  final String prTitel;
  final int reviewTag;
  final int folgeTag;
  final bool verhindert;
  final String text;

  const ReviewFolge({
    required this.prTitel,
    required this.reviewTag,
    required this.folgeTag,
    required this.verhindert,
    required this.text,
  });
}
