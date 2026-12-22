// AV-01 — Die App-Wurzel (aus main.dart gezogen): CommitCoApp + Startbildschirm.
//
// WARUM AUSGELAGERT:
//   Die App-Wurzel (Splash, Menue, Spielstart, Spielstand-Laden) ist eigen-
//   staendig gegenueber der Spiel-Shell. Sie liegt hier als eigenes Modul,
//   damit spiel_shell.dart nur noch den Shell-Zustand traegt. Verhalten
//   bitgleich.

import 'dart:convert';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/abschluss.dart';
import '../core/berater.dart';
import '../ui/komponenten/komponenten.dart';
import '../core/format.dart';
import '../core/kampagne.dart';
import '../core/prozess.dart';
import '../core/spielstand.dart';
import '../core/sterne.dart';
import '../core/szenario.dart';
import '../render/akademie_ansicht.dart';
import '../render/analyse_daten.dart';
import '../render/analyse_seite.dart';
import '../render/hauptmenue.dart';
import '../render/menue_seiten.dart';
import '../render/splash.dart';
import '../render/start_auswahl.dart';
import '../render/token_speicher.dart';
import '../ui/tokens/tokens.dart';
import '../render/theme.dart';
import '../render/version.dart';
import 'abschluss_ansichten.dart';
import '../core/feedback_kanal.dart';
import 'app_pfade.dart';
import 'spiel_shell.dart';

import 'spieler_profil.dart';

/// SPS-01: Wo der Spielstand einer laufenden Partie liegt — im
/// App-Support-Verzeichnis statt im Temp-Verzeichnis.
SpielstandSpeicher standardSpielstandSpeicher() =>
    const DauerhafterSpielstandSpeicher();

/// SPS-01: Wo die Rekorde der Kampagne liegen — im persistenten
/// App-Support-Verzeichnis.
RekordSpeicher standardRekordSpeicher() => const DauerhafterRekordSpeicher();

class CommitCoApp extends StatefulWidget {
  const CommitCoApp({
    super.key,
    this.spielstandSpeicher,
    this.rekordSpeicher,
    this.profilSpeicher,
  });

  /// Der Speicher fuer die laufende Partie (injizierbar fuer Tests).
  final SpielstandSpeicher? spielstandSpeicher;

  /// SD-07: Der Speicher fuer die Kampagnen-Rekorde (injizierbar fuer Tests).
  final RekordSpeicher? rekordSpeicher;

  /// SPS-03: Der Speicher fuer das spieleruebergreifende Profil (injizierbar fuer Tests).
  final SpielerProfilSpeicher? profilSpeicher;

  @override
  State<CommitCoApp> createState() => _CommitCoAppState();
}

class _CommitCoAppState extends State<CommitCoApp> {
  late final SpielstandSpeicher _speicher =
      widget.spielstandSpeicher ?? standardSpielstandSpeicher();

  /// SD-07: Die Ablage der Rekorde UND das ausgelesene Rekordbuch.
  late final RekordSpeicher _rekordSpeicher = widget.rekordSpeicher ??
      (widget.spielstandSpeicher is SpeicherImSpeicher
          ? RekordSpeicherImSpeicher()
          : standardRekordSpeicher());
  Rekordbuch _rekorde = Rekordbuch();

  /// SPS-03: Das persistente Spielerprofil fuer partieuebergreifenden Fortschritt.
  late final SpielerProfilSpeicher _profilSpeicher = widget.profilSpeicher ??
      (widget.spielstandSpeicher is SpeicherImSpeicher
          ? SpielerProfilSpeicherImSpeicher()
          : const DateiSpielerProfilSpeicher());
  SpielerProfil _profil = SpielerProfil();

  /// SD-07: Die Kampagne (Szenarien als Weg, Sterne schalten frei).
  final Kampagne _kampagne = Kampagne.standard();

  /// Gemeinsamer RAM-Token-Speicher zwischen Hauptmenü-Einstellungen und Spiel.
  final TokenSpeicher _tokenSpeicher = NurImSpeicher();

  /// Aktiver Berater für „Abschluss ansehen" aus dem Hauptmenü.
  Berater _hauptmenueBerater = const LokalerBerater();

  /// Der beim Start gelesene Stand (null = keiner / ungueltig).
  Spielstand? _stand;

  /// SE-06: Der beim Start geladene, BEENDETE Stand. Ist er da, zeigt die
  /// App direkt den Abschluss statt der Startauswahl.
  Spielstand? _beendeterStand;

  /// Wurde der Speicher schon gelesen? Erst danach baut [build] Inhalt —
  /// bis dahin steht ein schlanker Ladezustand, damit die Startauswahl
  /// NICHT kurz aufblitzt, wenn gleich ein Stand direkt geoeffnet wird.
  bool _geladen = false;

  /// AV-04: Klartext-Meldung, wenn ein Stand wegen unbekannter/zu neuer
  /// Schemaversion oder kaputtem Text NICHT geladen wurde. Sie wird im Menue
  /// gezeigt — kein stilles Verwerfen. Leer = kein Konflikt.
  String? _ladeWarnung;

  /// PROF-01 (P1): Der animierte Marken-Splash laeuft noch. Er zeigt den
  /// Aufbau und meldet sich danach per Callback. Reine Anzeige — er
  /// beeinflusst NICHTS am Spiel (Determinismus, SIM-01).
  bool _splashLaeuft = true;

  /// PROF-01 (P2) / VK-13: Das Hauptmenue ist offen (standardmäßig true).
  /// Nach dem Splash landet der Spieler IMMER hier — kein stiller Auto-Start mehr.
  bool _imHauptmenue = true;

  /// PROF-01 (P2): Der Abschluss eines BEENDETEN Standes wird gerade
  /// gezeigt (SE-06). Er wird jetzt aktiv aus dem Menue geoeffnet statt
  /// still beim Start — der Fluss bleibt, nur der Einstieg ist bewusst.
  bool _abschlussOffen = false;

  /// SD-07: War das zuletzt aufgenommene Ergebnis ein NEUER REKORD? Die
  /// Beendet-Ansicht feiert dann mit der Sterne-Feier.
  bool _letzterRekord = false;

  /// PROF-01 (P2): Der Spieler hat "Spiel fortsetzen" gewaehlt. Erst dann
  /// wird die laufende Partie als Vollbild gezeigt (KEIN Auto-Start).
  bool _direktimSpiel = false;

  @override
  void initState() {
    super.initState();
    _standPruefen();
  }

  Future<void> _standPruefen() async {
    // AV-04: Die Versionspolitik laeuft EINE Stelle ([SpielstandLader]):
    // bekannte aeltere Staende werden migriert, unbekannte/zu neue KLAR
    // verworfen statt still falsch geladen. Der Grund wird gemerkt.
    SpielstandLadung ladung;
    String? speicherFehler;
    try {
      ladung = await const SpielstandLader().ausSpeicher(_speicher);
    } catch (e) {
      ladung = const SpielstandLadung.leer();
      speicherFehler =
          'Speicherort nicht verfügbar: Spielstände können auf diesem Gerät '
          'derzeit nicht dauerhaft gespeichert werden ($e).';
    }
    if (!mounted) return;
    final stand = ladung.stand;
    setState(() {
      _stand = stand;
      _ladeWarnung = speicherFehler ??
          ((ladung.status == SpielstandLadeStatus.verworfen ||
                  ladung.status == SpielstandLadeStatus.unlesbar)
              ? (ladung.meldung ?? 'Der gespeicherte Spielstand ist ungültig.')
              : null);
      // SE-06: Ein BEENDETER Stand wird als solcher gemerkt — der Start
      // zeigt dann direkt den Abschluss statt der Auswahl.
      _beendeterStand = (stand != null && stand.abgeschlossen) ? stand : null;
      // WICHTIG: Der Stand entscheidet ueber den Einstieg; er wird NICHT
      // durch das Laden der Rekorde verzoegert. Die Rekorde sind reine
      // Anzeige (Kampagnen-Karte) und werden danach nachgereicht — sonst
      // bliebe der Start hinter unnoetiger Datei-Ein-/Ausgabe haengen.
      _geladen = true;
    });
    try {
      final profil = await _profilSpeicher.lade();
      if (!mounted) return;
      setState(() => _profil = profil);
    } catch (_) {}
    // SD-07: Die Rekorde NACH dem Freigeben des Starts laden — sie sind
    // unabhaengig vom Spielstand und bleiben ueber neue Partien erhalten.
    // Ein zweites setState traegt sie nach; die Auswahl ist ohne sie schon
    // benutzbar (Rekorde = 0).
    try {
      final rekorde = await _rekordeLesen();
      if (!mounted) return;
      setState(() => _rekorde = rekorde);
    } catch (_) {}
  }

  /// Das Projekt gilt als beendet, wenn der Stand nicht mehr fortsetzbar
  /// ist (siehe [Spielstand.fortsetzbar]). Ein solcher Stand wird beim
  /// Start NICHT automatisch geoeffnet — die Auswahl erscheint.
  bool get _fortsetzbar => _stand?.fortsetzbar ?? false;

  /// SE-06: Der Abschluss-Report eines beendeten Standes. Er wird aus dem
  /// gespeicherten Spielstand neu gebaut — dasselbe deterministische
  /// Rezept wie im laufenden Spiel.
  AbschlussReport _abschlussFuerStand(Spielstand stand) => AbschlussReport.aus(
        stand.firmaWiederherstellen(),
        gespielteTage: stand.tag,
      );

  /// SD-07: Die Rekorde aus der Ablage lesen. Kein gueltiges JSON oder keine
  /// Ablage => ein leeres Rekordbuch (ehrlich: kein Rekord bekannt).
  Future<Rekordbuch> _rekordeLesen() async {
    final text = await _rekordSpeicher.lies();
    if (text == null || text.trim().isEmpty) return Rekordbuch();
    try {
      final json = jsonDecode(text);
      if (json is! Map) return Rekordbuch();
      return Rekordbuch.fromJson(json.cast<String, Object?>());
    } catch (_) {
      // Ein kaputter Rekord-Stand darf den Start nicht verhindern.
      return Rekordbuch();
    }
  }

  /// SD-07: Die Rekorde sichern.
  Future<void> _rekordeSchreiben() async {
    await _rekordSpeicher.schreib(jsonEncode(_rekorde.toJson()));
  }

  /// SD-07: Das Ergebnis einer beendeten Partie ins Rekordbuch aufnehmen.
  ///
  /// Der Aufrufer entscheidet, WANN (Abschluss); hier wird nur gebucht und
  /// gemeldet, ob es ein neuer Rekord war. Das Szenario kommt aus dem
  /// gespeicherten Stand (Projektart/Periode), der Seed aus dem Stand.
  ///
  /// Die Rueckgabe wird bewusst NICHT abgewartet (fire-and-forget): die
  /// Anzeige darf nicht auf Datei-Ein-/Ausgabe warten. Der Feier-Zustand
  /// kommt aus [lokalerRekord] — derselbe Vergleich, nur ohne I/O.
  Future<void> _rekordAufnehmen(Spielstand stand) async {
    final id = _szenarioIdFuer(stand);
    final sterne = _sterneFuerStand(stand);
    final neu = _rekorde.aufnehmen(LaufErgebnis(
      szenarioId: id,
      seed: stand.seed,
      sterne: sterne,
      score: _abschlussFuerStand(stand).ergebnis,
    ));
    await _rekordeSchreiben();
    if (!mounted) return;
    // Nur nachtragen, wenn die Rekord-Feier noch sichtbar ist: der neue
    // Rekord steht schon im lokalen Vergleich (kein Flackern).
    if (_abschlussOffen) setState(() => _letzterRekord = neu);
  }

  /// SD-07: Ist dieses Ergebnis ein neuer Rekord — OHNE Datei-Ein-/Ausgabe.
  /// Der lokale Vergleich benutzt dasselbe Kriterium wie das Rekordbuch.
  bool _lokalerRekord(Spielstand stand) {
    final id = _szenarioIdFuer(stand);
    final alt = _rekorde.fuerSzenario(id, stand.seed);
    return alt.istNeuerRekord(
      _sterneFuerStand(stand).anzahl,
      _abschlussFuerStand(stand).ergebnis,
    );
  }

  /// SD-07: Die Sterne eines beendeten Standes (aus Report und Firma).
  Sterne _sterneFuerStand(Spielstand stand) {
    final report = _abschlussFuerStand(stand);
    return Sterne.ausReport(
      imPlus: report.imPlus,
      insolvent: stand.firmaWiederherstellen().insolvent,
      ohneVerzug: report.verzugTage <= 0,
      qualitaet: report.endQualitaet,
    );
  }

  /// SD-07: Das Szenario zu einem Stand — ueber Art und Periode, sonst die
  /// Kennung der Art als Rueckfall. So bleibt die Zuordnung stabil, ohne
  /// dass der Spielstand eine eigene Szenario-Spalte braucht.
  String _szenarioIdFuer(Spielstand stand) {
    for (final s in SzenarioKatalog.alle) {
      if (s.art == stand.projektart && s.projektTage == stand.projektTage) {
        return s.id;
      }
    }
    return 'art-${stand.projektart.name}';
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Commit & Co.',
        debugShowCheckedModeBanner: false,
        scrollBehavior: const MaterialScrollBehavior().copyWith(
          dragDevices: const {
            PointerDeviceKind.touch,
            PointerDeviceKind.mouse,
            PointerDeviceKind.trackpad,
            PointerDeviceKind.stylus,
          },
        ),
        // ZUG-01: Solange Farbrollen nicht vollständig aufgeteilt sind,
        // startet die App fest im dunklen Modus (ThemeMode.dark).
        theme: markenThemeHell(),
        darkTheme: markenThemeDunkel(),
        themeMode: ThemeMode.dark,
        // UI-10: Die Systemschrift folgt der Systemeinstellung BIS 130 %.
        // Der Deckel sitzt in EINEM Builder ueber der ganzen App — so gilt
        // er fuer jeden Screen, ohne dass ihn eine Ansicht kennen muss.
        builder: (context, child) {
          final mq = MediaQuery.of(context);
          return MediaQuery(
            data: mq.copyWith(textScaler: gedeckelteTextskala(mq.textScaler)),
            child: child ?? const SizedBox.shrink(),
          );
        },
        // Builder: liefert einen Kontext INNERHALB der MaterialApp.
        // Ohne ihn zeigt "context" auf CommitCoApp, also auf ein Widget
        // OBERHALB des Navigators. Navigator.of() wirft dann
        // "does not include a Navigator" — der Start-Knopf tut nichts.
        // (Regression v0.1.3: beim Zusammenfuehren ging der Builder verloren.)
        home: Builder(
          builder: (context) {
            // 1. PROF-01 (P1): Marken-Splash. Er laeuft EINMAL und meldet
            //    sich danach; reine Anzeige, kein Spielzustand.
            if (_splashLaeuft) {
              return SplashAnsicht(
                onFertig: () => setState(() => _splashLaeuft = false),
              );
            }
            // 2. Noch am Laden: schlanker Ladezustand statt Flackern.
            if (!_geladen) {
              return const Scaffold(
                body: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: Abstaende.l),
                      Text('Spielstand wird geladen …'),
                    ],
                  ),
                ),
              );
            }
            // 3a. PROF-01 (P2): Der Einstieg ist IMMER das Hauptmenue.
            //     Kein stiller Auto-Start mehr — der Spieler waehlt aktiv.
            if (_imHauptmenue) {
              return _baueHauptmenue(context);
            }
            // 3b. SE-06 / VK-03: Ein BEENDETER Stand — Zurück führt ins Menü.
            if (_abschlussOffen && _beendeterStand != null) {
              return PopScope(
                canPop: false,
                onPopInvokedWithResult: (didPop, _) {
                  if (didPop) return;
                  setState(() {
                    _abschlussOffen = false;
                    _imHauptmenue = true;
                  });
                },
                child: BeendetAnsicht(
                  report: _abschlussFuerStand(_beendeterStand!),
                  berater: _hauptmenueBerater,
                  onNeuesProjekt: _neuesSpielAusAbschluss,
                  onZurueck: () => setState(() {
                    _abschlussOffen = false;
                    _imHauptmenue = true;
                  }),
                  neuerRekord: _letzterRekord,
                ),
              );
            }
            // 3c. Gueltiger, laufender Stand: "Spiel fortsetzen" fuehrt
            //     hierher (kein Direkteinstieg ohne Menue-Wahl).
            if (_fortsetzbar && _direktimSpiel) {
              return SpielShell(
                konfig: _konfigAusStand(_stand!),
                spielstandSpeicher: _speicher,
                startStand: _stand,
                initialerAkademieFortschritt: _profil.akademie,
                onAkademieFortschrittGeaendert: (neu) {
                  _profil.akademie = neu;
                  _profilSpeicher.speichere(_profil);
                },
                einstellungen: ProfilEinstellungSpeicher(
                  _profil,
                  onGeaendert: () => _profilSpeicher.speichere(_profil),
                ),
                tokenSpeicher: _tokenSpeicher,
                metaSpeicher: ProfilMetaLoopSpeicher(
                  _profil,
                  onGeaendert: () => _profilSpeicher.speichere(_profil),
                ),
                onHauptmenue: () async {
                  setState(() {
                    _direktimSpiel = false;
                    _imHauptmenue = true;
                  });
                  await _standPruefen();
                },
                onNeuesSpiel: () => _neuesSpielAusShell(context),
                feedback: const SystemFeedbackKanal(),
              );
            }
            // 4. VK-03: Startauswahl besitzt ein eigenes PopScope, das zuerst
            //    Bedingungen/Unterschritte schließt und erst danach ins Menü
            //    zurückkehrt (kein doppeltes äußeres PopScope auf Android).
            return StartAuswahl(
              hatSpielstand: _fortsetzbar,
              laufendePartieBeschreibung: _fortsetzbar && _stand != null
                  ? 'Partie ‚${_stand!.firmenname}‘, Tag ${_stand!.tag}, '
                      '${formatGeld(_stand!.kapital)} – wirklich verwerfen?'
                  : null,
              onFortsetzen: _fortsetzbar ? () => _fortsetzen(context) : null,
              onStart: (k) => _oeffneSpiel(context, k),
              onHauptmenue: () => setState(() => _imHauptmenue = true),
              kampagne: _kampagne,
              rekorde: _rekorde,
            );
          },
        ),
      );

  /// Baut die SpielKonfiguration aus einem Stand — fuer den Direkteinstieg
  /// und das explizite Fortsetzen. Das Tutorial ist beim Fortsetzen vorbei.
  SpielKonfiguration _konfigAusStand(Spielstand stand) {
    final geladenePhasen = <ProzessPhase>{
      for (final name in stand.aktivePhasen)
        for (final p in ProzessPhase.values)
          if (p.name == name) p,
    };
    return SpielKonfiguration(
      firmenname: stand.firmenname,
      projektart: stand.projektart,
      projektTage: stand.projektTage,
      sprintTage: stand.sprintTage,
      startKapital: stand.startKapital,
      mitDailies: stand.mitDailies,
      mitTutorial: false,
      gefuehrterSprint: stand.gefuehrterSprint,
      seed: stand.seed,
      aktivePhasen: geladenePhasen.isNotEmpty
          ? geladenePhasen
          : const {
              ProzessPhase.planung,
              ProzessPhase.entwicklung,
              ProzessPhase.integration,
              ProzessPhase.kommunikation,
              ProzessPhase.finanz,
            },
    );
  }

  /// PROF-01 (P2): Baut das Hauptmenue aus dem aktuellen Zustand.
  ///
  /// Es zeigt nur, was moeglich ist:
  ///   * "Spiel fortsetzen" nur bei laufendem (fortsetzbarem) Stand,
  ///   * "Abschluss ansehen" nur bei einem BEENDETEN Stand (SE-06).
  ///
  /// Ein neuer Stand wird geladen, sobald einer da ist — die Schaltflaechen
  /// erscheinen also nach dem Laden von selbst.
  Widget _baueHauptmenue(BuildContext context) => Hauptmenue(
        laufendeFirma: _fortsetzbar ? _stand?.firmenname : null,
        ladeWarnung: _ladeWarnung,
        // WICHTIG: build liefert das Menue, solange `_imMenue == false`.
        // Jeder Menuepunkt, der NICHT auf eine gepushte Route fuehrt
        // (Fortsetzen/Abschluss tun das nicht), muss `_imMenue` mit
        // setzen — sonst bliebe `build` im Menue stehen und der Tap
        // haette keine Wirkung (Fortsetzen/Abschluss waren toter Klick).
        onFortsetzen: _fortsetzbar
            ? () => setState(() {
                  _imHauptmenue = false;
                  _direktimSpiel = true;
                })
            : null,
        onAbschluss: _beendeterStand != null
            ? () {
                final stand = _beendeterStand!;
                setState(() {
                  _imHauptmenue = false;
                  _abschlussOffen = true;
                  _letzterRekord = _lokalerRekord(stand);
                });
                _rekordAufnehmen(stand);
              }
            : null,
        onNeuesSpiel: () => setState(() => _imHauptmenue = false),
        onFreischaltungen: () => _oeffneFreischaltungen(context),
        // LRN-01: Der Lernziel-Katalog. Aus dem Menue OHNE laufende Partie —
        // der Katalog ist konstant und braucht kein Projekt.
        onLernziele: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => const LernzieleAnsicht(),
        )),
        // TR-01: Akademie als eigener Ort. Aus dem Menü mit spieleruebergreifendem Stand.
        onAkademie: () => _oeffneAkademie(context),
        onEinstellungen: () => _oeffneEinstellungen(context),
        // AN-01 / SPS-03: Der Analyse-Bereich. Zeigt die laufende oder letzte Partie
        // statt eines leeren Nullzustands.
        onAnalyse: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => AnalyseSeite(daten: _aktuelleAnalyseDaten()),
        )),
        onUeber: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => UeberAnsicht(
            version: versionText,
            commit: commitText,
          ),
        )),
      );

  /// SPS-03: Liefert Analyse-Daten der laufenden oder letzten beendeten Partie.
  AnalyseDaten _aktuelleAnalyseDaten() {
    final s = _stand ?? _beendeterStand;
    if (s != null) {
      return AnalyseDaten(
        firma: s.firmaWiederherstellen(),
        tag: s.tag,
      );
    }
    return AnalyseDaten.leer;
  }

  /// SPS-03: Oeffnet die Akademie mit dem profilweiten Lernfortschritt.
  void _oeffneAkademie(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => AkademieAnsicht(
        initialerFortschritt: _profil.akademie,
        onFortschrittGeaendert: (neu) {
          _profil.akademie = neu;
          _profilSpeicher.speichere(_profil);
        },
      ),
    ));
  }

  /// Oeffnet die Freischaltungen (Meta-Loop) als eigene Seite.
  void _oeffneFreischaltungen(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => FreischaltungenAnsicht(
        speicher: ProfilMetaLoopSpeicher(
          _profil,
          onGeaendert: () => _profilSpeicher.speichere(_profil),
        ),
      ),
    ));
  }

  /// Oeffnet die Einstellungen als eigene Seite mit persistentem Profil.
  void _oeffneEinstellungen(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => EinstellungenSeite(
        tokenSpeicher: _tokenSpeicher,
        berater: _hauptmenueBerater,
        onBeraterGeaendert: (b) {
          if (mounted) setState(() => _hauptmenueBerater = b);
        },
        einstellungen: ProfilEinstellungSpeicher(
          _profil,
          onGeaendert: () => _profilSpeicher.speichere(_profil),
        ),
      ),
    ));
  }

  /// Startet eine NEUE Partie: der alte Stand wird geloescht (sonst wuerde
  /// ein Neustart die alte Partie beim naechsten Mal wieder anbieten).
  Future<void> _oeffneSpiel(BuildContext context, SpielKonfiguration k) async {
    // Navigator VOR dem await greifen — sonst warnt der Analyzer zu Recht
    // ("BuildContext across async gaps").
    final navigator = Navigator.of(context);
    await _speicher.loesch();
    if (!mounted) return;
    setState(() => _stand = null);
    navigator.push(MaterialPageRoute(
      builder: (_) => SpielShell(
        konfig: k,
        spielstandSpeicher: _speicher,
        initialerAkademieFortschritt: _profil.akademie,
        onAkademieFortschrittGeaendert: (neu) {
          _profil.akademie = neu;
          _profilSpeicher.speichere(_profil);
        },
        einstellungen: ProfilEinstellungSpeicher(
          _profil,
          onGeaendert: () => _profilSpeicher.speichere(_profil),
        ),
        tokenSpeicher: _tokenSpeicher,
        metaSpeicher: ProfilMetaLoopSpeicher(
          _profil,
          onGeaendert: () => _profilSpeicher.speichere(_profil),
        ),
        onHauptmenue: () async {
          await _standPruefen();
          if (mounted) {
            setState(() {
              _direktimSpiel = false;
              _imHauptmenue = true;
            });
          }
          if (navigator.canPop()) {
            navigator.pop();
          }
        },
        onNeuesSpiel: () => _neuesSpielAusShell(context),
        // UI-09: Ton/Haptik im echten Spiel.
        feedback: const SystemFeedbackKanal(),
      ),
    ));
  }

  /// Setzt die gespeicherte Partie fort — mit derselben Shell, nur mit
  /// einem Initialzustand. Die Shell stellt daraus wieder her, statt
  /// frisch zu bauen.
  void _fortsetzen(BuildContext context) {
    final stand = _stand;
    if (stand == null) return;
    final navigator = Navigator.of(context);
    navigator.push(MaterialPageRoute(
      builder: (_) => SpielShell(
        konfig: _konfigAusStand(stand),
        spielstandSpeicher: _speicher,
        startStand: stand,
        initialerAkademieFortschritt: _profil.akademie,
        onAkademieFortschrittGeaendert: (neu) {
          _profil.akademie = neu;
          _profilSpeicher.speichere(_profil);
        },
        einstellungen: ProfilEinstellungSpeicher(
          _profil,
          onGeaendert: () => _profilSpeicher.speichere(_profil),
        ),
        tokenSpeicher: _tokenSpeicher,
        metaSpeicher: ProfilMetaLoopSpeicher(
          _profil,
          onGeaendert: () => _profilSpeicher.speichere(_profil),
        ),
        onHauptmenue: () async {
          await _standPruefen();
          if (mounted) {
            setState(() {
              _direktimSpiel = false;
              _imHauptmenue = true;
            });
          }
          if (navigator.canPop()) {
            navigator.pop();
          }
        },
        onNeuesSpiel: () => _neuesSpielAusShell(context),
        // UI-09: Ton/Haptik im echten Spiel.
        feedback: const SystemFeedbackKanal(),
      ),
    ));
  }

  /// Aus dem laufenden Spiel heraus: "Neues Spiel" — Stand verwerfen und
  /// VK-04: direkt in die Startauswahl.
  Future<void> _neuesSpielAusShell(BuildContext context) async {
    final navigator = Navigator.of(context);
    await _speicher.loesch();
    if (!mounted) return;
    setState(() {
      _stand = null;
      _direktimSpiel = false;
      _abschlussOffen = false;
      _imHauptmenue = false;
    });
    if (navigator.canPop()) {
      navigator.pop();
    }
  }

  /// SE-06: Aus dem Abschluss eines BEENDETEN Standes heraus "Neues
  /// Projekt": den Stand verwerfen und VK-04: direkt in die Startauswahl.
  Future<void> _neuesSpielAusAbschluss() async {
    await _speicher.loesch();
    if (!mounted) return;
    setState(() {
      _stand = null;
      _beendeterStand = null;
      _abschlussOffen = false;
      _direktimSpiel = false;
      _imHauptmenue = false;
    });
  }
}

/// ARC-04: Freundliche Fehlerkarte statt grauer Fläche.
class FehlerKarteWidget extends StatelessWidget {
  final FlutterErrorDetails details;

  const FehlerKarteWidget({super.key, required this.details});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Farben.flaeche0,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(Abstaende.l),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 480),
            padding: const EdgeInsets.all(Abstaende.l),
            decoration: BoxDecoration(
              color: Farben.flaeche1,
              borderRadius: BorderRadius.circular(Radien.mittel_),
              border: Border.all(color: Farben.gefahr),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.error_outline, color: Farben.gefahr, size: 28),
                    SizedBox(width: Abstaende.s),
                    Expanded(
                      child: Text(
                        'Etwas ist schiefgelaufen – Spielstand ist gesichert',
                        style: TextStyle(
                          color: Farben.textPrimaer,
                          fontWeight: FontWeight.bold,
                          fontSize: typoText,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Abstaende.m),
                Text(
                  details.exceptionAsString(),
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Farben.textSekundaer,
                    fontSize: typoTextKlein,
                  ),
                ),
                const SizedBox(height: Abstaende.l),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    SpielKnopf.kompakt(
                      beschriftung: 'Fehler kopieren',
                      rolle: KnopfRolle.sekundaer,
                      onDruck: () {
                        Clipboard.setData(
                            ClipboardData(text: details.toString()));
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
