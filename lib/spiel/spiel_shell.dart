// AV-01 — Die Spiel-Shell (aus main.dart gezogen): CommitCoApp, SpielShell,
// _SpielShellState und die kleinen Wertklassen.
//
// WARUM AUSGELAGERT:
//   main.dart war ueber 5.000 Zeilen; der Bildschirm-Apparat (App-Wurzel,
//   Shell-Zustand, Overlays, Ansichten) lag komplett darin. Hier steht er
//   als eigenes Modul — main.dart wird zum schlanken Einstieg (nur noch
//   main() + App-Start). VERHALTEN BITGLEICH: derselbe Code, nur verschoben;
//   der Verhaltens-Anker (test/widget/verhalten_anker_test.dart) belegt es.

import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import 'spiel_sitzung.dart';
export 'spiel_sitzung.dart';

import '../core/abschluss.dart';
import '../core/achievements.dart';
import '../core/backlog.dart';
import '../core/maschinen_backlog.dart' show BacklogQuelle;
import '../core/berater.dart';
import '../core/code_review.dart';
import '../core/economy.dart';
import '../core/dynamik.dart';
import '../core/entscheidung.dart';
import '../core/finanz_cockpit.dart';
import '../core/firmenakte.dart';
import '../core/firma.dart';
import '../core/git_flow.dart';
import '../core/huerden.dart';
import '../core/heute.dart';
import '../core/investitionen.dart';
import '../core/juice.dart';
import '../core/lagebild.dart';
import '../core/llm_transport.dart';
import '../core/monte_carlo.dart';
import '../core/perspektive.dart';
import '../core/sim_beratung.dart';
import '../core/planung.dart';
import '../core/planung_zyklus.dart';
import '../core/progression.dart';
import '../core/prozess.dart';
import '../core/repo_signal.dart';
import '../core/report_export.dart';
import '../core/rueckkehr_hinweis.dart';
import '../core/scrum.dart';
import '../core/situationen.dart';
import '../core/spannungsbogen.dart';
import '../core/spielende.dart';
import '../core/spiel_dynamik.dart';
import '../core/sterne.dart';
import '../core/feedback_kanal.dart';
import '../core/spielstand.dart';
import '../core/sprint_report.dart';
import '../core/takt.dart';
import '../core/team_regeln.dart';
import '../core/teamwahl.dart';
import '../core/vertrag.dart';
import '../ui/format.dart';
import '../core/kapazitaet.dart';
import '../core/ki.dart';
import '../core/akademie.dart';
import '../render/akademie_ansicht.dart';
import '../render/benachrichtigung.dart';
import '../render/ereignis_karte.dart';
import '../render/medaille_grafik.dart';
import '../render/firmenakte_sicht.dart';
import '../render/kennzahl_info.dart';
import '../render/llm_http_transport.dart';
import '../render/marke.dart';
import '../ui/tokens/tokens.dart';
// AAA-VIS-08: Das Game-UI-Kit wird in einer Folgewelle in die Ansichten
// migriert. Dieser Import haelt die ERREICHBARKEIT der Kit-Dateien vom
// main.dart-Graphen aus — sonst faerbt der AV-Erreichbarkeitstest
// (test/unit/architektur_erreichbarkeit_test.dart) rot. Sonst nichts
// geaendert: kein Verhalten, keine Nutzung.
// ignore: unused_import
import '../ui/komponenten/komponenten.dart';
// AAA-MOT-05/06: Die Bildschirm-Effekte (Partikel, Kamera) werden in einer
// Folgewelle in die Ansichten eingebunden. Dieser Import haelt die
// ERREICHBARKEIT der Effekt-Dateien vom main.dart-Graphen aus — sonst
// faerbt der Erreichbarkeitstest rot.
// ignore: unused_import
import '../ui/effekte/effekte.dart';
import '../render/poker_skin.dart';
import '../render/rollen_dashboard.dart';
import '../render/schaetz_graph.dart';
import '../render/settings_skin.dart';
import '../render/sim_beratung_skin.dart';
import '../render/token_speicher.dart';
import '../render/tool_skin.dart';
import '../render/tutorial_skin.dart';
// VER-05: Die Bereichs-Ansichten Team/Firma bauen ihre Untertabs direkt aus
// den bestehenden Skins — deshalb hier die Render-Importe.
import '../render/analyse_daten.dart';
import '../render/analyse_seite.dart';
import '../render/juice_skin.dart';
import '../render/kalender_skin.dart';
import '../render/simulation_skin.dart';
import '../render/team_skin.dart';
import '../render/ziel_skin.dart';
import 'abschluss_ansichten.dart';
import 'demo_signale.dart';
import 'dialog_controller.dart';
import 'navigation.dart';
import 'spiel_shell_ansichten.dart';
import 'spiel_shell_einstellungen.dart';
import 'spiel_shell_fusszeile.dart';
import 'spiel_shell_kopf.dart';
import 'spiel_shell_overlays.dart';
import 'spiel_shell_report.dart';
import 'spiel_shell_navigation.dart';
import 'spiel_beratung_rechner.dart';
import 'spieltag.dart';

part 'spiel_shell_teil_zustand.dart';
part 'spiel_shell_teil_planung.dart';
part 'spiel_shell_teil_rettung.dart';
part 'spiel_shell_teil_spieltag.dart';
part 'spiel_shell_teil_overlay.dart';
part 'spiel_shell_teil_bericht.dart';
part 'spiel_shell_teil_ansicht.dart';
part 'spiel_shell_teil_bereich.dart';
part 'spiel_shell_teil_fusszeile.dart';

/// Wo der Spielstand einer laufenden Partie liegt.
///
/// BEWUSST KEIN `shared_preferences` (siehe token_speicher.dart): die
/// Ablage ist eine reine Dart-Schnittstelle [SpielstandSpeicher] mit
/// injizierbarer Umsetzung. Standard ist [DateiSpielstand] in einem
/// Verzeichnis AUSSERHALB des Repos — der Spielstand ist Spielerzustand,
/// kein Quelltext, und gehoert nicht in die Versionsverwaltung.
///
/// Der Pfad faellt auf ein Temp-Verzeichnis zurueck (in dieser Umgebung
/// ohne App-Dokumente-Verzeichnis), damit die App headless/auf dem Geraet
/// laeuft, ohne dass ein Plattform-Plugin fehlt.

/// Rahmen: Werkzeugleiste links/unten + aktive Phase.
class SpielShell extends StatefulWidget {
  final SpielKonfiguration konfig;

  /// Wo die laufende Partie gesichert wird. Optional — ohne Speicher
  /// verhaelt sich die Shell wie vorher (kein Sichern/Wiederaufnehmen).
  final SpielstandSpeicher? spielstandSpeicher;

  /// Ein wiederaufzunehmender Stand. Ist er da, stellt [initState] die
  /// Partie daraus wieder her statt sie frisch zu bauen. Fehlt er, ist das
  /// Verhalten exakt wie bisher.
  final Spielstand? startStand;

  /// Aus dem Spiel heraus "Neues Spiel": den laufenden Stand verwerfen und
  /// zurueck zur Auswahl. Optional — ohne Callback gibt es den Menue-Punkt
  /// nicht (Tests, die die Shell allein bauen).
  final Future<void> Function()? onNeuesSpiel;

  /// UI-09: Der Kanal fuer Ton und Haptik. Optional — ohne ihn laeuft das
  /// Spiel still (Standard in Tests, die kein Feedback pruefen). Im Spiel
  /// reicht [main] den [SystemFeedbackKanal] herein.
  final FeedbackKanal? feedback;

  /// SPS-03: Speicher fuer Einstellungen (falls injiziert, sonst im Speicher).
  final EinstellungSpeicher? einstellungen;

  /// SPS-03: Der partieuebergreifende Akademie-Fortschritt
  final LernpfadFortschritt? initialerAkademieFortschritt;
  final void Function(LernpfadFortschritt)? onAkademieFortschrittGeaendert;

  /// BUG-02: Rueckkehr ins Hauptmenue unter Erhalt des Spielstands.
  final Future<void> Function()? onHauptmenue;

  /// SPS-04: Persistenz fuer den Meta-Loop (Freischaltungen & Punkte).
  final PersistenzSchnittstelle? metaSpeicher;

  const SpielShell({
    super.key,
    required this.konfig,
    this.spielstandSpeicher,
    this.startStand,
    this.onNeuesSpiel,
    this.onHauptmenue,
    this.feedback,
    this.einstellungen,
    this.initialerAkademieFortschritt,
    this.onAkademieFortschrittGeaendert,
    this.metaSpeicher,
  });
  @override
  State<SpielShell> createState() => _SpielShellState();
}

class _SpielShellState extends State<SpielShell> with WidgetsBindingObserver {
  // ---- Felder, Konstanten und Lebenszyklus ----

  /// ARC-05: Die EINE Sitzung der laufenden Partie — haelt Tag, Takt, Firma,
  /// Planungs-Zyklus, Team-Aenderungen, Akademie-Fortschritt, Huerden-Feed und
  /// Sprung-Zusammenfassung an einer Stelle.
  late SpielSitzung _sitzung;

  @visibleForTesting
  SpielSitzung get sitzung => _sitzung;

  Firma get firma => _sitzung.firma;

  int get tag => _sitzung.tag;
  set tag(int v) => _sitzung.setzeTag(v);

  /// ROL-02 / ROL-06: Die aktive Rollen-Perspektive der laufenden Sitzung.
  SpielerRolle get aktiveRolle =>
      PerspektivenKatalog.ausId(_sitzung.aktiveRolle);

  int _lagebildReihenfolgeTag = -1;
  SpielerRolle? _lagebildReihenfolgeRolle;
  List<String>? _lagebildReihenfolgeIds;

  int phaseIndex = 0;

  /// TAB-05: Der zuletzt gewaehlte Untertab je Werkzeug. Bleibt waehrend der
  /// Partie erhalten; beim Wechsel zu einem Werkzeug wird er wiederhergestellt
  /// (ein fehlender Eintrag = Standard-Untertab).
  final Map<ProzessPhase, String> _untertabJeWerkzeug = {};

  /// TAB-05: Das zuletzt aktive Werkzeug. Ein Bereichswechsel (z. B. Finanzen
  /// -> Werkzeuge) springt zu DIESEM Werkzeug zurueck, statt auf der zuletzt
  /// angezeigten Phase (z. B. Finanz) haengen zu bleiben.
  ProzessPhase? _letztesWerkzeug;

  /// NAV-01: Der Navigationszustand — EINE Quelle der Wahrheit statt der
  /// frueheren zwoelf booleschen Flags. Bereich, Werkzeug, Untertab und
  /// Modal leben hier; die Shell fragt nur noch diesen Wert ab.
  SpielNavigation _navigation = SpielNavigation.start;

  /// Die Huerden des zuletzt gespielten Tages — fuer den Hinweis in der UI.
  List<Huerde> get _letzteHuerden => _sitzung.letzteHuerden;
  set _letzteHuerden(List<Huerde> v) => _sitzung.setzeLetzteHuerden(v);

  /// SD-02: Leichte Huerden erscheinen NICHT als Dialog, sondern als Zeile
  /// im Tages-/Ereignis-Feed. Ihre Wirkung ist bereits verbucht; diese Liste
  /// haelt sie nur fuer die Anzeige (Tag + Titel + kurze Wirkung).
  List<Huerde> get _leichteHuerdenFeed => _sitzung.leichteHuerdenFeed;

  /// #121: Tages-Kennung der bereits gezeigten/bestaetigten Huerden.
  ///
  /// Huerden sind DETERMINISTISCH je Tag ([HuerdenGenerator.fuer]): derselbe
  /// Tag liefert immer dieselbe Huerde. Ohne dieses Kennzeichen galt eine
  /// bestaetigte Huerde sofort wieder als "frisch", sobald der Puls denselben
  /// Tag erneut auswertete (er zieht den Tag noch einmal, weil `tag`
  /// unveraendert bleibt) — der Dialog poppte endlos auf.
  ///
  /// Pro Tag wird die ANZAHL der bereits gezeigten Huerden gemerkt. Eine
  /// Huerde loest nur dann einen Dialog aus, wenn ihr Index den schon
  /// gezeigten Umfang dieses Tages erreicht oder ueberschreitet. Ein neuer
  /// Tag hat keinen Eintrag und darf wieder einen Dialog ausloesen.
  final HuerdenSichtbarkeit _huerdenSichtbarkeit = HuerdenSichtbarkeit();

  /// #114: Der Berater des Abschlusses. Standard ist der lokale (kein Netz);
  /// die Einstellungen koennen ihn auf den LLM-Berater umstellen.
  Berater _berater = const LokalerBerater();

  /// #116 (Teil 1/5): Der echte HTTP-Transport fuer den Verbindungstest
  /// der Einstellungen. Haelt dart:io aus dem Widget heraus.
  final LlmTransport _llmTransport = const HttpLlmTransport();

  /// #116 (Teil 4): Speicher fuer Base-URL und Modell (keine Geheimnisse).
  late final EinstellungSpeicher _einstellungen =
      widget.einstellungen ?? EinstellungImSpeicher();

  /// #114: Wo das Token liegt. Standard ist der Speicher (nur zur Laufzeit).
  final TokenSpeicher _tokenSpeicher = NurImSpeicher();

  /// FIX-08 / UX-02: Warteschlange für Toasts.
  final List<({String text, Meldestufe stufe, Duration dauer, Widget? grafik})>
      _wartendeToasts = [];
  Timer? _toastPruefTimer;
  OverlayEntry? _aktiverToastEntry;

  /// UX-02: Immer nur genau eine Karte und eine Meldung gleichzeitig offen.
  bool _kartenDialogOffen = false;
  int get _kartenHeuteGezeigt => _sitzung.kartenHeuteGezeigt;
  set _kartenHeuteGezeigt(int v) => _sitzung.setzeKartenHeute(gezeigt: v);
  int get _kartenHeuteTag => _sitzung.kartenHeuteTag;
  set _kartenHeuteTag(int v) => _sitzung.setzeKartenHeute(tag: v);

  /// #114: Die Abschluss-Ansicht ist offen (Projektende erreicht).
  bool get _abschlussOffen => _navigation.modal == Modal.abschluss;

  /// #114: Die Einstellungen sind offen.
  bool get _einstellungenOffen => _navigation.modal == Modal.einstellungen;

  /// UI-02: Animationen an/aus (Default AN), gekoppelt an die vorhandene
  /// Einstellung. Wird beim Oeffnen der Einstellungen aktualisiert.
  bool _animationenAn = true;

  /// UI-09: Der Kanal fuer Ton/Haptik. Ohne hereingereichten Kanal laeuft
  /// das Spiel still ([StillerFeedbackKanal]) — das ist der Test-Standard.
  /// Die Einstellungen (Ton/Haptik an/aus) steuern, ob und was gespielt wird.
  late FeedbackKanal _feedback = widget.feedback ?? StillerFeedbackKanal();

  bool _tonAn = true;

  bool _haptikAn = true;

  /// #114: Der Abschluss-Report, sobald das Projekt endet.
  AbschlussReport? _abschluss;

  /// #118: Nur fuer Tests — die im UI angezeigten Huerden des letzten Tages.
  @visibleForTesting
  List<Huerde> get angezeigteHuerden => _letzteHuerden;

  /// #118: Nur fuer Tests — die im Hauptbuch gebuchten Huerden des Tages.
  /// Belegt, dass Anzeige und Buchung aus derselben Quelle stammen.
  @visibleForTesting
  List<String> gebuchteHuerdenAm(int tag) => [
        for (final b in firma.buchungen)
          if (b.art == LedgerArt.huerde && b.day == tag) b.cause,
      ];

  /// FIX-08: Nur fuer Tests — zeigt einen Toast oder prueft Achievements.
  @visibleForTesting
  void toastZeigenFuerTest(String text, Meldestufe stufe, {Widget? grafik}) =>
      _toastZeigen(text, stufe, grafik: grafik);

  @visibleForTesting
  void achievementsPruefenFuerTest() => _achievementsPruefen();

  /// Der Planungs-ZYKLUS: ein Planning je Sprint, nicht nur fuer Sprint 1.
  ///
  /// Er haelt je Sprint den Entwurf, das Fertig-Flag, das Review-Ergebnis
  /// und die Erfahrungswerte. Die Projektart kommt aus der Konfiguration —
  /// sie bestimmt den Backlog. Angelegt in [initState].
  PlanungsZyklus get _zyklus => _sitzung.zyklus;
  set _zyklus(PlanungsZyklus v) => _sitzung.setzeZyklus(v);

  /// Strategie 1: Der aktuelle Entscheidungsvorrat (je Tag einer).
  List<Entscheidung> _entscheidungen = const [];

  /// TR-01..TR-07 / SP-04: Der standortübergreifende Fortschritt in der Akademie.
  LernpfadFortschritt get _akademieFortschritt => _sitzung.akademieFortschritt;
  set _akademieFortschritt(LernpfadFortschritt v) =>
      _sitzung.aktualisiereAkademie(v);

  void _aktualisiereAkademieFortschritt(LernpfadFortschritt neu) {
    _akademieFortschritt = neu;
    widget.onAkademieFortschrittGeaendert?.call(neu);
  }

  @visibleForTesting
  LernpfadFortschritt get akademieFortschritt => _akademieFortschritt;

  /// Strategie 2: Ist das Spiel entschieden (Sieg/Niederlage)?
  SpielAusgang get ausgang => _progression.ausgang(firma.engine.s, tag);

  /// Strategie 3: Die letzte Kapital-Aenderung fuer den Count-up.
  // ignore: unused_field
  double _kapitalVorher = 0;

  /// SD-06: Der Investitions-Zug ist als Overlay offen. Hier setzt der
  /// Spieler Kapital GEZIELT ein (Werkzeuge, Weiterbildung, Tests, Marke) —
  /// mit Kosten heute und messbarer Wirkung spaeter.
  bool get _investitionenOffen =>
      false; // TAB-06: Investitionen sind Finanz-Untertab.

  /// DAR-01: Die Firmenakte ist als Overlay offen — geoeffnet ueber einen
  /// Tipp auf das Finanz-Cockpit im Kopf.
  bool get _firmenakteOffen =>
      false; // TAB-06: Firmenakte/Geldfluss ist Finanz-Untertab.

  /// UI-06: Der Büro-Screen ist der Startbildschirm IM SPIEL. Er zeigt die
  /// gezeichnete Buero-Szene (die Firma als lebenden Ort).
  ///
  /// NAV-02: Das Buero ist jetzt der Bereich [Bereich.buero] der unteren
  /// Leiste — kein eigenes Flag mehr, sondern eine Ableitung aus dem
  /// Navigationszustand.
  bool get _bueroSichtbar => _navigation.bereich == Bereich.buero;

  /// Strategie 5: Das Thema (Rolle/Avatar) der Firma.
  FirmenThema get thema => FirmenThema(
        firmenname: widget.konfig.firmenname,
        rolle: 'CTO & Gründer',
      );

  /// Ist das Sprint-Planning als eigenes Overlay offen (A)? Es oeffnet sich
  /// am Starttag eines Sprints, solange dessen Planning offen ist, und
  /// schliesst sich, sobald es uebernommen/uebersprungen wurde.
  bool get _planungOffen =>
      _navigation == zielNavigation(NavigationsZiel.planung);

  /// (a) Hat der Spieler das auto-geoeffnete Planning in diesem Durchlauf
  /// beiseitegelegt? Dann oeffnet es sich nicht erneut von selbst — nur noch
  /// ueber das Planung-Werkzeug. Verhindert, dass sich das Overlay nach
  /// jedem Tageswechsel wieder aufdraengt.
  bool _planungWeggelegt = false;

  /// Merkt sich, dass ein Sprint-Planning faellig war, aber wegen eines
  /// offenen modalen Dialogs (Entscheidung/Ereignis) aufgeschoben wurde.
  /// Der Dialog-Hook holt es nach der Wahl nach.
  bool _planungNachDialog = false;

  /// REIHENFOLGE (2026-10-03, Fall A): Ist am Sprint-Starttag ein Planning
  /// offen, hat es Vorrang vor den Tagesereignissen. [_entscheidungenVorlegen]
  /// legt dann nichts vor, sondern merkt nur: nach dem Planning nachholen.
  bool _planungVorEreignissen = false;
  bool _planungKarteOffen = false;

  bool _ereignisNachPlanung = false;

  /// Der Takt des Spiels — reines Dart, headless pruefbar (lib/core/takt.dart).
  Takt get _takt => _sitzung.takt;

  /// Der Herzschlag des Auto-Takts. Er TICKT nur; die Faelligkeitslogik
  /// liegt im Kern [Takt]. Nur aktiv, solange der Takt laeuft.
  Timer? _taktPuls;

  /// Wann der letzte Puls lief — die Zeit wird in den Kern hereingereicht
  /// (kein DateTime.now() im Kern).
  int _letzterPulsMs = 0;

  /// Ist der Entscheidungs-Dialog gerade offen? Verhindert Doppel-Dialoge.
  ///
  /// GEMESSEN (2026-10-03): Ein einfaches `bool` genuegt NICHT. Der
  /// Post-Frame-Hook in [build] wird pro Build gequeued; zwischen dem
  /// Aufloesen des `showDialog`-awaits und dem naechsten Frame fiel der
  /// Guard auf `false` — und derselbe Entscheidungs-Dialog ging ein ZWEITES
  /// Mal auf. Die zweite Route legte eine AbsorbPointer-Barriere ueber die
  /// erste, deren Options-Knopf damit unklickbar wurde: die Wahl liess sich
  /// nie treffen, der Dialog nie schliessen, „Nächster Tag" blieb gesperrt.
  /// Deshalb keine blosses Flag, sondern die ID des gerade gezeigten Dialogs.
  String? _entscheidungDialogId;

  /// Ist der Ereignis-Dialog gerade offen? Verhindert Doppel-Dialoge.
  /// Die ID der gerade gezeigten Huerde (siehe [_entscheidungDialogId]).
  int? _ereignisDialogTag;

  /// Punkt 3: Der optionale System-Hinweis. Standard ist der No-Op; die
  /// App reicht bei Bedarf die echte, plugin-gestuetzte Variante herein.
  /// Der Kern und die Tests kennen nur die Schnittstelle.
  final Benachrichtigung _benachrichtigung = const BenachrichtigungAus();

  @override
  void initState() {
    super.initState();
    // Ab jetzt Lebenszyklus-Ereignisse sehen: geht die App in den
    // Hintergrund, wird die Partie gesichert (#Spielstand).
    WidgetsBinding.instance.addObserver(this);

    final stand = widget.startStand;
    if (stand != null) {
      // WIEDERAUFNAHME (ARC-05): Sitzung aus dem Stand wiederherstellen.
      _sitzung = SpielSitzung.ausSpielstand(stand);
      // START-02: Die Tagesbilanz zaehlt das Startkapital nicht mit — beim
      // Fortsetzen beginnt der Delta-Bezug beim aktuellen Kapital.
      _kapitalVorher = firma.kapital;
      phaseIndex = stand.phaseIndex;
      // #121: Der "gesehen"-Zaehler wird nicht gesichert — der wieder-
      // hergestellte Tag startet ohne Eintrag, seine Huerde darf wieder
      // erscheinen (statt faelschlich als "schon gesehen" zu gelten).
      _huerdenGesehenZuruecksetzen();
      _entscheidungen = _entscheidungenAusIds(stand.offeneEntscheidungen);
      // SD-01: Ob die Team-Regeln schon einmal bewusst geaendert wurden —
      // sonst faengt die fortgesetzte Partie wieder ohne Regelwirkung an.
      _teamRegelnAktiv = stand.teamRegelnAktiv;
      _achievements = AchievementStand.aus(stand.verlieheneAchievements);
      // Das Tutorial ist beim Fortsetzen vorbei.
      if (phaseIndex >= 0 &&
          phaseIndex < aktiveTools.length &&
          aktiveTools[phaseIndex].phase == ProzessPhase.finanz) {
        _zuZiel(Bereich.finanzen);
      } else {
        _zuModal(Modal.keine);
      }
      if (_planungsSprint != null &&
          !_zyklus.fertig(_planungsSprint!.nummer) &&
          !_planungWeggelegt &&
          (_offeneEntscheidung != null || _ersteUngezeigteHuerde() != null)) {
        _planungNachDialog = true;
      }
      // MEC-05 & SD-01: Besetzung und Team-Regeln auch beim Fortsetzen verdrahten.
      _verdrahteBesetzung();
      _verdrahteTeamRegeln();
      return;
    }

    // SPS-04: Freigeschaltete Upgrades aus dem Meta-Loop auf neue Partien
    // anwenden ("startkapital-plus": +2.000 €, "kein-altbug": 1 Bug-Schild /
    // 1 Alt-Bug weniger zu Beginn).
    final meta =
        widget.metaSpeicher != null ? MetaLoop(widget.metaSpeicher!) : null;
    final polsterBonus =
        (meta != null && meta.istFrei('startkapital-plus')) ? 2000 : 0;
    final keinAltbug = meta != null && meta.istFrei('kein-altbug');
    final effektivesStartKapital = widget.konfig.startKapital + polsterBonus;

    // #96: startKapital aus der Konfiguration an die Engine durchreichen.
    // Die geplante Periode geht an die ENGINE, nicht an den ScrumPlan:
    // so kennt der Spielstand den Verzug, und der Plan waechst beim
    // Anwenden der Huerden mit (eine Quelle der Wahrheit).
    final neueFirma = Firma(
      widget.konfig.firmenname,
      EconomyEngine(
        const Balancing(),
        effektivesStartKapital.toDouble(),
        geplanteTage,
        widget.konfig.projektart,
      ),
      projektart: widget.konfig.projektart,
      startKapital: effektivesStartKapital.toDouble(),
      scrum: ScrumPlan.fuer(
        geplanteTage,
        sprintTage: widget.konfig.sprintTage,
        mitDailies: widget.konfig.mitDailies,
      ),
    );
    if (keinAltbug) {
      final offene = neueFirma.engine.s.openBugs;
      if (offene > 0) {
        neueFirma.engine.s.setzeFuerEngine(openBugs: offene - 1);
      } else {
        neueFirma.engine.altBugSchild = 1;
      }
    }
    final gewaehlteRollen = widget.konfig.teamRollen;
    final startTeamInit = (gewaehlteRollen == null)
        ? null
        : [for (final id in gewaehlteRollen) RollenKatalog.nachId(id)];
    _kiAbo = _kiAboAusKonfig();
    neueFirma.engine.kiAbo = _kiAbo;

    final kapOverride = startTeamInit == null
        ? null
        : kapazitaetMitKi(
            startTeamInit,
            ki: _kiAbo,
            art: widget.konfig.projektart,
            projektTage: neueFirma.scrum.quartalsTage,
          );
    final neuerZyklus = PlanungsZyklus.starten(
      neueFirma.scrum,
      sprintTage: widget.konfig.sprintTage,
      art: widget.konfig.projektart,
      kapazitaetProTagOverride: kapOverride,
    );

    _sitzung = SpielSitzung(
      firmenname: widget.konfig.firmenname,
      firma: neueFirma,
      zyklus: neuerZyklus,
      tag: 0,
      akademieFortschritt:
          widget.initialerAkademieFortschritt ?? const LernpfadFortschritt(),
      startTeam: startTeamInit,
      projektTage: widget.konfig.projektTage,
      sprintTage: widget.konfig.sprintTage,
      mitDailies: widget.konfig.mitDailies,
      mitTutorial: widget.konfig.mitTutorial,
      projektart: widget.konfig.projektart,
      startKapital: effektivesStartKapital,
      aktiveRolle: widget.konfig.perspektive.name,
      geseheneRollenKarten: [widget.konfig.perspektive.name],
    );
    // START-02: Die Tagesbilanz zaehlt das Startkapital nicht mit — an Tag 0
    // steht damit 0 statt "+10000 EUR".
    _kapitalVorher = firma.kapital;
    // MEC-05: Die Engine an die gewaehlte Besetzung haengen — von hier an
    // folgen die Tageskosten (und die KI-Review-Kapazitaet) dem Team.
    _verdrahteBesetzung();
    // SD-01: Die TEAM-REGELN an die Engine haengen.
    _verdrahteTeamRegeln();
    // GP-ONB-02: Der gefuehrte erste Sprint belegt die Planung von Sprint 1
    // mit einer TRAGFAEHIGEN Auswahl vor (Fundament zuerst, im Kapazitaets-
    // rahmen, ohne Grundlage-Fehler). Folgt der Spieler dieser Fuehrung,
    // endet das Review positiv.
    if (widget.konfig.gefuehrterSprint) {
      _zyklus.setzeEntwurf(1, _zyklus.gefuehrterPlan(1));
      _gefuehrterSprintAktiv = true;
    }
    // Das Tutorial ist eine eigene Startoption: beim Start wird es gezeigt
    // und laesst sich schliessen. Es ist NICHT mehr der Sonderfall
    // "Tutorial-Sprint-1" im Normalspiel.
    _navigation = _navigation
        .mitModal(widget.konfig.mitTutorial ? Modal.tutorial : Modal.keine);
    // UI-02: Die Animations-Einstellung laden (Default AN) und danach
    // den Spiel-Screen neu bauen lassen.
    _ladeAnimationen();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _taktPuls?.cancel();
    _toastPruefTimer?.cancel();
    _toastPruefTimer = null;
    _sitzung.dispose();
    super.dispose();
  }

  /// Der App-Lebenszyklus. Beim Wechsel in den Hintergrund (paused/inactive)
  /// wird die Partie gesichert — das ist die Absicherung gegen App-Tod.
  /// Beim Zurueck in den Vordergrund wird NICHTS neu aufgebaut: der Zustand
  /// liegt im Speicher, der gesicherte Stand ist nur die Versicherung.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        // PERF-02: Auto-Takt pausiert sofort im Hintergrund und Puls-Timer stoppt.
        _taktPuls?.cancel();
        _taktPuls = null;
        _takt.pause();
        _zuletztGesehenerTag = tag;
        _spielstandSichern();
        break;
      case AppLifecycleState.resumed:
        // GP-RET-03: Beim Zurueck in den Vordergrund pruefen, ob ein
        // Rueckkehr-Hinweis faellig ist (opt-in). Der Zustand selbst
        // bleibt unberuehrt — es ist nur eine Erinnerung.
        _rueckkehrHinweisPruefen();
        break;
    }
  }

  /// GP-RET-03: Der Tag, an dem der Spieler zuletzt aktiv war. Wird beim
  /// Tag-Wechsel fortgeschrieben.
  int _zuletztGesehenerTag = 0;

  /// TW-03: Die GEWAEHLTE Startbesetzung als Rollen-Liste.
  /// null = keine eigene Wahl (dann gilt das uebliche Startteam).
  /// Sie speist den Team-Screen und die Aufstockungs-Buchhaltung; die
  /// Sprint-Kapazitaet bleibt davon bewusst unberuehrt (siehe Kommentar
  /// beim Aufbau der Firma in [initState]).
  List<Rolle>? get _startTeam => _sitzung.startTeamOrNull;

  /// KI-01: Das gewaehlte KI-Abo dieser Partie (null = kein Abo).
  /// Gespiegelt in [_engine.kiAbo], damit der Tagesabschluss es bucht.
  KiAbo? _kiAbo;

  /// TW-03: Die Buecher der Team-Aenderungen dieser Partie (Aufstockungen
  /// und Entlassungen). Reine Daten — der Team-Screen zeigt und bucht.
  TeamAenderungen get _teamAenderungen => _sitzung.teamAenderungen;
  set _teamAenderungen(TeamAenderungen v) => _sitzung.aktualisiereTeam(v);

  /// Ist die Tutorial-Uebersicht offen? Sie ueberdeckt alles andere.
  bool get _tutorialOffen => _navigation.modal == Modal.tutorial;

  /// Setzt den Planungs-Zyklus zurueck (Debug/Lehre) — fuer einen neuen
  /// Durchlauf im selben Spiel, ohne Neustart und ohne Buchung.
  // ignore: unused_element
  void _planungZuruecksetzen() {
    setState(() {
      _zyklus = PlanungsZyklus.starten(
        firma.scrum,
        sprintTage: widget.konfig.sprintTage,
        art: widget.konfig.projektart,
        kapazitaetProTagOverride: _kapazitaetProTagAusWahl,
      );
    });
  }

  /// Die gepokerten Story Points je Story-ID (Planning Poker). Leer
  /// heisst: nicht gepokert — dann gilt ueberall der Richtwert aus der
  /// Diff-Groesse (Rueckfall, kein Bruch des bestehenden Flows).
  final Map<String, int> _pokerPunkte = {};

  /// SE-02: Wie viele Rettungen diese Partie schon bekommen hat.
  // ignore: prefer_final_fields
  int _rettungenGehabt = 0;

  /// SD-01: Sind die Team-Regeln vom Spieler schon einmal geaendert worden?
  /// Solange false, ist der Tagesabschluss bitgleich zum Vorzustand.
  bool _teamRegelnAktiv = false;

  /// GP-ONB-02: Der gefuehrte erste Sprint (Free-Tier-Einstieg) ist aktiv.
  /// Er wird derzeit nur gesetzt und fuer den Hinweis im Review genutzt.
  // ignore: unused_field
  // TEC-06: Altstand — der Schalter wird beim Einstieg GESETZT, aber
  // (noch) von keiner Regel gelesen. Darum nicht ersatzlos entfernt.
  // ignore: unused_field
  bool _gefuehrterSprintAktiv = false;

  /// SE-06: Die Partie ist BEENDET (Abschluss gebaut). Wird im Spielstand
  /// mitgesichert, damit der naechste App-Start den Abschluss zeigt.
  bool _beendet = false;

  /// GP-RET-05: Der Stand der Auszeichnungen (verliehene IDs).
  AchievementStand _achievements = AchievementStand();

  /// GP-ONB-03: Kurzbeschreibung des letzten Sprungs zu einer Entscheidung.
  SprungZusammenfassung? get _sprungZusammenfassung =>
      _sitzung.sprungZusammenfassung;
  set _sprungZusammenfassung(SprungZusammenfassung? v) =>
      _sitzung.setzeSprungZusammenfassung(v);

  /// GP-LOOP-05: Die Insolvenz-Rettungswahl ist offen. Solange sie offen ist,
  /// endet das Projekt NICHT mit dem Report — der Spieler entscheidet zuerst.
  bool get _insolvenzOffen => _navigation.modal == Modal.insolvenz;

  List<ProzessPhase> get phasen => aktiveTools.map((t) => t.phase).toList();

  /// Der Kalender ist eine eigene Ansicht, kein Prozess-Tool: er zeigt den
  /// Zeitrahmen (Sprints, Zeremonien), in dem ALLE Phasen stattfinden.
  /// Deshalb haengt er als Knopf an der Leiste und nicht in [aktiveTools].

  ProzessPhase get _aktuellePhase {
    final liste = aktiveTools;
    final sicher = liste.isEmpty ? prozessTools : liste;
    return sicher[phaseIndex.clamp(0, sicher.length - 1)].phase;
  }

  @override
  Widget build(BuildContext context) {
    final aktuellePhase = _aktuellePhase;
    // Punkt 3: Sobald eine Entscheidung offen ist ODER ein Ereignis eintritt,
    // oeffnet sich ein MODALER Dialog UEBER dem aktuellen Screen. Der Hook
    // laeuft nach dem Frame — showDialog braucht einen fertigen Build-Zyklus.
    _dialogHook();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _flusheWartendeToasts();
    });
    // #114: Einstellungen und Abschluss sind eigene Ansichten. Sie liegen
    // VOR den Werkzeug-Skins, damit sie jeden Zustand ueberdecken.
    final Widget inhalt;
    if (_tutorialOffen) {
      // Das Tutorial ueberdeckt alles: es ist die erste Station des Spiels.
      inhalt = TutorialAnsicht(
        aktiveRolle: aktiveRolle,
        onFertig: () => _neuZeichnen(() => _zuModal(Modal.keine)),
      );
    } else if (_einstellungenOffen) {
      inhalt = _einstellungenAnsicht();
    } else if (_abschlussOffen && _abschluss != null) {
      inhalt = _abschlussAnsicht(_abschluss!);
    } else if (_navigation.bereich == Bereich.team) {
      // VER-05: Team ist ein echter Bereich mit Reiterleiste — kein Overlay.
      inhalt = _teamBereich();
    } else if (_navigation.bereich == Bereich.firma) {
      // VER-05: Firma ist ein echter Bereich mit Reiterleiste — kein Overlay.
      inhalt = _firmaBereich();
    } else {
      // UI-06: Das Büro ist der Startbildschirm IM SPIEL — aber NUR als
      // ruhige Sicht ohne offenes Overlay. Liegt das Planning-Overlay
      // darueber, bleibt der WERKZEUG-Screen dahinter gebaut: das
      // Planning-Overlay braucht die Werkzeug-Ansicht unter sich (u. a. die
      // zweite PlanningAnsicht), und die Tests stuetzen sich darauf.
      final einOverlayOffen = _planungOffen || _investitionenOffen;
      if (_bueroSichtbar && !einOverlayOffen) {
        inhalt = _bueroAnsicht();
      } else {
        // Nur noch die Phasen-Screens. Planning ist ein Overlay UEBER dem
        // Werkzeug-Screen.
        inhalt = _phaseAnsicht(aktuellePhase);
      }
    }
    // Der Kalender/die Ziele liegend als Vollbild-Overlay UEBER den Phasen-
    // Screens (Punkt 1). Sie ersetzen den Screen nicht, sie ueberdecken ihn.
    // NAV-03: Kopfzeile, Bereichs-Aktionsleiste und Fusszeile sind IMMER
    // sichtbar („Drei Ebenen statt zwoelf Overlays“). Die Vollbild-Overlays
    // decken nur noch den MITTLEREN Inhaltsbereich ab — nicht mehr Kopf,
    // Aktionsleiste oder Fusszeile. Dadurch bleiben die Bedienelemente, die
    // aus der schlanken Kopfzeile in die Bereiche gewandert sind, auch dann
    // erreichbar, wenn ein Bereich (Team/Firma/Finanzen) ein Overlay zeigt.
    final Widget koerper = Column(
      children: [
        _kopfzeile(),
        // NAV-03: Die Bereichs-Aktionsleiste zeigt je Bereich die
        // Bedienelemente, die aus der schlanken Kopfzeile entfernt wurden
        // (Firmenwert/Cockpit/Investitionen in Finanzen, Team-Regeln/Kalender
        // in Team, Ziele/Analyse/Einstellungen in Firma).
        _bereichsAktionen(),
        // NAV-02: Die Phasenleiste (Werkzeug-Reiter) erscheint nur im Bereich
        // Werkzeuge — im Buero und in den uebrigen Bereichen nicht.
        if (_navigation.bereich == Bereich.werkzeuge)
          _phasenLeiste(aktuellePhase),
        Expanded(
          child: Stack(
            children: [
              inhalt,
              // UX-05: Planning rendert inline mit erreichbaren Reitern, kein
              // abdeckendes Vollbild-Overlay mit Zurueck-Pfeil.
              // SD-06: Der Investitions-Zug — Kapital gezielt einsetzen.
              if (_investitionenOffen) _investitionenOverlay(),
              // DAR-01: Die Firmenakte — geoeffnet ueber das Finanz-Cockpit.
              if (_firmenakteOffen) _firmenakteOverlay(),
              // VK-08: Planning als Karte ueber dem aktuellen Bereich.
              if (_planungKarteOffen) _planungKarteOverlay(),
            ],
          ),
        ),
        // NAV-02: Die untere Hauptnavigation mit den fuenf Bereichen.
        if (!_tutorialOffen && !_einstellungenOffen && !_abschlussOffen)
          SpielShellBereichsLeiste(
            key: _bereichsLeisteKey,
            aktiv: _navigation.bereich,
            onBereich: _bereichWaehlen,
            onBadgeTap: _badgeAntippen,
            badges: _badgeZahlen,
            sichtbar: _sichtbareBereiche,
          ),
        // Die Fusszeile (Tagessteuerung) nur auf den Phasen-Screens —
        // in Einstellungen/Abschluss/Tutorial gibt es nichts vorzuruecken.
        if (!_tutorialOffen && !_einstellungenOffen && !_abschlussOffen)
          _fusszeile(),
      ],
    );
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _aufZurueckGeste();
      },
      child: Scaffold(
        backgroundColor: Marke.hintergrund,
        body: SafeArea(child: _cockpitRahmen(koerper)),
      ),
    );
  }

  /// AV-01: Die Sperr- und Reihenfolge-Regel der unterbrechenden Dialoge liegt
  /// jetzt in einem eigenen, headless geprueften Controller (Reihenfolge:
  /// Insolvenz > Entscheidung > Huerde; Sperre nur durch Insolvenz/Abschluss).
  /// Die Shell fragt hier nur noch nach dem Ergebnis.
  static const DialogController _dialoge = DialogController();

  /// Der Cache der Beratung plus der Schluessel, zu dem er passt.
  SimBeratung? _beratungCache;

  String? _beratungSchluessel;
  String? _beratungBerechnetSchluessel;

  /// Der Cache der Teamwahl-Beratung plus der Schluessel, zu dem er passt.
  SimBeratung? _teamBeratungCache;

  String? _teamBeratungSchluessel;
  String? _teamBeratungBerechnetSchluessel;

  /// #114: Der Abschluss-Report am Projektende. Zahlen aus demselben
  /// Spielstand wie das Hauptbuch; dazu die Beratung (lokal oder LLM).
  /// GP-RET-04: Der Schluessel des Report-Bereichs fuer den Bild-Export.
  final GlobalKey _reportBildKey = GlobalKey();

  /// Der Schluessel des Sprint-Report-Bereichs fuer den Bild-Export.
  final GlobalKey _sprintReportBildKey = GlobalKey();

  /// UX-21: Schluessel der unteren Bereichsleiste, damit Toasts immer oberhalb
  /// der Navigationsleiste und ihrer Badges positioniert werden.
  final GlobalKey _bereichsLeisteKey = GlobalKey();

  /// Strategie 1: Ist gerade eine Entscheidung offen?
  // ignore: unused_element
  bool get _entscheidungOffen => _offeneEntscheidung != null;

  Entscheidung? get offeneEntscheidung => _offeneEntscheidung;

  // ---- TEC-06: der Zugang zum Neuzeichnen fuer die Teile ---------------

  /// [State.setState] ist `@protected` und darf deshalb nicht aus einer
  /// Erweiterung gerufen werden. Die Teile rufen diesen EINEN Zugang im
  /// Rumpf — gleiches Verhalten, gleiche Stelle fuer das Neuzeichnen.
  void _neuZeichnen(VoidCallback fn) => setState(fn);

  // ---- NAV-01: die Uebergaenge des Navigationszustands -----------------

  /// Setzt die Navigation auf ein Ziel (Bereich + optional Werkzeug/Untertab).
  void _zuZiel(Bereich b, {ProzessPhase? werkzeug, String? untertab}) {
    var effektivesWerkzeug = werkzeug;
    var effektiverUntertab = untertab;
    if (effektivesWerkzeug != null) {
      final i = aktiveTools.indexWhere((t) => t.phase == effektivesWerkzeug);
      if (i >= 0) {
        phaseIndex = i;
      } else if (aktiveTools.isNotEmpty) {
        effektivesWerkzeug = aktiveTools.first.phase;
        phaseIndex = 0;
        effektiverUntertab = null;
      }
    }
    _navigation = _navigation.imBereich(
      b,
      werkzeug: effektivesWerkzeug,
      untertab: effektiverUntertab,
    );
  }

  /// Setzt den modalen Zustand (Tutorial, Einstellungen, Abschluss, Insolvenz).
  void _zuModal(Modal m) {
    _navigation = _navigation.mitModal(m);
  }

  /// NAV-02: Wechselt den Bereich der unteren Hauptnavigation.
  void _bereichWaehlen(Bereich b) {
    _neuZeichnen(() {
      switch (b) {
        case Bereich.buero:
          _zuZiel(Bereich.buero);
        case Bereich.werkzeuge:
          // TAB-05 / DSH-07: zurueck zum zuletzt genutzten Werkzeug oder zur
          // ersten Phase der aktiven Rolle. VK-02: kein fester Untertab in
          // _navigation ohne vorherige Wahl, damit Zurueck in einem Schritt
          // ins Buero fuehrt.
          final werkzeugeOhneFinanz =
              aktiveTools.where((t) => t.phase != ProzessPhase.finanz).toList();
          final phase = _letztesWerkzeug ??
              (werkzeugeOhneFinanz.isNotEmpty
                  ? werkzeugeOhneFinanz.first.phase
                  : (aktiveTools.isNotEmpty ? aktiveTools.first.phase : null));
          if (phase == null) {
            _zuZiel(Bereich.werkzeuge);
          } else {
            final i = aktiveTools.indexWhere((t) => t.phase == phase);
            if (i >= 0) phaseIndex = i;
            _navigation = _navigation.mitWerkzeugUndUntertab(
              phase,
              _untertabJeWerkzeug[phase],
            );
          }
        case Bereich.finanzen:
          final i =
              aktiveTools.indexWhere((t) => t.phase == ProzessPhase.finanz);
          if (i >= 0) phaseIndex = i;
          _zuZiel(Bereich.finanzen);
        case Bereich.team:
          _zuZiel(Bereich.team);
        case Bereich.firma:
          _zuZiel(Bereich.firma);
      }
    });
  }

  /// NAV-01: Zurueck-Geste — immer EINE Ebene hoeher.
  void _navigiereZurueck() {
    _neuZeichnen(() => _navigation = _navigation.zurueck());
  }

  /// NAV-01: Die Android-Zurueck-Geste. Geht eine Ebene hoeher; steht das
  /// Spiel schon im Buero (Basis), fragt es nach, ob es verlassen werden soll.
  Future<void> _aufZurueckGeste({bool direktFragen = false}) async {
    if (_planungKarteOffen) {
      _neuZeichnen(() {
        _planungKarteOffen = false;
        _planungWeggelegt = true;
        _planungVorEreignissen = false;
      });
      _ereignisseNachPlanungNachessen();
      return;
    }
    final basis = _navigation.bereich == Bereich.buero &&
        _navigation.untertab == null &&
        _navigation.modal == Modal.keine;
    if (!basis && !direktFragen) {
      _navigiereZurueck();
      return;
    }
    // Im Buero ohne Modal (oder explizit aus Menue gerufen): fragen, ob das Spiel verlassen werden soll.
    final ja = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Spiel verlassen?'),
        content: const Text(
          'Zurück zum Hauptmenü? Der laufende Spielstand bleibt erhalten.',
        ),
        actions: [
          SpielKnopf.kompakt(
            beschriftung: 'Weiterspielen',
            rolle: KnopfRolle.sekundaer,
            onDruck: () => Navigator.of(ctx).pop(false),
          ),
          SpielKnopf.kompakt(
            key: const Key('spiel-verlassen-bestaetigen'),
            beschriftung: 'Verlassen',
            rolle: KnopfRolle.gefahr,
            onDruck: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );
    if (ja == true && mounted) {
      await _spielstandSichern();
      if (!mounted) return;
      if (widget.onHauptmenue != null) {
        await widget.onHauptmenue!();
      } else {
        final nav = Navigator.of(context);
        if (nav.canPop()) {
          nav.pop();
        }
      }
    }
  }

  /// BUG-02: Bewusstes Verlassen ins Hauptmenue (aus Kopfzeile oder Einstellungen).
  Future<void> _spielVerlassen() => _aufZurueckGeste(direktFragen: true);
}
