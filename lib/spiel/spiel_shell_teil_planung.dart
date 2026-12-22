// TEC-06: Teil der Spiel-Shell (Bibliothek `spiel_shell.dart`).
//
// WARUM AUSGELAGERT: die Shell war ueber 3.600 Zeilen lang und damit
// unlesbar. Der Apparat bleibt EINE Klasse; ihr VERHALTEN steht in
// Erweiterungen dieser EINEN Bibliothek, damit alle privaten Felder
// geteilt bleiben. KEIN Verhalten geaendert, nur verschoben (Anker:
// test/widget/verhalten_anker_test.dart).
//
// Das Planning: Stories, Planning Poker, Review.
part of 'spiel_shell.dart';

extension on _SpielShellState {
  /// Haelt eine Zeremonie ab und bucht die Wirkung (SIM-02).
  void _zeremonieHalten(Zeremonie z) {
    _neuZeichnen(() {
      firma.engine.halteZeremonieAb(z);
    });
    _nachZugSichern();
  }

  /// Laesst eine Zeremonie aus. Kurzfristig gespart, mittelfristig teuer.
  void _zeremonieAuslassen(Zeremonie z) {
    _neuZeichnen(() {
      firma.engine.lasseZeremonieAus(z);
    });
    _nachZugSichern();
  }

  /// Zieht eine Story in den Sprint-Entwurf. Ohne Bedingungen: der Spieler
  /// DARF ohne Grundlage ziehen — die Ansicht sagt ihm vorher, was fehlt,
  /// und das Review bucht den Leerlauf. Verbieten waere Belehrung.
  void _storyZiehen(Anforderung a) {
    final s = _werkzeugSprint();
    if (s == null || _zyklus.fertig(s.nummer)) return;
    _neuZeichnen(() => _zyklus.setzeEntwurf(s.nummer, _sprintPlan.mitZug(a)));
  }

  /// Oeffnet das Planning Poker fuer eine Story. Das Ergebnis (die
  /// Konsens-Punkte) wird VOR dem Abschluss gemerkt und fliesst dann in
  /// die Punkte des Plans — nachvollziehbar, nicht daneben gestellt.
  void _pokerOeffnen(Anforderung a) {
    final s = _werkzeugSprint();
    if (s == null || _zyklus.fertig(s.nummer)) return;
    showDialog<void>(
      context: context,
      builder: (_) => PlanningPokerDialog(
        story: a,
        sprintNummer: s.nummer,
        onErgebnis: (id, punkte) =>
            _neuZeichnen(() => _pokerPunkte[id] = punkte),
      ),
    );
  }

  /// Legt eine Story zurueck in den Backlog. Ein etwaiges Poker-Ergebnis
  /// bleibt erhalten — wer die Story erneut zieht, muss nicht neu pokern.
  void _storyZuruecklegen(String id) {
    final s = _werkzeugSprint();
    if (s == null || _zyklus.fertig(s.nummer)) return;
    _neuZeichnen(() => _zyklus.setzeEntwurf(s.nummer, _sprintPlan.ohneZug(id)));
  }

  /// START-04: Uebernimmt den Vorschlag — der Sprint wird automatisch auf
  /// ~85 % der Kapazitaet gefuellt (deterministisch, [SprintPlan.vorschlag]).
  void _vorschlagUebernehmen() {
    final s = _werkzeugSprint();
    if (s == null || _zyklus.fertig(s.nummer)) return;
    _neuZeichnen(() => _zyklus.setzeEntwurf(s.nummer, _sprintPlan.vorschlag()));
  }

  /// Aendert Rang (Prioritaet) einer Anforderung um eine Stufe. Wirkt im
  /// Sprint UND im Product Backlog, weil sie den ganzen Entwurf adressiert.
  /// Kein Einfrieren: das geht jederzeit. Uebernommen wird der neue Plan
  /// in den Zyklus, damit die Aenderung den Stand ueberdauert.
  void _rangVerschieben(Anforderung a, bool hoch) {
    final s = _werkzeugSprint();
    if (s == null) return;
    _neuZeichnen(() {
      final neu = _zyklus.entwurf(s.nummer).mitRang(a.id, hoch: hoch);
      _zyklus.setzeEntwurf(s.nummer, neu);
    });
    _nachZugSichern();
  }

  /// Der Sprint, dessen Entwurf das Werkzeug bearbeitet — der laufende
  /// Sprint am heutigen Tag. Immer vorhanden (Rueckfall ueber [firma.sprint]),
  /// damit das Backlog auch ohne Sprint-Starttag pflegbar bleibt.
  Sprint? _werkzeugSprint() {
    if (_planungsSprint != null) return _planungsSprint;
    final laufend = firma.sprint(tag);
    if (laufend != null) return laufend;
    final alle = firma.scrum.sprints;
    if (alle.isEmpty) return null;
    return alle.firstWhere(
      (s) => s.nummer == _werkzeugSprintNummer,
      orElse: () => alle.first,
    );
  }

  /// Oeffnet den Dialog zum Bearbeiten einer Anforderung. Aenderbar sind
  /// Titel und Prioritaet — die Story Points haengen am gemessenen Churn
  /// und bleiben deshalb unangetastet. Die Aenderung wird sauber ueber das
  /// Modell ([Anforderung.kopie]) gebaut und in den Entwurf geschrieben.
  Future<void> _anforderungBearbeiten(Anforderung a) async {
    final s = _werkzeugSprint();
    if (s == null) return;
    final ergebnis = await _anforderungDialog(
      titel: 'Anforderung bearbeiten',
      anfangsTitel: a.titel,
      anfangsRang: a.rang,
      bestaetigenLabel: 'Speichern',
    );
    if (ergebnis == null || !mounted) return;
    _neuZeichnen(() {
      final neu = a.kopie(titel: ergebnis.titel, rang: ergebnis.rang);
      _zyklus.setzeEntwurf(
          s.nummer, _zyklus.entwurf(s.nummer).ersetzeImBacklog(neu));
    });
    _nachZugSichern();
  }

  /// Legt eine NEUE Anforderung im Product Backlog an. Sie ist sofort
  /// ziehbar — der Vorrat friert nie ein. Die ID ist stabil und aus dem
  /// Titel abgeleitet, damit Tests und Anzeige sie adressieren koennen.
  Future<void> _anforderungNeu() async {
    final s = _werkzeugSprint();
    if (s == null) return;
    final ergebnis = await _anforderungDialog(
      titel: 'Neue Anforderung',
      anfangsTitel: '',
      anfangsRang: Rang.soll,
      bestaetigenLabel: 'Anlegen',
    );
    if (ergebnis == null || !mounted) return;
    final id = _neueAnforderungId(ergebnis.titel);
    final neu = Anforderung(
      id: id,
      titel: ergebnis.titel,
      churn: 170, // neutrale Groesse: M -> 5 P, ohne gemessenen Diff.
      rang: ergebnis.rang,
    );
    _neuZeichnen(() {
      final plan = _zyklus.entwurf(s.nummer);
      _zyklus.setzeEntwurf(s.nummer, plan.mitBacklog([...plan.backlog, neu]));
    });
    _nachZugSichern();
  }

  /// Eine eindeutige ID aus dem Titel — der stabile Schluessel der neuen
  /// Anforderung. Kollidiert der Slug mit einer bestehenden ID, wird
  /// hochgezaehlt, damit keine Anforderung eine andere ueberdeckt.
  String _neueAnforderungId(String titel) {
    final basis = titel
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    final slug = basis.isEmpty ? 'anforderung' : basis;
    final plan = _sprintPlan;
    var id = slug;
    var i = 2;
    while (plan.backlog.any((a) => a.id == id)) {
      id = '$slug-$i';
      i++;
    }
    return id;
  }

  /// Der Bearbeiten-/Anlegen-Dialog: Titel (Textfeld) und Prioritaet
  /// (Auswahl). Beide Werte sind Pflicht; leere Titel werden abgelehnt.
  Future<_AnforderungEingabe?> _anforderungDialog({
    required String titel,
    required String anfangsTitel,
    required Rang anfangsRang,
    required String bestaetigenLabel,
  }) {
    final textCtl = TextEditingController(text: anfangsTitel);
    var rang = anfangsRang;
    return showDialog<_AnforderungEingabe>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: Text(titel),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                key: const Key('anforderung-titel-feld'),
                controller: textCtl,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Titel',
                  hintText: 'Was soll gebaut werden?',
                ),
                onChanged: (_) => setDialog(() {}),
              ),
              const SizedBox(height: 14),
              const Text('Priorität',
                  style: TextStyle(color: Colors.white70, fontSize: typoMikro)),
              const SizedBox(height: Abstaende.xs),
              Wrap(
                spacing: 6,
                children: [
                  for (final r in Rang.values)
                    // Welle 9 (AAA-VIS-08): ChoiceChip -> SpielChip.auswahl.
                    // WARUM JETZT MIGRIERT: Welle 5 liess den Material-
                    // ChoiceChip stehen (Auswahl-Semantik fehlte im Kit).
                    // [SpielChip.auswahl] traegt jetzt genau diese Semantik
                    // (ausgewaehlt/nicht, sichtbares Haekchen).
                    SpielChip.auswahl(
                      key: Key('anforderung-rang-${r.name}'),
                      beschriftung: r.bezeichnung,
                      ausgewaehlt: rang == r,
                      onTap: () => setDialog(() => rang = r),
                    ),
                ],
              ),
            ],
          ),
          actions: [
            // Welle 9 (AAA-VIS-08): migriert auf die KOMPAKTE Kit-Form
            // (enger actions-Slot; die kompakte Form erzwingt keine
            // Mindestbreite und kuerzt — 44-dp-Hoehe bleibt).
            SpielKnopf.kompakt(
              beschriftung: 'Abbrechen',
              rolle: KnopfRolle.sekundaer,
              onDruck: () => Navigator.of(ctx).pop(null),
            ),
            SpielKnopf.kompakt(
              key: const Key('anforderung-speichern'),
              beschriftung: bestaetigenLabel,
              onDruck: textCtl.text.trim().isEmpty
                  ? null
                  : () => Navigator.of(ctx).pop(
                        _AnforderungEingabe(textCtl.text.trim(), rang),
                      ),
            ),
          ],
        ),
      ),
    );
  }

  /// Schliesst das Planning des laufenden Sprints ab und BUCHT den Aufwand
  /// (SIM-02). Besprochen sind die Punkte des Entwurfs — auch die, die
  /// liegen blieben; das Lesen kostet schon Zeit. Gepokerte Stories gehen
  /// mit ihrem KONSENS-Wert in die Buchung ein, nicht mit dem Richtwert.
  void _planungAbschliessen() {
    final s = _werkzeugSprint();
    if (s == null) return;
    _neuZeichnen(() {
      firma.engine.buchePlanningAufwand(
        tag.clamp(1, 1 << 30),
        s.nummer,
        _gezogenePunkteMitPoker(),
      );
      _zyklus.markiereFertig(s.nummer);
      if (!_planungKarteOffen) {
        _zuZiel(Bereich.buero);
      }
      _planungKarteOffen = false;
      _planungWeggelegt = false;
      _planungVorEreignissen = false;
      if (_animationenAn) {
        _effektArt = PartikelArt.konfetti;
        _effektSeq++;
      }
    });
    // REIHENFOLGE (2026-10-03): Jetzt, nach dem Planning, duerfen die
    // aufgeschobenen Tagesereignisse vorruecken.
    _ereignisseNachPlanungNachessen();
    _nachZugSichern();
  }

  /// Die gezogenen Punkte MIT Poker-Ergebnissen. Fehlt ein Poker-Ergebnis
  /// fuer eine Story, gilt ihr Richtwert — so bleibt der bestehende Flow
  /// ohne Poker unveraendert.
  int _gezogenePunkteMitPoker() => _sprintPlan.gezogen.fold(
        0,
        (summe, a) => summe + (_pokerPunkte[a.id] ?? a.punkte),
      );

  /// Ueberspringt das Planning des laufenden Sprints — jederzeit, ohne
  /// Buchung und ohne Urteil. Der Sprint laeuft dann unveraendert, als
  /// waere an seinem Starttag nichts geplant worden. Der Zustand wird
  /// ausdruecklich als "uebersprungen" vermerkt (nicht nur "fertig"),
  /// damit das Review weiss, dass es ohne Plan laeuft.
  void _planungUeberspringen() {
    final s = _werkzeugSprint();
    if (s == null) return;
    _neuZeichnen(() {
      _zyklus.markiereUebersprungen(s.nummer);
      if (!_planungKarteOffen) {
        _zuZiel(Bereich.buero);
      }
      _planungKarteOffen = false;
      _planungWeggelegt = false;
      _planungVorEreignissen = false;
    });
    // REIHENFOLGE (2026-10-03): Auch ein uebersprungenes Planning gibt den
    // Weg fuer die Tagesereignisse frei.
    _ereignisseNachPlanungNachessen();
    _nachZugSichern();
  }

  /// Bucht das PLANUNGS-Review eines Sprints an seinem Review-Tag. Genau
  /// einmal je Sprint.
  ///
  /// Die Zeremonie selbst (Kosten, Qualitaet) laeuft ueber den Kalender;
  /// hier kommt die PLANUNGS-Bewertung dazu: Arbeit ohne Grundlage,
  /// Ueberstunden oder Ballast. Beides zusammen ist das Review.
  ///
  /// Der Review-Tag ist der Tag der REVIEW-Zeremonie des gerade
  /// abgeschlossenen Sprints (generalisierter _reviewTag-Fix).
  void _reviewBuchenWennFaellig(int t) {
    final s = _zyklus.sprintMitReviewtag(t);
    if (s == null) return; // heute keine Sprint-Review
    if (_zyklus.reviewGebucht(s.nummer)) return; // nur einmal buchen
    final plan = _zyklus.entwurf(s.nummer);

    // Ein UEBERSPRUNGENES Planning hat keinen Plan: es wurde nichts
    // gezogen. Das Review wird TROTZDEM gebucht — in einem echten
    // Projekt gibt es das Review auch ohne Plan. Es urteilt dann ehrlich
    // "kein Plan" statt faelschlich "Sprint im Rahmen: 0/32 P".
    final ohnePlan = _zyklus.uebersprungen(s.nummer);

    final urteil = firma.engine.bucheReviewErgebnis(t, plan);
    final schaetzUrteil = firma.engine.bucheSchaetzfehler(
      t,
      plan,
      xs: [for (final p in _belegPunkte) p.x],
      ys: [for (final p in _belegPunkte) p.y],
    );

    // Das Review ist ein GATE: jede gezogene Story bekommt fertig/nicht
    // fertig. Die Bug-Meldungen des Sprints kommen aus den EREIGNISSEN
    // (altBug = gemeldete, offene Bugs) — das Urteil bleibt nachpruefbar.
    final sprintBugs = [
      for (final e in firma.ereignisse)
        if (e.type == EventType.bugAged &&
            e.day >= s.startTag &&
            e.day <= s.endTag)
          e.title,
    ];
    final gate = firma.engine.beurteileSprint(plan, sprintBugs: sprintBugs);
    _zyklus.setzeUrteil(s.nummer, gate);

    // START-01: Planung erzeugt Umsatz — der Kunde nimmt fertig gelieferte
    // Stories ab und zahlt dafuer (Abnahme-Buchung). Vorher buchte das
    // Review nur Strafen; ein planender Spieler war damit schlechter dran
    // als ein passiver. Jetzt zahlt sich Lieferung aus.
    final erledigtNachGate = <String>{
      ..._zyklus.erledigt,
      for (final su in gate.storyUrteile)
        if (su.fertig) su.story.id,
    };
    firma.engine.bucheSprintAbnahme(
      t,
      s.nummer,
      gate.fertigePunkte,
      erledigt: erledigtNachGate,
    );
    firma.engine.bucheBestandsErtrag(
      t,
      s.nummer,
      sprintTage: firma.sprintLaenge,
      erledigt: erledigtNachGate,
    );

    // DAS REVIEW SCHLIESST DIE BUGS DES SPRINTS (Gegendruck zum Aufbau).
    // Ein echtes Team bearbeitet die im Sprint gemeldeten Meldungen — im
    // Review werden sie abgenommen. Ohne das waechst die Bug-Last monoton:
    // Aufbau (jeder Sprint ein Bug) > Abbau (seltene Entscheidungen).
    final imSprintGemeldet = [
      for (final e in firma.ereignisse)
        if (e.type == EventType.bugAged &&
            e.day >= s.startTag &&
            e.day <= s.endTag)
          e,
    ];
    final geschlossen =
        firma.engine.reviewSchliesstSprintBugs(t, imSprintGemeldet);
    // Die Rueckgaben werden unten fuer die Review-Protokollzeile gebraucht.

    // Ein Bug, der einen ganzen Sprint UEBERLEBT hat, kann nicht ewig
    // liegen. Er wird zwangsweise geschlossen — teuer, aber er verschwindet.
    // Die Frist ist genau ein Sprint: wer einen Bug einen Sprint lang
    // aussitzt, zahlt ihn im naechsten Review doppelt.
    final eskaliert = firma.engine.eskaliereAlteBugs(t, firma.sprintLaenge);

    // Unfertige Stories wandern zurueck ins Product Backlog und sind im
    // naechsten Sprint erneut ziehbar; fertig abgenommene nicht mehr.
    // Danach bekommt JEDER noch offene Sprint den neuen Backlog.
    _zyklus.verbucheReviewErgebnis(s.nummer, gate);
    for (final sp in firma.scrum.sprints) {
      if (sp.nummer != s.nummer) _zyklus.aktualisiereBacklog(sp.nummer);
    }

    final protokoll = gate.protokoll.join('\n');
    final kunde = 'Kunde: ${gate.kundenfeedback}';
    // Was das Review an der Bug-Last getan hat — ehrlich und nachpruefbar.
    final bugZeile = geschlossen.isEmpty && eskaliert.isEmpty
        ? null
        : 'Bugs im Review geschlossen: ${geschlossen.length}'
            '${eskaliert.isEmpty ? '' : ', '
                'davon eskaliert (zu lange offen): ${eskaliert.length}'}.';
    final teile = <String>[
      // Ohne Plan ist das ehrliche Urteil vorangestellt: es wurde nichts
      // gezogen, nichts abgenommen. Der Protokoll-Zusatz von
      // bucheReviewErgebnis ("Sprint im Rahmen: 0/32 P") waere hier
      // irrefuehrend und wird ersetzt.
      if (ohnePlan)
        'Kein Plan: keine Stories gezogen, nichts abgenommen ($urteil).'
      else
        urteil,
      if (schaetzUrteil.isNotEmpty) schaetzUrteil,
      if (bugZeile != null) bugZeile,
      protokoll,
      kunde,
      // GP-RET-02: Der Teaser auf den naechsten Sprint — was kommt danach.
      _zyklus.teaser(s.nummer),
    ];
    _zyklus.setzeErgebnis(
        s.nummer, teile.where((z) => z.isNotEmpty).join('\n'));
    _zyklus.markiereReviewGebucht(s.nummer);
    // AAA-AUD-02: Das Sprint-Ende ist ein echtes Spielereignis. Ein
    // bestandenes Review tickt ([HaptikMuster.takt]); ein gerissenes Gate
    // ist ein Einschnitt ([HaptikMuster.zaeesur]). Das Urteil stammt aus
    // dem deterministischen Gate (kein Random, kein Datum): das Gate ist
    // bestanden, wenn keine Story offen blieb.
    _feedback.haptik(
      gate.offeneStories.isEmpty ? HaptikMuster.takt : HaptikMuster.zaeesur,
    );

    // Die Erfahrung waechst am Review, nicht im Planning: erst wenn der
    // Sprint vorbei ist, weiss man, ob die Schaetzung gestimmt hat. Ab
    // hier kann der Graph beim naechsten Planning ein Intervall zeigen.
    //
    // OHNE gezogene Stories bleibt der Beleg UNVERAENDERT: ein
    // uebersprungenes Planning erzeugt keine Erfahrung. Kein kuenstliches
    // Wachstum — nur wenn wirklich Stories gezogen wurden (plan.gezogen
    // ist nicht leer), waechst der Beleg.
    _zyklus.uebernimmErfahrung(s.nummer, plan.gezogen);
  }

  /// #114: Am Projektende oeffnet sich der Abschluss-Report. Er wird aus
  /// der Firma gebaut (derselbe Spielstand wie das Hauptbuch) und NUR
  /// einmal erzeugt. Danach ist der Knopf nicht mehr wirkungslos.
  void _abschlussWennFertig() {
    // SE-01/SE-02: Die harte Spielende-Garantie. Sie entscheidet GANZHEITLICH,
    // was gilt — statt der vorher verstreuten Einzelbedingungen:
    //   1. Tag >= geplante Periode x 1,5 (+ je Rettung 10) -> Abschluss.
    //   2. Insolvent + Rettung frei -> Rettungswahl.
    //   3. Insolvent + keine Rettung mehr -> Abschluss (ehrliche Niederlage).
    final zustand = SpielEnde(
      geplanteTage: _geplanteProjektTage,
      tag: tag,
      insolvent: firma.engine.s.insolvent,
      rettungenGehabt: _rettungenGehabt,
      abschlussBereits: _abschluss != null,
    );
    final status = (zustand.status == EndeStatus.weiter &&
            _abschluss == null &&
            tag >= projektTage)
        ? EndeStatus.abschluss
        : zustand.status;
    switch (status) {
      case EndeStatus.abschluss:
        _abschluss = AbschlussReport.aus(firma, gespielteTage: tag);
        if (widget.metaSpeicher != null) {
          final sterne = Sterne.ausReport(
            imPlus: _abschluss!.imPlus,
            insolvent: firma.engine.s.insolvent,
            ohneVerzug: _abschluss!.verzugTage <= 0,
            qualitaet: _abschluss!.endQualitaet,
          );
          final punkte = MetaLoop.punkteFuerAbschluss(
            sterne: sterne.anzahl,
            imPlus: _abschluss!.imPlus,
            insolvent: firma.engine.s.insolvent,
          );
          MetaLoop(widget.metaSpeicher!).gutschreiben(punkte);
        }
        _zuModal(Modal.abschluss);
        _beendet = true;
        // UI-09: Die Sterne-Feier — der freundlichste Ausloeser.
        _feedback.sterneFeier();
        // SE-03: Der Abschluss haelt ALLES an — auch einen laufenden Takt.
        _haltAllesAn();
        break;
      case EndeStatus.rettung:
        if (!_insolvenzOffen) {
          _zuModal(Modal.insolvenz);
          // UI-09: Die Insolvenz steht an — harter Ton/Haptik.
          _feedback.insolvenz();
          // SE-03/SE-04: Insolvenz haelt den Takt an und sperrt andere
          // Dialoge — genau wie eine Entscheidung.
          _haltAllesAn();
        }
        break;
      case EndeStatus.weiter:
        break;
    }
  }
}
