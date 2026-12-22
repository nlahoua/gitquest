// TEC-06: Teil der Spiel-Shell (Bibliothek `spiel_shell.dart`).
//
// WARUM AUSGELAGERT: die Shell war ueber 3.600 Zeilen lang und damit
// unlesbar. Der Apparat bleibt EINE Klasse; ihr VERHALTEN steht in
// Erweiterungen dieser EINEN Bibliothek, damit alle privaten Felder
// geteilt bleiben. KEIN Verhalten geaendert, nur verschoben (Anker:
// test/widget/verhalten_anker_test.dart).
//
// Insolvenz-Rettung, Scope-Kuerzung und Team-Regeln.
part of 'spiel_shell.dart';

extension on _SpielShellState {
  /// SE-03: Haelt Auto-Takt, "bis naechstes Ereignis" und "bis naechste
  /// Entscheidung" an, damit kein Automatismus ueber das Ende hinauslaeuft.
  void _haltAllesAn() {
    _takt.pauseAuto(
      _insolvenzOffen ? 'Insolvenz' : 'Projektende erreicht',
    );
    _taktPuls?.cancel();
    _taktPuls = null;
  }

  /// SE-01: Die GEPLANTE Projektperiode. `widget.konfig.projektTage` bleibt
  /// ueber die ganze Partie konstant — die gewachsene Periode steht in
  /// `firma.engine.s.projektTage` bzw. `projektTage`.
  int get _geplanteProjektTage => widget.konfig.projektTage;

  /// GP-LOOP-05: Die Rettungswahl bei Insolvenz. Der Spieler waehlt:
  /// Brueckenkredit (Zinsen), Scope kuerzen (Tage) oder schliessen (Ende).
  /// Der Report kommt erst NACH der Wahl — bei „schliessen" sofort.
  Future<void> _insolvenzRettung() async {
    if (_kartenDialogOffen) return;
    _kartenDialogOffen = true;
    try {
      // UI-03: Die Rettung erscheint als eingeflogene Karte (Piktogramm
      // "Insolvenz"), KEIN AlertDialog. Die Wahlwerte bleiben identisch
      // ('kredit'/'scope'/'schliessen'). Zusaetzlich bleiben echte Buttons
      // erreichbar (Tests/Accessibility).
      final wahl = await ereignisKarteZeigen<String>(
        context: context,
        karte: EreignisKarte(
          thema: 'insolvenz',
          titel: 'Insolvenz',
          text: 'Das Eigenkapital ist aufgebraucht. Das Projekt endet hier — '
              'es sei denn, du rettest die Firma:',
          optionen: [
            EreignisOption(
              optionKey: const Key('rettung-kredit'),
              titel: 'Brückenkredit aufnehmen',
              handel:
                  'Ein Kredit deckt die Lücke — er kostet Zinsen und drückt '
                  'die Qualität später.',
              chips: [
                WirkungChip(
                  icon: Icons.euro,
                  text: '+${formatGeld(_rettungsKreditBetrag)}',
                  richtung: 1,
                ),
                const WirkungChip(
                  icon: Icons.trending_down,
                  text: '+Zinsen',
                  richtung: -1,
                ),
              ],
              onTap: () => Navigator.of(context).pop('kredit'),
            ),
            EreignisOption(
              optionKey: const Key('rettung-scope'),
              titel: 'Scope kürzen',
              handel: 'Weniger Umfang: das Projekt verlängert sich, aber die '
                  'Firma bleibt ohne neue Schulden.',
              chips: [
                WirkungChip(
                  icon: Icons.schedule,
                  text: '+$_rettungsScopeTage Tage',
                  richtung: -1,
                ),
              ],
              onTap: () => Navigator.of(context).pop('scope'),
            ),
            EreignisOption(
              optionKey: const Key('rettung-schliessen'),
              titel: 'Firma schließen',
              handel: 'Das Projekt endet mit dem Abschlussbericht.',
              chips: const [
                WirkungChip(
                  icon: Icons.stop_circle_outlined,
                  text: 'Projektende',
                  richtung: -1,
                ),
              ],
              onTap: () => Navigator.of(context).pop('schliessen'),
            ),
          ],
          // GP-LOOP-05: Auch als echte Buttons erreichbar — damit die
          // Auswahl generisch (Tests, Accessibility) bedienbar bleibt, ohne
          // von den Karten abzuhängen.
          zusatz: Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              // Welle 9 (AAA-VIS-08): migriert auf die KOMPAKTE Kit-Form.
              // WARUM: enger Wrap-Slot; die kompakte Form erzwingt keine
              // Mindestbreite und kuerzt (44-dp-Tippziel bleibt).
              SpielKnopf.kompakt(
                key: const Key('rettung-schliessen-btn'),
                beschriftung: 'Firma schließen',
                rolle: KnopfRolle.gefahr,
                onDruck: () => Navigator.of(context).pop('schliessen'),
              ),
              SpielKnopf.kompakt(
                key: const Key('rettung-scope-btn'),
                beschriftung: 'Scope kürzen',
                rolle: KnopfRolle.sekundaer,
                onDruck: () => Navigator.of(context).pop('scope'),
              ),
              SpielKnopf.kompakt(
                key: const Key('rettung-kredit-btn'),
                beschriftung: 'Brückenkredit',
                onDruck: () => Navigator.of(context).pop('kredit'),
              ),
            ],
          ),
        ),
      );
      if (!mounted) return;
      _neuZeichnen(() {
        switch (wahl) {
          case 'kredit':
            // SE-02: Genau EINMAL buchen (vorher doppelte Gutschrift durch
            // setzeFuerEngine + buche() und falsche Art LedgerArt.zins).
            // LedgerArt.entscheidung hebt Kasse UND Eigenkapital synchron,
            // sodass die Bilanz ausgeglichen bleibt (Aktiva == Passiva) und
            // Geldfluss keine falschen "Zinsen" als Zufluss zeigt.
            firma.engine.buche(
              tag,
              'Brückenkredit (Beteiligung)',
              'Rettung bei Insolvenz — Investor steigt gegen Anteile ein',
              _rettungsKreditBetrag,
              LedgerArt.entscheidung,
            );
            firma.engine.s.setzeFuerEngine(
              quality: (firma.engine.s.quality - 3).clamp(0, 100),
            );
            _rettungVerbrauchen();
            _zuModal(Modal.keine);
            break;
          case 'scope':
            // SD-08: „Scope kuerzen" kuerzt WIRKLICH Umfang — es streicht die
            // am niedrigsten priorisierten OFFENEN Stories aus dem Backlog.
            //
            // WARUM DAS EHRLICHER IST ALS „+10 Tage":
            //   Die alte Fassung senkte nur `releaseVerzug` um 10 und buchte
            //   0 EUR — weder Umfang noch Kosten aenderten sich. Jetzt faellt
            //   echte Arbeit weg: (1) der Verzug sinkt, (2) aus dem kleineren
            //   Umfang folgt ein DAUERHAFTER Fixkosten-Nachlass (weniger offene
            //   Arbeit, schlankerer Betrieb), der jeden Tag in `closeDay`
            //   abgezogen wird, und (3) die Wirkung wird als echter Betrag im
            //   Hauptbuch gebucht.
            final kuerzung = _scopeKuerzen(tag);
            // Der freigesetzte Puffer (siehe [_scopePuffer]) deckt die Luecke
            // und stellt die Zahlungsfaehigkeit fuer >= 5 Tage her.
            final puffer = _scopePuffer(tag, kuerzung);
            // KALIBRIERUNG 2026-10-15 (Welle 39): Die Buchungsart entscheidet
            // ueber die KASSE (OEK-03, Wirkungstabelle). `LedgerArt.verzug` ist
            // seit Welle 2 ein reiner HINWEIS — der freigesetzte Puffer kam
            // damit nie in der Kasse an und die SD-08-Zusage (>= 5 Tage
            // zahlungsfaehig) war gebrochen. Die Rettung ist eine
            // Spieler-ENTSCHEIDUNG mit Geldfolge; sie bucht darum als
            // [LedgerArt.entscheidung] (Kasse UND Erfolg) — so bleibt die
            // Bilanz ausgeglichen (Aktiva wie Passiva wachsen im gleichen
            // Schritt) und der Puffer ist echtes Geld.
            firma.engine.buche(
              tag,
              'Scope gekürzt',
              '${kuerzung.gestrichen} Punkte gestrichen '
                  '(${kuerzung.stehendeIds.length} Stories) — '
                  'Fixkosten −${kuerzung.nachlass.toStringAsFixed(0)} EUR/Tag, '
                  'Verzug −${kuerzung.verzugTage} Tage, '
                  'frei geworden ${puffer.toStringAsFixed(0)} EUR',
              puffer,
              LedgerArt.entscheidung,
            );
            _rettungVerbrauchen();
            _zuModal(Modal.keine);
            break;
          default:
            // Schliessen: das Projekt endet sofort mit Report.
            _rettungVerbrauchen();
            _zuModal(Modal.keine);
            _abschluss = AbschlussReport.aus(firma, gespielteTage: tag);
            _zuModal(Modal.abschluss);
            _beendet = true;
            break;
        }
      });
      // SE-05: Nach JEDER Rettungswahl das Projektende erneut pruefen — eine
      // Rettung kann das Ende aufschieben, aber nie verhindern.
      _abschlussWennFertig();
    } finally {
      _kartenDialogOffen = false;
    }
  }

  /// SE-02: Eine gewaehrte Rettung wird verbucht. Die harte Spielende-Grenze
  /// waechst dadurch einmalig um [SpielEnde.rettungsTage].
  void _rettungVerbrauchen() {
    _rettungenGehabt++;
  }

  /// GP-LOOP-05: Der Betrag des Brueckenkredits — deckt die Luecke plus Puffer.
  double get _rettungsKreditBetrag {
    final luecke = -firma.engine.s.eigenkapital;
    return (luecke < 1000 ? 1000 : luecke) + 2000;
  }

  /// GP-LOOP-05: Wie viele Tage das Kürzen des Scopes kostet.
  int get _rettungsScopeTage => 10;

  /// SD-08: Fuehrt die echte Scope-Kuerzung durch und liefert das Ergebnis.
  ///
  /// Vorgehen (deterministisch, SIM-01):
  ///   1. Die NIEDRIGST priorisierten OFFENEN Stories werden gestrichen —
  ///      Rang aufsteigend (spaeter -> kann -> soll), Ballast zuerst. Schon
  ///      erledigte Stories (aus dem Planungszyklus) bleiben aussen vor.
  ///      Der Umfang wird auf [_rettungsScopePunkte] Punkte begrenzt, damit
  ///      die Kuerzung eine klare, nachpruefbare Groesse hat.
  ///   2. Der Verzug sinkt um [kuerzungTage] — aber NIE unter 0 (Clamp).
  ///   3. Der dauerhafte Fixkosten-Nachlass waechst um einen sichtbaren
  ///      Betrag je gestrichenem Punkt (der Anteil der Fixkosten, der an
  ///      diesem Umfang haengt). Er wird als echtes Geld im Hauptbuch gebucht.
  _ScopeKuerzung _scopeKuerzen(int tag) {
    final art = widget.konfig.projektart;
    final quelle = _zyklus.backlogFuer(_werkzeugSprintNummer);
    final offen = <Anforderung>[
      for (final a in quelle)
        if (!_zyklus.erledigt.contains(a.id)) a,
    ];
    final nichtFundament = [
      for (final a in offen)
        if (!a.istFundament) a,
    ];

    // Niedrigste Prioritaet zuerst: Rangstufe absteigend (3 = spaeter zuerst),
    // bei gleicher Stufe Ballast vor Wert, dann stabil nach id. Nur
    // Nicht-Fundamente streichen, damit keine Abhaengigkeiten blockieren.
    final sortiert = [...(nichtFundament.isNotEmpty ? nichtFundament : offen)]
      ..sort((a, b) {
        final rang = b.rang.stufe.compareTo(a.rang.stufe);
        if (rang != 0) return rang;
        if (a.istBallast != b.istBallast) return a.istBallast ? -1 : 1;
        return a.id.compareTo(b.id);
      });

    // So viele niedrigste Stories streichen, bis das Punktziel erreicht ist
    // (mindestens eine).
    final gestrichen = <Anforderung>[];
    var punkte = 0;
    for (final a in sortiert) {
      if (punkte >= _rettungsScopePunkte) break;
      gestrichen.add(a);
      punkte += a.punkte;
    }

    // Gestrichene Stories im Zyklus austragen und alle bekannten/geplanten
    // Sprints aktualisieren (auch laufende Sprints mit gebuchtem Review),
    // damit die Reduktion im Product Backlog sofort sichtbar ist.
    for (final a in gestrichen) {
      _zyklus.setzeErledigt(a.id);
    }
    final sprintNummern = <int>{
      ..._zyklus.bekannteSprints,
      for (final sp in firma.scrum.sprints) sp.nummer,
    };
    for (final nr in sprintNummern) {
      _zyklus.aktualisiereBacklog(nr);
    }

    // Verzug sinkt, aber nie unter 0 (Clamp): weniger Umfang, frueher fertig.
    final verzugVorher = firma.engine.s.releaseVerzug;
    final verzugNeu = (verzugVorher - _rettungsScopeTage).clamp(0, 999999);
    firma.engine.s.setzeFuerEngine(releaseVerzug: verzugNeu);

    // Dauerhafter Fixkosten-Nachlass: der gestrichene Umfang verkleinert den
    // Betrieb. Die Basis ist der Anteil der TAGESFIXKOSTEN, der auf einen
    // Punkt entfaellt — gemessen am GANZEN Backlog. Damit ist der Nachlass
    // keine erfundene Zahl, sondern leitet sich aus dem echten Kostensatz ab.
    final gesamtPunkte = BacklogQuelle.gesamtPunkte(art);
    final grundFixkosten =
        firma.engine.b.fixkostenBei(firma.engine.s.reputation) *
            (firma.engine.projektart?.fixkostenFaktor ?? 1.0);
    final proPunkt = gesamtPunkte > 0 ? grundFixkosten / gesamtPunkte : 0.0;
    final nachlass = (punkte * proPunkt).clamp(0.0, grundFixkosten);
    firma.engine.s
        .setzeFixkostenNachlass(firma.engine.s.fixkostenNachlass + nachlass);

    return _ScopeKuerzung(
      stehendeIds: [for (final a in gestrichen) a.id],
      gestrichen: punkte,
      nachlass: nachlass,
      verzugTage: verzugVorher - verzugNeu,
    );
  }

  /// SD-08: Wie viel Geld die Scope-Kuerzung dem Projekt zurueckgibt.
  ///
  /// Gestrichene Arbeit ist nicht nur weniger Arbeit — sie gibt auch das
  /// zurueck, was fuer sie schon eingeplant war. Konkret: die Fixkosten, die
  /// auf den GESTRICHENEN Umfang noch entfallen waeren, bis das Projekt endet.
  /// Zusammen mit dem dauerhaft gesenkten Tagesblock ist die Firma nach der
  /// Rettung fuer mindestens `_rettungsScopePufferTage` Tage zahlungsfaehig.
  ///
  /// WARUM DAS EHRLICH IST:
  ///   Wer Umfang streicht, gibt das dafuer gebundene Budget frei — kein
  ///   geschenktes Geld, sondern die Kehrseite der gestrichenen Arbeit. Die
  ///   Hoehe leitet sich aus dem ECHTEN Fixkostensatz und der Restlaufzeit ab.
  double _scopePuffer(int tag, _ScopeKuerzung kuerzung) {
    final brutto = firma.engine.b.fixkostenBei(firma.engine.s.reputation) *
        (firma.engine.projektart?.fixkostenFaktor ?? 1.0);
    final netto = (brutto - kuerzung.nachlass).clamp(0.0, brutto);
    final restTage = firma.tageBisReleaseVon(tag);
    // Der Puffer ist bewusst an die Restlaufzeit gekoppelt: ein langlaufendes
    // Projekt gibt beim Kuerzen mehr frei als eines kurz vor dem Release.
    final tage = restTage > _rettungsScopePufferTage
        ? restTage
        : _rettungsScopePufferTage;
    return (netto * tage).clamp(0.0, brutto * 60);
  }

  /// SD-08: So viele Tage muss die Firma nach der Scope-Kuerzung mindestens
  /// zahlungsfaehig bleiben (Abnahmekriterium aus SE-02).
  int get _rettungsScopePufferTage => 5;

  /// SD-01: Verbindet die Team-Regeln mit der Engine.
  ///
  /// Der Rueckruf liefert `closeDay` die TAGESWIRKUNG der aktuell geltenden
  /// Regeln. Damit wirken Merge/Bug/Review taeglich auf den Tagesausgang
  /// (Kapital, Qualitaet, Ruf, Bugs, Debt) — deterministisch (SIM-01).
  ///
  /// BESTANDSSCHUTZ (wie bei Rollen/KI): Solange der Spieler die Regeln NICHT
  /// angefasst hat ([_teamRegelnAktiv] == false), schliesst der Tag bitgleich
  /// wie vorher. Erst eine bewusste Aenderung schaltet die Wirkung scharf.
  /// So bleiben die gemessenen Balancing-Groessen und alle Bestandstests
  /// gueltig, waehrend die Regeln fuer den SPIELER wirklich wirken.
  void _verdrahteTeamRegeln() {
    firma.engine.teamRegelnWirkung = (day) {
      if (!_teamRegelnAktiv) return null;
      final regeln = firma.teamRegeln;
      final hatMerge = _hatMergeAm(day);
      final w = regeln.tagesWirkung(hatMerge: hatMerge);
      final hatWirkung = w.kapital != 0 ||
          w.qualitaet != 0 ||
          w.reputation != 0 ||
          w.bugs != 0 ||
          w.techDebt != 0;
      if (!hatWirkung) return null;
      // Erklaerformel: die wirkenden Regel-Titel, damit das Hauptbuch zeigt,
      // WELCHE Haltung den Tag bewegt hat (nachvollziehbar, #87).
      final titel = [
        for (final r in regeln.wirkendeRegelnHeute(hatMerge: hatMerge)) r.titel,
      ].join(', ');
      return TeamTagesWirkung(
        kapital: w.kapital,
        qualitaet: w.qualitaet,
        reputation: w.reputation,
        bugs: w.bugs,
        techDebt: w.techDebt,
        formel: 'Haltung: $titel',
      );
    };
  }

  /// SD-01: Stand an einem Tag ein Merge an? Die Merge-Regel wirkt nur dann
  /// — sonst wartet sie auf den naechsten PR (siehe TeamRegelsatz). Die
  /// Quelle ist dasselbe Repo-Signal wie der Spielverlauf (keine zweite
  /// Wahrheit).
  bool _hatMergeAm(int day) {
    for (final sig in demoTag(day, projektTage: projektTage)) {
      if (sig.art == RepoSignalArt.prMerged) return true;
    }
    return false;
  }

  /// SD-01: Schaltet eine Team-Regel um. Sie gilt AB DEM NAECHSTEN TAG —
  /// die Umstellung selbst wird nicht sofort gebucht, sondern wirkt in
  /// `closeDay` des naechsten Tages (eine Regel ist eine Haltung, kein Zug).
  void _teamRegelUmschalten(Regelart art) {
    _neuZeichnen(() {
      final alt = firma.teamRegeln.haltung(art);
      final neu = alt == RegelHaltung.gruendlich
          ? RegelHaltung.schnell
          : RegelHaltung.gruendlich;
      firma.teamRegeln.setze(art, neu);
      // Ab der ersten bewussten Aenderung wirken die Regeln taeglich.
      _teamRegelnAktiv = true;
    });
    _nachZugSichern();
  }

  /// SD-08: Wie viele Punkte die Scope-Kuerzung hoechstens streicht. Bewusst
  /// ein klarer, nachpruefbarer Wert (kein Zufall, SIM-01).
  int get _rettungsScopePunkte => 13;
}
