// Startauswahl: Der Nutzer darf waehlen — oder in einem Klick starten.
// Anforderung: Schnellspieler bekommen Defaults, niemand muss waehlen.
import 'package:flutter/material.dart';
import '../core/geschaeftsmodell.dart';
import '../core/kampagne.dart';
import '../core/lehrplan.dart';
import '../core/perspektive.dart';
import '../core/progression.dart';
import '../core/projektart.dart';
import '../core/prozess.dart';
import '../core/sterne.dart';
import '../core/szenario.dart';
import '../core/team.dart';
import '../core/teamwahl.dart';
import 'kampagne_skin.dart';
import 'teamwahl_skin.dart';
import 'marke.dart';
import '../ui/komponenten/komponenten.dart';
import '../ui/tokens/tokens.dart';

part 'start_auswahl_teil_kette.dart';

/// #102: Modus als Enum statt String — Tippfehler fallen beim Kompilieren auf.
///
/// 'tutorial' ist eine eigene Startoption: das gefuehrte Tutorial zeigt das
/// Vorgehen und erklaert die Elemente. Der frueher eingebaute
/// "Tutorial-Sprint-1"-Sonderfall im Normalspiel entfaellt; alle Sprints
/// laufen im Normalspiel gleich.
enum StartModus { schnell, eigen, tutorial, gefuehrt }

class StartAuswahl extends StatefulWidget {
  final void Function(SpielKonfiguration) onStart;

  /// Gibt es einen gespeicherten Spielstand? Dann bietet die Auswahl
  /// "Fortsetzen" an — der Spieler muss nicht neu starten.
  final bool hatSpielstand;

  /// Wird gerufen, wenn der Spieler "Fortsetzen" waehlt. Null, wenn es
  /// nichts fortzusetzen gibt.
  final VoidCallback? onFortsetzen;

  /// SD-07: Kampagne und Rekorde. Sind sie gesetzt, zeigt die Auswahl die
  /// KAMPAGNEN-KARTE (Szenarien als Weg, Sterne schalten frei) ueber dem
  /// Szenario-Streifen. Beide sind optional — ohne sie bleibt die Auswahl
  /// wie bisher (das haelt bestehende Tests und Aufrufer unveraendert).
  final Kampagne? kampagne;
  final Rekordbuch? rekorde;

  /// VK-03: Rückweg ins Hauptmenü.
  final VoidCallback? onHauptmenue;

  /// SPS-06: Beschreibung der laufenden Partie fuer die Sicherheitsabfrage
  /// vor dem Verwerfen (z. B. „Partie ‚…‘, Tag 31, 1.825 € – wirklich verwerfen?“).
  final String? laufendePartieBeschreibung;

  /// ROL-02 / ROL-06: Bevorzugte Start-Rollenperspektive aus dem Spielerprofil.
  final SpielerRolle bevorzugteRolle;

  const StartAuswahl({
    super.key,
    required this.onStart,
    this.hatSpielstand = false,
    this.onFortsetzen,
    this.kampagne,
    this.rekorde,
    this.onHauptmenue,
    this.laufendePartieBeschreibung,
    this.bevorzugteRolle = SpielerRolle.ceo,
  });
  @override
  State<StartAuswahl> createState() => _StartAuswahlState();
}

class _StartAuswahlState extends State<StartAuswahl> {
  SpielKonfiguration _k = SpielKonfiguration.schnell;
  final TextEditingController _nameController =
      TextEditingController(text: 'Unsere Firma');

  /// GP-LOOP-06: Der optionale Seed. Leer = Standardverhalten.
  final TextEditingController _seedController = TextEditingController();
  StartModus _modus = StartModus.schnell;

  /// Die Projektart — die erste Entscheidung. Software ist der Default
  /// (schneller aufgesetzt), eine Maschine kostet mehr und bringt mehr.
  Projektart _projektart = Projektart.software;

  /// ROL-02: Die gewählte Start-Rollenperspektive (Standard: CEO).
  late SpielerRolle _perspektive = widget.bevorzugteRolle;

  /// Die Sprintlänge in Tagen — der Takt des Projekts. Kurz = häufige
  /// Reviews/Refinements, lang = weniger Zeremonien, spaeteres Feedback.
  /// Die Kapazitaet folgt linear (3.2 P/Tag), es ist also kein
  /// Schwierigkeitsregler, sondern eine Takt-Entscheidung.
  int _sprintTage = 10;

  /// Die Projektperiode in Tagen. Default folgt der Projektart; sobald der
  /// Nutzer sie anfasst, bleibt seine Wahl stehen (auch bei Artwechsel).
  int _projektTage = Projektart.software.empfohleneTage;
  bool _tageManuell = false;

  /// Optionales Startkapital aus einer explizit gewaehlten Szenario-Karte
  /// (z. B. 6.000 EUR bei „Wachstum“). null = empfohlener Branchendefault.
  int? _szenarioStartKapital;

  /// Explizit gewaehlte Szenario-ID fuer eindeutige Hervorhebung im Streifen.
  String? _gewaehltesSzenarioId;

  /// ZE-01: Der eigene Bildschirm mit Sieg-/Niederlagebedingungen. Beim
  /// Start genannt, jederzeit einsehbar — der Spieler weiss immer, was
  /// „gewinnen" und was „verlieren" heisst.
  bool _bedingungenOffen = false;

  /// VK-15: Verlauf der betretenen Unterschritte im Einrichtungsassistenten,
  /// damit die Zurück-Geste schrittweise unter Erhalt der bisherigen Auswahl
  /// zurückführt, bevor sie aus dem ersten Schritt ins Hauptmenü wechselt.
  final List<String> _unterschrittVerlauf = [];

  void _unterschrittMerken(String schritt) {
    if (_unterschrittVerlauf.isEmpty || _unterschrittVerlauf.last != schritt) {
      _unterschrittVerlauf.add(schritt);
    }
  }

  void _direktInsHauptmenue() {
    if (_bedingungenOffen) {
      setState(() => _bedingungenOffen = false);
      return;
    }
    widget.onHauptmenue?.call();
  }

  void _zurueckInStartAuswahl() {
    if (_bedingungenOffen) {
      setState(() => _bedingungenOffen = false);
      return;
    }
    if (_unterschrittVerlauf.isNotEmpty) {
      setState(() {
        final letzter = _unterschrittVerlauf.removeLast();
        if (letzter == 'firma_einrichten') {
          _modus = StartModus.schnell;
        }
      });
      return;
    }
    widget.onHauptmenue?.call();
  }

  /// TW-01/TW-02: Die GEWAEHLTE Startbesetzung. null = noch keine Wahl
  /// getroffen (dann baut die Engine das uebliche Startteam). Wird in der
  /// Start-DIALOGKETTE gesetzt, bevor das Spiel startet.
  TeamBesetzung? _besetzung;

  /// #86: Phasen sind waehlbar; mindestens eine bleibt aktiv.
  final Set<ProzessPhase> _aktivePhasen = {
    ProzessPhase.planung,
    ProzessPhase.entwicklung,
    ProzessPhase.integration,
    ProzessPhase.kommunikation,
    ProzessPhase.finanz,
  };

  @override
  void dispose() {
    // #102: Controller freigeben.
    _nameController.dispose();
    super.dispose();
  }

  void _phaseUmschalten(ProzessPhase p) {
    setState(() {
      if (_aktivePhasen.contains(p)) {
        // #86: Es muss mindestens eine Phase aktiv bleiben.
        if (_aktivePhasen.length > 1) _aktivePhasen.remove(p);
      } else {
        _aktivePhasen.add(p);
      }
      _unterschrittMerken('prozessphasen');
    });
  }

  SpielKonfiguration _startKonfiguration() {
    // Die Projektart ist immer eine Startentscheidung, auch im Schnellmodus.
    // Sonst waere die Karte nur Dekoration: sichtbar waehlbar, aber beim
    // Spielstart wieder Software. Die Projektperiode folgt der Art, weil
    // Anlagenbau und Medizintechnik sonst mit Software-Zeit rechnen wuerden.
    final tage = _tageManuell ? _projektTage : _projektart.empfohleneTage;
    final startKapital =
        _szenarioStartKapital ?? _projektart.empfohlenesStartKapital;

    // Das Tutorial ist eine EIGENE Startoption. Im Normalspiel (Schnell/
    // Eigen) laeuft kein Sonder-Planning: alle Sprints sind gleich.
    if (_modus == StartModus.tutorial) {
      return SpielKonfiguration(
        firmenname: 'Tutorial',
        stil: SpielKonfiguration.schnell.stil,
        aktivePhasen: SpielKonfiguration.schnell.aktivePhasen,
        startKapital: startKapital,
        turboModus: false,
        sprintTage: _sprintTage,
        mitDailies: true,
        mitTutorial: true,
        projektart: _projektart,
        projektTage: tage,
        perspektive: _perspektive,
      );
    }

    // GP-ONB-02: Der GEFUEHRTE erste Sprint. Er ist der Free-Tier-Einstieg:
    // ein 3–5-Minuten-Szenario, in dem Sprint 1 sinnvoll vorbelegt ist und
    // das Review ein positives Ergebnis zelebriert, wenn der Anleitung
    // gefolgt wurde.
    if (_modus == StartModus.gefuehrt) {
      return SpielKonfiguration(
        firmenname: 'Geführter Sprint',
        stil: SpielKonfiguration.schnell.stil,
        aktivePhasen: SpielKonfiguration.schnell.aktivePhasen,
        startKapital: startKapital,
        turboModus: false,
        sprintTage: _sprintTage,
        mitDailies: true,
        mitTutorial: false,
        gefuehrterSprint: true,
        seed: _seedController.text.trim(),
        projektart: _projektart,
        projektTage: tage,
        perspektive: _perspektive,
      );
    }

    if (_modus == StartModus.schnell) {
      return SpielKonfiguration(
        firmenname: SpielKonfiguration.schnell.firmenname,
        stil: SpielKonfiguration.schnell.stil,
        aktivePhasen: SpielKonfiguration.schnell.aktivePhasen,
        startKapital: startKapital,
        turboModus: SpielKonfiguration.schnell.turboModus,
        sprintTage: _sprintTage,
        mitDailies: SpielKonfiguration.schnell.mitDailies,
        mitTutorial: false,
        seed: _seedController.text.trim(),
        projektart: _projektart,
        projektTage: tage,
        perspektive: _perspektive,
      );
    }

    return SpielKonfiguration(
      firmenname: _nameController.text.trim().isEmpty
          ? 'Unsere Firma'
          : _nameController.text.trim(),
      stil: _k.stil,
      aktivePhasen: Set.unmodifiable(_aktivePhasen),
      projektart: _projektart,
      projektTage: tage,
      startKapital: startKapital,
      sprintTage: _sprintTage,
      mitTutorial: false,
      seed: _seedController.text.trim(),
      teamRollen: _teamRollenIds(),
      kiAusrichtungId: _besetzung?.ki?.istAktiv == true
          ? _besetzung!.ki!.ausrichtung.name
          : null,
      kiStufe:
          _besetzung?.ki?.istAktiv == true ? _besetzung!.ki!.stufeBegrenzt : 0,
      perspektive: _perspektive,
    );
  }

  /// Die gewaehlten Rollen-Ids fuer die Konfiguration.
  ///
  /// null, wenn der Spieler keine eigene Besetzung gewaehlt hat — dann
  /// bleibt das Spiel exakt wie bisher. Eine leere Besetzung waere keine
  /// gueltige Wahl und wird ebenfalls als "keine Wahl" behandelt.
  List<String>? _teamRollenIds() {
    final b = _besetzung;
    if (b == null || b.rollen.isEmpty) return null;
    return [for (final r in b.rollen) r.id];
  }

  /// TW-02: Der Start-Knopf fuehrt im WAHLWEG zuerst durch eine Dialogkette
  /// — Projektart, Zeit, Team — BEVOR das Spiel startet.
  ///
  /// UI-04 (Review 3): Der Einstieg ist auf ZWEI Tipps gekuerzt.
  ///
  /// STANDARDWEG (2 Tipps): Im Menue „Neues Spiel" (1) und auf der
  /// Startauswahl „Los geht's" (2) — dann laeuft das Spiel. Der frueher
  /// dreistufige Dialog (Art/Zeit/Team) ist NICHT mehr Teil des
  /// Standardwegs: er ist ein OPTIONALER Schritt „Anpassen".
  ///
  /// ANPASSEN-WEG: Wer will, oeffnet ueber „Anpassen" die EINE Karte mit
  /// Projektart, Zeit, Sprint und Team (alle Wahlfelder in einem Dialog).
  /// Von dort startet „Team steht — los" direkt.
  ///
  /// Das Tutorial ist kein Bildschirm mehr VOR dem Spiel, sondern ein
  /// ANGEBOT im ersten Sprint (siehe Tutorialangebot).
  Future<bool> _bestaetigeUeberschreibenFallsNoetig() async {
    if (!widget.hatSpielstand) return true;
    final ja = await showDialog<bool>(
      context: context,
      barrierColor: Farben.flaeche0.withValues(alpha: 0.86),
      builder: (ctx) => AlertDialog(
        key: const Key('start-verwerfen-dialog'),
        backgroundColor: Marke.kartenFlaeche,
        surfaceTintColor: Farben.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radien.gross),
          side: const BorderSide(color: Marke.rahmenHoch),
        ),
        title: const Text('Laufende Partie verwerfen?'),
        content: Text(
          widget.laufendePartieBeschreibung ??
              'Es gibt eine gespeicherte Partie – wirklich verwerfen?',
        ),
        actions: [
          SpielKnopf.kompakt(
            key: const Key('start-verwerfen-abbrechen'),
            beschriftung: 'Abbrechen',
            rolle: KnopfRolle.sekundaer,
            onDruck: () => Navigator.of(ctx).pop(false),
          ),
          SpielKnopf.kompakt(
            key: const Key('start-verwerfen-bestaetigen'),
            beschriftung: 'Verwerfen',
            rolle: KnopfRolle.gefahr,
            onDruck: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );
    return ja == true;
  }

  Future<void> _startenMitKette() async {
    if (!await _bestaetigeUeberschreibenFallsNoetig() || !mounted) return;
    // Der Standardweg startet SOFORT — mit sinnvollen Vorgaben
    // (Software, 90 Tage bzw. Art-Vorschlag, Standard-Team, gefuehrter
    // Sprint, wie in [_startKonfiguration] gesetzt). Kein Modal davor.
    widget.onStart(_startKonfiguration());
  }

  /// UI-04: Der OPTIONALE „Anpassen"-Weg. Oeffnet die eine Karte mit allen
  /// Wahlfeldern (Projektart, Zeit, Sprint, Team/KI). Am Ende startet das
  /// Spiel mit der gewaehlten Konfiguration.
  Future<void> _anpassenUndStarten() async {
    final ergebnis = await showDialog<_StartKetteErgebnis>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => _StartKetteDialog(
        startart: _projektart,
        startTage: _tageManuell ? _projektTage : _projektart.empfohleneTage,
        startSprintTage: _sprintTage,
        startBesetzung: _besetzung,
      ),
    );
    if (!mounted || ergebnis == null) return;
    setState(() {
      if (_projektart != ergebnis.art) {
        _szenarioStartKapital = null;
        _gewaehltesSzenarioId = null;
      }
      _projektart = ergebnis.art;
      _besetzung = ergebnis.besetzung;
      _tageManuell = true;
      _projektTage = ergebnis.projektTage;
      _sprintTage = ergebnis.sprintTage;
    });
    if (!await _bestaetigeUeberschreibenFallsNoetig() || !mounted) return;
    widget.onStart(_startKonfiguration());
  }

  @override
  Widget build(BuildContext context) {
    final inhalt = _bedingungenOffen
        ? _bedingungenBildschirm()
        : Scaffold(
            backgroundColor: Marke.hintergrund,
            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (widget.onHauptmenue != null) ...[
                          InkWell(
                            borderRadius: BorderRadius.circular(KitRadien.chip),
                            onTap: _direktInsHauptmenue,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SpielKnopf.icon(
                                  key: const Key('startauswahl-zurueck'),
                                  beschriftung: 'Hauptmenü',
                                  iconData: Icons.arrow_back,
                                  rolle: KnopfRolle.sekundaer,
                                  onDruck: _direktInsHauptmenue,
                                ),
                                const SizedBox(width: Abstaende.s),
                                GestureDetector(
                                  onTap: _direktInsHauptmenue,
                                  behavior: HitTestBehavior.opaque,
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 8),
                                    child: Text(
                                      'Hauptmenü',
                                      style: TextStyle(
                                        color: Farben.textSekundaer,
                                        fontSize: typoMetaFein,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: Abstaende.s),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                        ] else
                          const SizedBox(height: 20),
                        const Text(
                          'Commit & Co.',
                          style: TextStyle(
                            color: Farben.textPrimaer,
                            fontSize: typoDisplay,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Euer Repo ist eine Firma.',
                          style: TextStyle(
                              color: Farben.textGedaempft,
                              fontSize: typoTextKlein),
                        ),
                        const SizedBox(height: 22),

                        // FORTSETZEN: Gibt es eine gespeicherte Partie, steht sie
                        // GANZ OBEN — der haeufigste Fall beim App-Neustart ist
                        // "weiterspielen", nicht "neu anfangen".
                        if (widget.hatSpielstand &&
                            widget.onFortsetzen != null) ...[
                          // Welle 5 (Kit-Migration, AAA-VIS-08): Vollbreiter Primaerknopf
                          // als [SpielKnopf]. Der Key wandert auf den Kit-Knopf, damit
                          // die bestehenden Widget-Tests ihn weiter finden.
                          SpielKnopf(
                            key: const Key('fortsetzen'),
                            beschriftung: 'Fortsetzen',
                            rolle: KnopfRolle.primaer,
                            onDruck: widget.onFortsetzen,
                          ),
                          const SizedBox(height: 6),
                          const Center(
                            child: Text(
                              'Setzt die gespeicherte Partie an der letzten Stelle fort.',
                              style: TextStyle(
                                  color: Farben.textGedaempft,
                                  fontSize: typoMetaFein),
                            ),
                          ),
                          const SizedBox(height: 18),
                          const Row(
                            children: [
                              Expanded(
                                  child: Divider(color: Color(0xFF2A2F3A))),
                              Padding(
                                padding: EdgeInsets.symmetric(horizontal: 10),
                                child: Text(
                                  'oder neu starten',
                                  style: TextStyle(
                                      color: Farben.textGedaempft,
                                      fontSize: typoMetaFein),
                                ),
                              ),
                              Expanded(
                                  child: Divider(color: Color(0xFF2A2F3A))),
                            ],
                          ),
                          const SizedBox(height: 18),
                        ] else ...[
                          // GP-ONB-01: Auch OHNE gespeicherte Partie ist der Save-Slot
                          // sichtbar — der Free-Tier hat genau einen Slot. Der Nutzer
                          // sieht, dass automatisch gesichert wird.
                          Container(
                            key: const Key('save-slot-frei'),
                            padding: const EdgeInsets.all(10),
                            margin: const EdgeInsets.only(bottom: 18),
                            decoration: BoxDecoration(
                              color: Marke.kartenFlaeche,
                              borderRadius: BorderRadius.circular(Radien.klein),
                              border: const Border(
                                left: BorderSide(
                                    color: Marke.rahmenHoch, width: 3),
                              ),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.save_outlined,
                                    color: Farben.textGedaempft, size: 16),
                                SizedBox(width: Abstaende.s),
                                Expanded(
                                  child: Text(
                                    'Speicherplatz 1 — frei. Die Partie wird automatisch '
                                    'nach jedem Tag und jeder Entscheidung gesichert.',
                                    style: TextStyle(
                                        color: Farben.textGedaempft,
                                        fontSize: typoMetaFein),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],

                        // Projektart: die erste Entscheidung. Sie bestimmt, WAS
                        // gebaut wird und wer das Fertigsein entscheiden darf.
                        const Text(
                          'Was baut ihr?',
                          style: TextStyle(
                              color: Farben.textSekundaer, fontSize: typoLabel),
                        ),
                        const SizedBox(height: Abstaende.xs),
                        const Text(
                          'Aufbau, Aufwand und Abnahme-Macht.',
                          style: TextStyle(
                              color: Farben.textGedaempft,
                              fontSize: typoMetaFein),
                        ),
                        const SizedBox(height: Abstaende.s),
                        _projektartRaster(),

                        // ROL-02: Perspektivwahl beim Start („Aus welcher Rolle spielst du?")
                        const SizedBox(height: Abstaende.l),
                        const Text(
                          'Aus welcher Rolle spielst du?',
                          style: TextStyle(
                            color: Farben.textSekundaer,
                            fontSize: typoLabel,
                          ),
                        ),
                        const SizedBox(height: Abstaende.xs),
                        Text(
                          '${PerspektivenKatalog.fuer(_perspektive).name} — '
                          '„${PerspektivenKatalog.fuer(_perspektive).kernfrage}“ '
                          '(jederzeit im Spiel wechselbar)',
                          style: const TextStyle(
                            color: Farben.textGedaempft,
                            fontSize: typoMetaFein,
                          ),
                        ),
                        const SizedBox(height: Abstaende.s),
                        Wrap(
                          spacing: Abstaende.s,
                          runSpacing: Abstaende.xs,
                          children: [
                            for (final p in PerspektivenKatalog.v1Rollen)
                              SpielChip.auswahl(
                                key: Key('rolle-start-${p.rolle.name}'),
                                beschriftung: p.rolle == SpielerRolle.ceo
                                    ? '${p.kuerzel} (Empfohlen)'
                                    : p.kuerzel,
                                ausgewaehlt: _perspektive == p.rolle,
                                onTap: () => setState(() {
                                  _perspektive = p.rolle;
                                  _unterschrittMerken('perspektive');
                                }),
                              ),
                          ],
                        ),

                        // GP-RET-06: Die Szenarien — benannte Startkonfigurationen
                        // aus den echten Katalogen (Kunde/Vertrag/Team).
                        const SizedBox(height: Abstaende.l),
                        const Text(
                          'Szenario',
                          style: TextStyle(
                              color: Farben.textSekundaer, fontSize: typoLabel),
                        ),
                        const SizedBox(height: Abstaende.xs),
                        const Text(
                          'Ein benannter Rahmen: Art, Auftrag und Team.',
                          style: TextStyle(
                              color: Farben.textGedaempft,
                              fontSize: typoMetaFein),
                        ),
                        const SizedBox(height: Abstaende.s),
                        _szenarioStreifen(),

                        // SD-07: Die Kampagnen-Karte — der Weg mit den erreichten
                        // Sternen. Nur sichtbar, wenn die Auswahl Kampagne und Rekorde
                        // kennt; sonst bleibt alles wie bisher.
                        if (widget.kampagne != null &&
                            widget.rekorde != null) ...[
                          const SizedBox(height: Abstaende.l),
                          KampagnenKarte(
                            kampagne: widget.kampagne!,
                            rekorde: widget.rekorde!,
                            // MEC-04: der Weg als Lehrplan — jede Stufe nennt das
                            // Lernziel, das sie erfahrbar macht.
                            lehrplan: Lehrplan.standard(),
                            onWaehlen: (id) {
                              final s = SzenarioKatalog.nachId(id);
                              if (s == null) return;
                              setState(() {
                                if (_projektart != s.art) _besetzung = null;
                                _projektart = s.art;
                                _gewaehltesSzenarioId = s.id;
                                _szenarioStartKapital = s.startKapital.toInt();
                                _tageManuell = false;
                                _projektTage = s.art.empfohleneTage;
                                _unterschrittMerken('szenario');
                              });
                            },
                          ),
                        ],

                        const SizedBox(height: 22),

                        // ---- Sprintlaenge: der Takt des Projekts ----
                        const Text(
                          'Wie lang ist ein Sprint?',
                          style: TextStyle(
                              color: Farben.textSekundaer, fontSize: typoLabel),
                        ),
                        const SizedBox(height: Abstaende.xs),
                        const Text(
                          'Kurz = häufige Reviews und Refinements, lang = weniger Termine. '
                          'Die Kapazität wächst mit (3.2 P/Tag).',
                          style: TextStyle(
                              color: Farben.textGedaempft,
                              fontSize: typoMetaFein),
                        ),
                        const SizedBox(height: Abstaende.s),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final t
                                in SpielKonfiguration.sprintTagePresets)
                              _chipAuswahl(
                                key: ValueKey('sprintTage-$t'),
                                text: '$t Tage',
                                aktiv: _sprintTage == t,
                                onTap: () => setState(() {
                                  _sprintTage = t;
                                  _unterschrittMerken('sprintlaenge');
                                }),
                              ),
                          ],
                        ),
                        const SizedBox(height: Abstaende.s),
                        _grobePlanung(), const SizedBox(height: 22),

                        // ---- Der schnelle Weg (Default) ----
                        _karte(
                          titel: 'Sofort spielen',
                          untertitel:
                              'Standard-Firma, Standard-Werkzeuge. Kein Setup.',
                          aktiv: _modus == StartModus.schnell,
                          onTap: () => setState(() {
                            _modus = StartModus.schnell;
                            _unterschrittVerlauf
                                .removeWhere((s) => s == 'firma_einrichten');
                          }),
                        ),
                        const SizedBox(height: 10),

                        // ---- Der Wahlweg ----
                        _karte(
                          titel: 'Firma einrichten',
                          untertitel:
                              'Name, Werkzeug-Stil und Prozessphasen wählen.',
                          aktiv: _modus == StartModus.eigen,
                          onTap: () => setState(() {
                            _modus = StartModus.eigen;
                            _unterschrittMerken('firma_einrichten');
                          }),
                        ),
                        const SizedBox(height: 10),

                        // ---- Das Tutorial: eigene Startoption ----
                        // Nicht mehr der Sonderfall "Tutorial-Sprint-1" im Normalspiel.
                        // Das Tutorial zeigt das Vorgehen und erklaert die Elemente.
                        _karte(
                          key: const Key('start-tutorial'),
                          titel: 'Tutorial',
                          untertitel:
                              'Zeigt das Vorgehen und erklärt Kalender, Planning, '
                              'Review, Zeremonien, Entscheidungen und Graphen.',
                          aktiv: _modus == StartModus.tutorial,
                          onTap: () => setState(() {
                            _modus = StartModus.tutorial;
                            _unterschrittVerlauf
                                .removeWhere((s) => s == 'firma_einrichten');
                            _unterschrittMerken('tutorial');
                          }),
                        ),

                        if (_modus == StartModus.eigen) ...[
                          const SizedBox(height: Abstaende.xl),
                          const Text(
                            'Projektperiode',
                            style: TextStyle(
                                color: Farben.textSekundaer,
                                fontSize: typoLabel),
                          ),
                          const SizedBox(height: Abstaende.xs),
                          const Text(
                            'Wie lange läuft das Projekt? Vorschlag folgt der Projektart.',
                            style: TextStyle(
                                color: Farben.textGedaempft,
                                fontSize: typoMetaFein),
                          ),
                          const SizedBox(height: Abstaende.s),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final t
                                  in SpielKonfiguration.periodenPresets)
                                _chipAuswahl(
                                  key: ValueKey('projektTage-$t'),
                                  text: '$t Tage',
                                  aktiv: (_tageManuell
                                          ? _projektTage
                                          : _projektart.empfohleneTage) ==
                                      t,
                                  onTap: () => setState(() {
                                    _tageManuell = true;
                                    _projektTage = t;
                                    _unterschrittMerken('projektperiode');
                                  }),
                                ),
                              _chipAuswahl(
                                key: const ValueKey('projektTage-auto'),
                                text: 'Auto (${_projektart.empfohleneTage})',
                                aktiv: !_tageManuell,
                                onTap: () => setState(() {
                                  _tageManuell = false;
                                  _unterschrittMerken('projektperiode');
                                }),
                              ),
                            ],
                          ),
                          const SizedBox(height: Abstaende.xl),
                          const Text(
                            'Firmenname',
                            style: TextStyle(
                                color: Farben.textSekundaer,
                                fontSize: typoLabel),
                          ),
                          const SizedBox(height: 6),
                          TextField(
                            controller: _nameController,
                            style: const TextStyle(color: Farben.textPrimaer),
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: Marke.kartenFlaeche,
                              border: OutlineInputBorder(
                                borderRadius:
                                    BorderRadius.circular(Radien.klein),
                              ),
                              isDense: true,
                            ),
                          ),
                          const SizedBox(height: Abstaende.xl),
                          const Text(
                            'Werkzeug-Stil',
                            style: TextStyle(
                                color: Farben.textSekundaer,
                                fontSize: typoLabel),
                          ),
                          const SizedBox(height: Abstaende.s),
                          for (final s in ToolStil.values) ...[
                            _stilKarte(s),
                            const SizedBox(height: Abstaende.s),
                          ],
                          const SizedBox(height: Abstaende.l),
                          const Text(
                            'Prozessphasen',
                            style: TextStyle(
                                color: Farben.textSekundaer,
                                fontSize: typoLabel),
                          ),
                          const SizedBox(height: Abstaende.xs),
                          const Text(
                            'Mindestens eine Phase bleibt aktiv.',
                            style: TextStyle(
                                color: Farben.textGedaempft,
                                fontSize: typoMetaFein),
                          ),
                          const SizedBox(height: Abstaende.s),
                          // #86: Phasen an-/abwaehlbar (Betrieb ist so erreichbar).
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final t in prozessTools)
                                _phasenChip(t.phase, t.titel),
                            ],
                          ),
                        ],

                        // Der Tutorial-Schalter gehoert NICHT hierher: am Start ist
                        // die Wahl eine Behauptung, bevor man weiss, was das Tutorial
                        // ist. Er lebt in der Planungsansicht („Tutorial
                        // ueberspringen") und wirkt dort als Antwort.
                        // Gemessen: der Block hier kostete 22,22 % Golden-Diff.

                        const SizedBox(height: Abstaende.xl),
                        // UI-04 (Review 3): Der Standardweg ist EIN Tipp hier (nach dem
                        // Menue der zweite). "Los geht's" startet SOFORT mit den
                        // sinnvollen Vorgaben (Software, Art-Vorschlag, Standard-Team,
                        // gefuehrter Sprint). Wer anpassen will, oeffnet daneben den
                        // optionalen Schritt "Anpassen".
                        // Welle 5 (Kit-Migration, AAA-VIS-08): Vollbreiter
                        // Haupt-Startknopf als [SpielKnopf] (primaer).
                        SpielKnopf(
                          key: const Key('start-los'),
                          beschriftung: 'Los geht\'s',
                          rolle: KnopfRolle.primaer,
                          onDruck: () => _startenMitKette(),
                        ),
                        const SizedBox(height: 10),
                        // UI-04: Der OPTIONALE Schritt. Projektart, Zeit, Team und KI
                        // sind EIN freiwilliger Klick — kein Pflichtfeld mehr.
                        SizedBox(
                          width: double.infinity,
                          child: SpielKnopf(
                            key: const Key('start-anpassen'),
                            rolle: KnopfRolle.sekundaer,
                            icon: Icons.tune,
                            beschriftung: 'Anpassen (Projektart, Zeit, Team)',
                            onDruck: () => _anpassenUndStarten(),
                          ),
                        ),
                        const SizedBox(height: Abstaende.m),
                        Center(
                          child: Text(
                            _modus == StartModus.tutorial
                                ? 'Los geht\'s öffnet das Tutorial für ${_projektart.bezeichnung} ($_projektTage Tage).'
                                : 'Los geht\'s startet sofort mit ${_projektart.bezeichnung}, $_projektTage Tagen und dem Standard-Team.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                color: Farben.textGedaempft,
                                fontSize: typoMetaFein),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _zurueckInStartAuswahl();
      },
      child: inhalt,
    );
  }

  /// Die Signalfarbe je Projektart. Sie ist nicht Dekoration: blau ist
  /// der neutrale Fall, orange kostet mehr, gruen verdient laenger.
  Color _farbe(Projektart art) => switch (art) {
        Projektart.software => Farben.akzentHell,
        Projektart.maschine => Farben.warnung,
        Projektart.anlage => const Color(0xFF5FD08A),
        Projektart.medizinprodukt => const Color(0xFFE85D75),
      };

  /// Das Symbol je Projektart — am Geraet erkennbar, nicht am Etikett.
  IconData _icon(Projektart art) => switch (art) {
        Projektart.software => Icons.code,
        Projektart.maschine => Icons.precision_manufacturing,
        Projektart.anlage => Icons.factory,
        Projektart.medizinprodukt => Icons.medical_services,
      };

  /// GP-RET-06: Ein waagerecht scrollbarer Streifen der Szenarien. Ein Tap
  /// setzt Projektart und Periode — der Rest bleibt dem Spieler.
  Widget _szenarioStreifen() => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final s in SzenarioKatalog.alle)
              Builder(
                builder: (_) {
                  final szenarioAktiv = _gewaehltesSzenarioId != null
                      ? _gewaehltesSzenarioId == s.id
                      : (_projektart == s.art && s.id != 'wachstum');
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Semantics(
                      button: true,
                      selected: szenarioAktiv,
                      label: s.titel,
                      child: InkWell(
                        key: Key('szenario-${s.id}'),
                        borderRadius: BorderRadius.circular(Radien.klein),
                        onTap: () => setState(() {
                          if (_projektart != s.art) _besetzung = null;
                          _projektart = s.art;
                          _gewaehltesSzenarioId = s.id;
                          _szenarioStartKapital = s.startKapital.toInt();
                          _tageManuell = false;
                          _projektTage = s.art.empfohleneTage;
                          _unterschrittMerken('szenario');
                        }),
                        child: Container(
                          width: 180,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Marke.kartenFlaeche,
                            borderRadius: BorderRadius.circular(Radien.klein),
                            border: Border(
                              left: BorderSide(
                                color: szenarioAktiv
                                    ? Farben.akzent
                                    : Marke.rahmenHoch,
                                width: 3,
                              ),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.titel,
                                style: const TextStyle(
                                  color: Farben.textPrimaer,
                                  fontSize: typoBestandFliess,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: Abstaende.xs),
                              Text(
                                s.art.bezeichnung,
                                style: const TextStyle(
                                  color: Farben.akzent,
                                  fontSize: typoMetaFein,
                                ),
                              ),
                              const SizedBox(height: Abstaende.xs),
                              Text(
                                s.lehre,
                                style: const TextStyle(
                                  color: Farben.textGedaempft,
                                  fontSize: typoMikro,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      );

  Widget _projektartRaster() => LayoutBuilder(
        builder: (context, constraints) {
          const spacing = 8.0;
          final breite = (constraints.maxWidth - spacing) / 2;
          return Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: [
              for (final art in Projektart.values)
                SizedBox(width: breite, child: _projektartKarte(art)),
            ],
          );
        },
      );

  /// Eine Karte je Projektart. Zeigt die Konsequenz in den Zahlen,
  /// nicht nur den Namen — sonst waere die Wahl eine Behauptung.
  Widget _projektartKarte(Projektart art) {
    final aktiv = _projektart == art;
    final farbe = _farbe(art);

    return Semantics(
      button: true,
      selected: aktiv,
      label: art.bezeichnung,
      child: InkWell(
        onTap: () => setState(() {
          if (_projektart != art) _besetzung = null;
          _projektart = art;
          _gewaehltesSzenarioId = null;
          _szenarioStartKapital = null;
          _tageManuell = false;
          _projektTage = art.empfohleneTage;
          _unterschrittMerken('projektart');
        }),
        borderRadius: BorderRadius.circular(Radien.klein),
        child: Container(
          key: ValueKey('projektart-${art.name}'),
          constraints: const BoxConstraints(minHeight: 116),
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: aktiv ? farbe.withValues(alpha: 0.10) : Marke.kartenFlaeche,
            borderRadius: BorderRadius.circular(Radien.klein),
            border: Border(
              left: BorderSide(
                color: aktiv ? farbe : Marke.rahmenKarte,
                width: 3,
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    _icon(art),
                    color: aktiv ? farbe : Farben.textGedaempft,
                    size: 17,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      art.bezeichnung,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Farben.textPrimaer,
                        fontSize: typoBestandFliess,
                        fontWeight: aktiv ? FontWeight.bold : FontWeight.w500,
                      ),
                    ),
                  ),
                  if (aktiv) Icon(Icons.check_circle, color: farbe, size: 15),
                ],
              ),
              const SizedBox(height: Abstaende.xs),
              Text(
                art.beschreibung,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: Farben.textGedaempft, fontSize: typoMetaFein),
              ),
              const SizedBox(height: Abstaende.s),
              Wrap(
                spacing: 5,
                runSpacing: 4,
                children: [
                  _wertChip('${art.fundamentAnzahl} Fund.', farbe),
                  _wertChip('${art.empfohleneTage} T', farbe),
                  // OEK-16: WOHER das Geld kommt ist die zweite Haelfte der
                  // Wahl. Der Name des Geschaefts steht direkt an der Karte
                  // und ersetzt die frueheren Einzel-Chips (`Bestand`,
                  // `Zulassung`): er sagt beides und mehr.
                  _wertChip(Geschaeftsmodell.fuer(art).name, farbe),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Welle 5 (Kit-Migration, AAA-VIS-08): reine Anzeige-Etikette ohne Tap und
  // ohne Icon — der Idealfall fuer [SpielChip] (Beschriftung + Rollenfarbe).
  Widget _wertChip(String text, Color farbe) =>
      SpielChip(beschriftung: text, farbe: farbe);

  /// #86: Ein Chip je Phase. Aktive Phasen sind hervorgehoben.
  ///
  /// Welle 5 (Kit-Migration, AAA-VIS-08): Der Zustand (aktiv/inaktiv) wird
  /// als Rollenfarbe ausgedrueckt — Amber wenn gewaehlt, sonst der gedaempfte
  /// Bestandston. Das fuehrende Zustands-Icon bleibt erhalten.
  Widget _phasenChip(ProzessPhase p, String titel) {
    final aktiv = _aktivePhasen.contains(p);
    return SpielChip(
      beschriftung: titel,
      farbe: aktiv ? Farben.akzent : Farben.textGedaempft,
      icon: aktiv ? Icons.check_circle : Icons.circle_outlined,
      onTap: () => _phaseUmschalten(p),
    );
  }

  /// Ein Auswahl-Chip fuer Sprintlaenge/Projektperiode.
  ///
  /// Welle 5 (Kit-Migration, AAA-VIS-08): Zustand als Rollenfarbe (Amber =
  /// gewaehlt, sonst gedaempft). Der Key bleibt am [SpielChip], damit die
  /// bestehenden Widget-Tests den Chip weiter finden.
  Widget _chipAuswahl({
    required Key key,
    required String text,
    required bool aktiv,
    required VoidCallback onTap,
  }) =>
      Semantics(
        button: true,
        selected: aktiv,
        label: text,
        child: SpielChip(
          key: key,
          beschriftung: text,
          farbe: aktiv ? Farben.akzent : Farben.textGedaempft,
          onTap: onTap,
        ),
      );

  /// Die grobe Vorab-Planung — die Uebersicht VOR der Detailplanung.
  ///
  /// Zeigt in Worten, wie viele Sprints in die gewaehlte Periode passen und
  /// wo Demo, Beta und Release liegen. Zieht aus derselben Quelle wie der
  /// spaetere Spielplan (SpielKonfiguration.grobePlanung).
  Widget _grobePlanung() {
    final tage = _tageManuell ? _projektTage : _projektart.empfohleneTage;
    final k = SpielKonfiguration(projektTage: tage, sprintTage: _sprintTage);
    final rest = k.restTage;
    return Container(
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: BoxDecoration(
        color: Marke.kartenFlaeche,
        borderRadius: BorderRadius.circular(Radien.klein),
        border:
            const Border(left: BorderSide(color: Farben.akzentHell, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.timeline, color: Farben.akzentHell, size: 15),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Grobe Planung · ${k.sprintAnzahl} Sprints × $_sprintTage Tage',
                  style: const TextStyle(
                    color: Farben.textPrimaer,
                    fontSize: typoBestandFliess,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // GP-ONB-04: Die Sieg-Bedingung steht VOR dem Spiel fest — der
          // Spieler weiss beim Start, was „gewinnen" heisst.
          Container(
            key: const Key('start-siegbedingung'),
            padding: const EdgeInsets.all(Abstaende.s),
            margin: const EdgeInsets.only(bottom: 6),
            decoration: BoxDecoration(
              color: Farben.akzent.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(Radien.klein_),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.emoji_events, color: Farben.akzent, size: 14),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    Progression.fuerQuartal(
                      tage,
                      startKapital: (_szenarioStartKapital ??
                              _projektart.empfohlenesStartKapital)
                          .toDouble(),
                    ).siegBedingung,
                    style: const TextStyle(
                      color: Color(0xFFB9E2FF),
                      fontSize: typoMikro,
                    ),
                  ),
                ),
              ],
            ),
          ),
          for (final zeile in k.grobePlanung)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Text(
                '•  $zeile',
                style: const TextStyle(
                    color: Farben.textSekundaer, fontSize: typoMetaFein),
              ),
            ),
          if (rest > 0) ...[
            const SizedBox(height: Abstaende.xs),
            Text(
              'Hinweis: $rest Resttage — der Plan kürzt den letzten Sprint, '
              'damit der Takt aufgeht.',
              style:
                  const TextStyle(color: Farben.warnung, fontSize: typoMikro),
            ),
          ],
        ],
      ),
    );
  }

  /// ZE-01: Der eigene Bildschirm mit Sieg- und Niederlagebedingungen.
  /// Beim Start genannt und jederzeit einsehbar — die Bedingungen stehen
  /// VOR dem Spiel fest und sind nicht nur eine Zeile im Setup.
  Widget _bedingungenBildschirm() {
    final tage = _tageManuell ? _projektTage : _projektart.empfohleneTage;
    final p = Progression.fuerQuartal(
      tage,
      startKapital:
          (_szenarioStartKapital ?? _projektart.empfohlenesStartKapital)
              .toDouble(),
    );
    return Scaffold(
      backgroundColor: Marke.hintergrund,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              color: Marke.kartenFlaeche,
              child: Row(
                children: [
                  SpielKnopf.icon(
                    // Welle 9 (AAA-VIS-08): IconButton -> SpielKnopf.icon.
                    // Semantik-Label statt tooltip; Tippziel 44 dp bleibt.
                    key: const Key('bedingungen-zurueck'),
                    beschriftung: 'Zurück',
                    iconData: Icons.arrow_back,
                    rolle: KnopfRolle.sekundaer,
                    onDruck: () => setState(() => _bedingungenOffen = false),
                  ),
                  const SizedBox(width: Abstaende.xs),
                  const Text(
                    'Ziel, Sieg & Niederlage',
                    style: TextStyle(
                      color: Farben.textPrimaer,
                      fontSize: typoTextKlein,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(Abstaende.l),
                children: [
                  _bedingungKarte(
                    key: const Key('bedingungen-sieg'),
                    titel: 'Sieg',
                    farbe: Farben.erfolgText,
                    icon: Icons.emoji_events,
                    zeilen: [
                      'Alle Ziele bis Tag $tage erreichen:',
                      for (final z in p.ziele) '•  ${z.titel}',
                    ],
                  ),
                  const SizedBox(height: Abstaende.m),
                  _bedingungKarte(
                    key: const Key('bedingungen-niederlage'),
                    titel: 'Niederlage',
                    farbe: Farben.gefahr,
                    icon: Icons.dangerous,
                    zeilen: const [
                      '•  Zweite Insolvenz — das Eigenkapital ist aufgebraucht '
                          'und keine Rettung mehr frei.',
                      '•  Kunde kündigt — die Zusammenarbeit endet.',
                      '•  Verzugsgrenze — Tag '
                          '(geplante Tage × 1,5) ist erreicht.',
                    ],
                  ),
                  const SizedBox(height: Abstaende.m),
                  _bedingungKarte(
                    key: const Key('bedingungen-sterne'),
                    titel: 'Bewertung (Sterne)',
                    farbe: Farben.auszeichnung,
                    icon: Icons.star,
                    zeilen: [
                      Sterne.regel(),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bedingungKarte({
    required Key key,
    required String titel,
    required Color farbe,
    required IconData icon,
    required List<String> zeilen,
  }) =>
      Container(
        key: key,
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: farbe.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(Radien.mittel),
          border: Border.all(color: farbe.withValues(alpha: 0.4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: farbe, size: 18),
                const SizedBox(width: Abstaende.s),
                Text(
                  titel,
                  style: TextStyle(
                    color: farbe,
                    fontSize: typoText,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: Abstaende.s),
            for (final z in zeilen)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  z,
                  style: const TextStyle(
                      color: Farben.textSekundaer, fontSize: typoMikro),
                ),
              ),
          ],
        ),
      );

  Widget _karte({
    Key? key,
    required String titel,
    required String untertitel,
    required bool aktiv,
    required VoidCallback onTap,
  }) =>
      Semantics(
        button: true,
        selected: aktiv,
        label: titel,
        child: InkWell(
          key: key,
          onTap: onTap,
          borderRadius: BorderRadius.circular(Radien.mittel),
          child: Container(
            padding: const EdgeInsets.all(Abstaende.l),
            decoration: BoxDecoration(
              color: Marke.kartenFlaeche,
              borderRadius: BorderRadius.circular(Radien.mittel),
              border: Border.all(
                color: aktiv ? Farben.akzent : Farben.aktionsSockel,
                width: aktiv ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  aktiv ? Icons.radio_button_checked : Icons.radio_button_off,
                  color: aktiv ? Farben.akzent : Farben.textGedaempft,
                  size: 18,
                ),
                const SizedBox(width: Abstaende.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titel,
                        style: const TextStyle(
                          color: Farben.textPrimaer,
                          fontSize: typoTextKlein,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        untertitel,
                        style: const TextStyle(
                            color: Farben.textGedaempft, fontSize: typoMikro),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  Widget _stilKarte(ToolStil s) {
    final beschreibung = switch (s) {
      ToolStil.klassisch => 'Ticket-Board · Backlog-Spalten, Story Points',
      ToolStil.boardOps => 'Boards & Pipelines · Sprints, Freigaben (Default)',
      ToolStil.repoNative => 'Repo-nativ · PR-Liste, Checks, Issues',
    };
    return _karte(
      titel: switch (s) {
        ToolStil.klassisch => 'Klassisch',
        ToolStil.boardOps => 'Boards & Pipelines',
        ToolStil.repoNative => 'Repo-nativ',
      },
      untertitel: beschreibung,
      aktiv: _k.stil == s,
      onTap: () => setState(() {
        _k = SpielKonfiguration(
          firmenname: _k.firmenname,
          stil: s,
          aktivePhasen: _k.aktivePhasen,
        );
        _unterschrittMerken('werkzeug_stil');
      }),
    );
  }
}
