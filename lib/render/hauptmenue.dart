// Hauptmenü — der neue Einstieg nach dem Splash (PROF-01 / P2).
//
// WARUM EIN MENÜ:
//   Vorher sprang die App direkt in die Startauswahl (oder sogar direkt
//   ins laufende Spiel). Das fühlte sich nach Prototyp an. Das Menü bündelt
//   die Wege an EINEN Ort und macht daraus ein Spiel:
//     Neues Spiel        -> bestehende StartAuswahl (Kette bleibt)
//     Spiel fortsetzen   -> NUR wenn ein offener Spielstand existiert
//     Abschluss ansehen  -> NUR wenn ein beendeter Stand vorliegt (SE-06)
//     Freischaltungen    -> Meta-Loop sichtbar gemacht
//     Einstellungen      -> bestehende SettingsSkin
//     Über / Version     -> Name, Version, kurzer Zweck
//
// DETERMINISMUS (SIM-01):
//   Das Menü liest nur Zustand (gibt es einen Stand?) und ruft Callbacks.
//   Es rechnet nichts und zieht keine Zeit in die Spiel-Konfiguration. Der
//   Spielstart erfolgt ausschließlich durch eine aktive Wahl.
//
// KEIN UI-PAKET: große Material-Kacheln (Icons aus Material), keine
// Chart-/UI-Bibliothek.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/fehler_protokoll.dart';
import 'marke.dart';
import '../ui/tokens/tokens.dart';
import 'splash.dart';
import 'version.dart';

/// Ein Menü-Eintrag: großes Icon, Titel, erklärender Untertitel.
///
/// AV-07: Die Kachel traegt ein Semantics-Label (Titel + Untertitel). Das
/// Icon ist ein Funktionsbild (z. B. „Neues Spiel") und braucht deshalb ein
/// Label, nicht nur ein Piktogramm. Nicht wählbare Kacheln werden als
/// deaktiviert markiert — statt sie fuer Screenreader „anklickbar" zu lassen.
class MenueKachel extends StatelessWidget {
  final IconData icon;
  final String titel;
  final String untertitel;
  final VoidCallback? onTap;
  final Color akzent;
  final Key? kachelKey;
  final bool isHero;

  const MenueKachel({
    super.key,
    required this.icon,
    required this.titel,
    required this.untertitel,
    required this.onTap,
    this.akzent = Marke.blau,
    this.kachelKey,
    this.isHero = false,
  });

  @override
  Widget build(BuildContext context) {
    final aktiv = onTap != null;
    return Semantics(
      // AV-07: Titel + Untertitel als EIN Label — das Icon allein sagt einem
      // Screenreader nichts. `button`/`enabled` beschreiben die Rolle.
      label: '$titel. $untertitel',
      button: true,
      enabled: aktiv,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: isHero ? 7 : 4),
        child: Material(
          color: Farben.transparent,
          borderRadius: BorderRadius.circular(Radien.mittel_),
          child: InkWell(
            key: kachelKey,
            borderRadius: BorderRadius.circular(Radien.mittel_),
            onTap: onTap,
            child: Container(
              decoration: BoxDecoration(
                gradient: isHero
                    ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color.alphaBlend(
                            akzent.withValues(alpha: 0.14),
                            Marke.karteHoch,
                          ),
                          Marke.kartenFlaeche,
                        ],
                      )
                    : null,
                color: isHero ? null : Marke.kartenFlaeche,
                borderRadius: BorderRadius.circular(Radien.mittel_),
                border: Border.all(
                  color: isHero
                      ? akzent.withValues(alpha: 0.65)
                      : Marke.rahmen.withValues(alpha: 0.85),
                  width: isHero ? 1.5 : 1.0,
                ),
                boxShadow: isHero
                    ? Tiefe.schwebend.schattenListe
                    : Tiefe.karte.schattenListe,
              ),
              child: Opacity(
                opacity: aktiv ? 1.0 : 0.45,
                child: Padding(
                  padding: EdgeInsets.symmetric(
                      horizontal: 16, vertical: isHero ? 18 : 12),
                  child: Row(
                    children: [
                      // AV-07: Das Funktionsbild ist ohne Label nur Dekoration.
                      ExcludeSemantics(
                        child: Container(
                          width: isHero ? 52 : 44,
                          height: isHero ? 52 : 44,
                          decoration: BoxDecoration(
                            color:
                                akzent.withValues(alpha: isHero ? 0.22 : 0.14),
                            borderRadius: BorderRadius.circular(Radien.mittel_),
                            border: Border.all(
                              color: akzent.withValues(alpha: 0.35),
                            ),
                          ),
                          child:
                              Icon(icon, color: akzent, size: isHero ? 28 : 24),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              titel,
                              style: TextStyle(
                                color: Farben.textPrimaer,
                                fontSize: isHero ? typoUeberschrift : typoText,
                                fontWeight:
                                    isHero ? FontWeight.w700 : FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              untertitel,
                              style: const TextStyle(
                                color: Farben.textSekundaer,
                                fontSize: typoBestandFliess,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right,
                        color: isHero ? akzent : Farben.textGedaempft,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Das Hauptmenü. Es kennt keine Engine — nur Zustand und Callbacks.
class Hauptmenue extends StatelessWidget {
  /// "Neues Spiel": führt in die bestehende Startauswahl.
  final VoidCallback onNeuesSpiel;

  /// "Spiel fortsetzen": nur sichtbar, wenn ein offener Stand existiert.
  final VoidCallback? onFortsetzen;

  /// SE-06: "Abschluss ansehen": nur sichtbar, wenn ein BEENDETER Stand
  /// vorliegt. Der Abschluss wird jetzt aktiv aus dem Menü geöffnet statt
  /// still beim Start — der Fluss bleibt, der Einstieg ist nur bewusst.
  final VoidCallback? onAbschluss;

  /// Die Einstellungen (bestehende SettingsSkin bzw. Spiel-Settings).
  final VoidCallback? onEinstellungen;

  /// "Über / Version".
  final VoidCallback? onUeber;

  /// AN-01: Der Analyse-Bereich mit allen zwoelf Graphen.
  final VoidCallback? onAnalyse;

  /// Die Freischaltungen (Meta-Loop sichtbar).
  final VoidCallback? onFreischaltungen;

  /// LRN-01: Der Lernziel-Katalog — was das Spiel lehren will.
  final VoidCallback? onLernziele;

  /// TR-01: Akademie als eigener Ort (Lernpfad, Schulung & Training).
  final VoidCallback? onAkademie;

  /// Der Firmenname des laufenden Standes — als dezenter Hinweis.
  final String? laufendeFirma;

  /// AV-04: Klartext-Meldung, wenn ein gespeicherter Stand NICHT geladen
  /// wurde (unbekannte/zu neue Schemaversion oder kaputter Text). Leer =
  /// kein Konflikt. Sie wird als Hinweis-Banner gezeigt — kein stilles
  /// Verwerfen.
  final String? ladeWarnung;

  /// Versionstext für Fußzeile/Über-Kachel.
  final String version;

  const Hauptmenue({
    super.key,
    required this.onNeuesSpiel,
    this.onFortsetzen,
    this.onAbschluss,
    this.onEinstellungen,
    this.onUeber,
    this.onAnalyse,
    this.onFreischaltungen,
    this.onLernziele,
    this.onAkademie,
    this.laufendeFirma,
    this.ladeWarnung,
    this.version = appVersion,
  });

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Marke.hintergrund,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              // KALIBRIERUNG 2026-10-15 (Welle 39): EINE scrollbare Spalte
              // statt einer LAZY `ListView`. WARUM: die ListView baut nur die
              // Kacheln, die gerade in den Bildschirm passen — die letzte
              // Kachel „Über / Version" existierte im Baum deshalb GAR NICHT
              // (Menue-Pruefungen und Screenreader fanden sie nicht). Das
              // Menue hat acht feste Eintraege; sie alle zu bauen kostet
              // nichts und macht das Menue vollstaendig erfassbar.
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Kopf mit Marken-Logo und Name auf weichem Studio-Schein.
                    Container(
                      padding:
                          const EdgeInsets.symmetric(vertical: Abstaende.s),
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          colors: [
                            Marke.blau.withValues(alpha: 0.12),
                            Farben.transparent,
                          ],
                          radius: 1.1,
                        ),
                      ),
                      child: const Column(
                        children: [
                          Center(child: MarkenMotiv(groesse: 78)),
                          SizedBox(height: 14),
                          Center(
                            child: Text(
                              'Commit & Co.',
                              style: TextStyle(
                                color: Farben.textPrimaer,
                                fontSize: typoTitel,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: Abstaende.xs),
                    Center(
                      child: Text(
                        laufendeFirma == null
                            ? 'Euer Repo ist eine Firma.'
                            : 'Laufende Partie: $laufendeFirma',
                        style: TextStyle(
                          color: Marke.blau.withValues(alpha: 0.85),
                          fontSize: typoLabel,
                        ),
                      ),
                    ),
                    const SizedBox(height: Abstaende.xl),

                    // AV-04: Ein NICHT geladener Stand wird hier KLAR gemeldet.
                    if (ladeWarnung != null && ladeWarnung!.isNotEmpty)
                      Container(
                        key: const Key('menue-lade-warnung'),
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(Abstaende.m),
                        decoration: BoxDecoration(
                          color: Marke.kartenFlaeche,
                          borderRadius: BorderRadius.circular(Radien.mittel),
                          border: Border.all(color: Marke.hinweis),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.warning_amber_rounded,
                                color: Marke.hinweis, size: 18),
                            const SizedBox(width: Abstaende.s),
                            Expanded(
                              child: Text(
                                ladeWarnung!,
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: typoMikro),
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Die Wege. Fortsetzen/Abschluss nur, wenn es etwas gibt —
                    // so sieht der Spieler sofort, was möglich ist.
                    // UX-12: Fortsetzen bzw. Neues Spiel als Hauptkachel gewichten.
                    if (onFortsetzen != null)
                      MenueKachel(
                        kachelKey: const Key('menue-fortsetzen'),
                        icon: Icons.play_arrow_rounded,
                        titel: 'Spiel fortsetzen',
                        untertitel: 'Weitermachen, wo ihr aufgehört habt',
                        akzent: Marke.gruen,
                        isHero: true,
                        onTap: onFortsetzen,
                      ),
                    if (onAbschluss != null)
                      MenueKachel(
                        kachelKey: const Key('menue-abschluss'),
                        icon: Icons.emoji_events_rounded,
                        titel: 'Abschluss ansehen',
                        untertitel: 'Das Ergebnis der letzten Partie',
                        akzent: Marke.hinweis,
                        onTap: onAbschluss,
                      ),
                    MenueKachel(
                      kachelKey: const Key('menue-neues-spiel'),
                      icon: Icons.add_circle_outline_rounded,
                      titel: 'Neues Spiel',
                      untertitel: 'Projektart, Zeit und Team wählen',
                      isHero: onFortsetzen == null,
                      akzent: Marke.blau,
                      onTap: onNeuesSpiel,
                    ),
                    MenueKachel(
                      kachelKey: const Key('menue-akademie'),
                      icon: Icons.school_rounded,
                      titel: 'Akademie',
                      untertitel: 'Code-Reviews, Lernpfad und freies Training',
                      akzent: Marke.hinweis,
                      onTap: onAkademie,
                    ),
                    MenueKachel(
                      kachelKey: const Key('menue-freischaltungen'),
                      icon: Icons.lock_open_rounded,
                      titel: 'Freischaltungen',
                      untertitel: 'Euer Fortschritt über Partien hinweg',
                      akzent: Marke.meta,
                      onTap: onFreischaltungen,
                    ),
                    MenueKachel(
                      kachelKey: const Key('menue-lernziele'),
                      icon: Icons.track_changes_rounded,
                      titel: 'Lernziele',
                      untertitel:
                          'Was dieses Spiel lehrt und woran ihr es ablest',
                      akzent: Marke.gruen,
                      onTap: onLernziele,
                    ),
                    MenueKachel(
                      kachelKey: const Key('menue-einstellungen'),
                      icon: Icons.settings_outlined,
                      titel: 'Einstellungen',
                      untertitel: 'Berater, Verbindung und Tempo',
                      onTap: onEinstellungen,
                    ),
                    MenueKachel(
                      kachelKey: const Key('menue-analyse'),
                      icon: Icons.insights_rounded,
                      titel: 'Analyse',
                      untertitel: 'Alle Graphen: Geld, Arbeit, Entscheidungen',
                      akzent: Marke.blau,
                      onTap: onAnalyse,
                    ),
                    MenueKachel(
                      kachelKey: const Key('menue-ueber'),
                      icon: Icons.info_outline_rounded,
                      titel: 'Über / Version',
                      untertitel: 'Commit & Co. $version',
                      akzent: Colors.white70,
                      onTap: onUeber,
                    ),
                    const SizedBox(height: 18),
                    Center(
                      child: Text(
                        'Commit & Co. · $version',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.35),
                          fontSize: typoMetaHalbfein,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

/// Leichte "Über"-Seite: Name, Version, Commit, Zweck. Kein Netz, keine Daten.
///
/// AV-05: Zusaetzlich zur Version wird der COMMIT gezeigt (per --dart-define
/// eingebettet, sonst der ehrliche Platzhalter). Beides kommt aus version.dart.
class UeberAnsicht extends StatelessWidget {
  final String version;
  final String commit;
  const UeberAnsicht({
    super.key,
    this.version = appVersion,
    this.commit = commitUnbekannt,
  });

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Marke.hintergrund,
        appBar: AppBar(
          backgroundColor: Marke.kartenFlaeche,
          title: const Text('Über / Version'),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(Abstaende.xl),
              children: [
                const Center(child: MarkenMotiv(groesse: 84)),
                const SizedBox(height: 18),
                const Center(
                  child: Text(
                    'Commit & Co.',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Center(
                  child: Text(
                    'Version $version',
                    key: const Key('ueber-version'),
                    style: const TextStyle(
                        color: Colors.white70, fontSize: typoLabel),
                  ),
                ),
                const SizedBox(height: Abstaende.xs),
                Center(
                  child: Text(
                    'Commit $commit',
                    key: const Key('ueber-commit'),
                    style: const TextStyle(
                        color: Colors.white38, fontSize: typoMikro),
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  'Ein Aufbauspiel über Software-Teams: Aus eurem Repository '
                  'wird eine Firma. Ihr plant Sprints, verteilt Kapazität, '
                  'schätzt Aufwände und bringt ein Projekt bis zum Release — '
                  'mit deterministischen Regeln, ehrlichem Feedback und '
                  'nachvollziehbaren Kennzahlen.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.75),
                    fontSize: 13.5,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 24),
                const Divider(color: Farben.rahmen),
                const SizedBox(height: 12),

                // BAU-03: Datenschutz
                ListTile(
                  key: const Key('ueber-datenschutz-knopf'),
                  contentPadding: EdgeInsets.zero,
                  leading:
                      const Icon(Icons.shield_outlined, color: Farben.erfolg),
                  title: const Text(
                    'Datenschutzerklärung',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: typoTextKlein,
                        fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    '100% lokal, kein Tracking. Beraterdaten nur auf Wunsch.',
                    style:
                        TextStyle(color: Colors.white54, fontSize: typoMikro),
                  ),
                  trailing:
                      const Icon(Icons.chevron_right, color: Colors.white38),
                  onTap: () => _zeigeDatenschutzDialog(context),
                ),

                // BAU-05: Lizenzen & Schriften
                ListTile(
                  key: const Key('lizenzen-oeffnen-knopf'),
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.font_download_outlined,
                      color: Farben.akzent),
                  title: const Text(
                    'Lizenzen & Schriftarten',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: typoTextKlein,
                        fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'JetBrains Mono (SIL OFL 1.1) & Open-Source-Lizenzen.',
                    style:
                        TextStyle(color: Colors.white54, fontSize: typoMikro),
                  ),
                  trailing:
                      const Icon(Icons.chevron_right, color: Colors.white38),
                  onTap: () {
                    showLicensePage(
                      context: context,
                      applicationName: 'Commit & Co.',
                      applicationVersion: version,
                    );
                  },
                ),

                // ARC-04: Fehlerprotokoll
                ListTile(
                  key: const Key('fehler-kopieren-knopf'),
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.bug_report_outlined,
                      color: Farben.warnung),
                  title: Text(
                    'Fehlerprotokoll (${fehlerProtokoll.anzahl} erfasst)',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: typoTextKlein,
                        fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Letzte 50 Fehler zur Diagnose in die Zwischenablage kopieren.',
                    style:
                        TextStyle(color: Colors.white54, fontSize: typoMikro),
                  ),
                  trailing:
                      const Icon(Icons.copy, color: Colors.white38, size: 20),
                  onTap: () async {
                    final text = fehlerProtokoll.alsText();
                    await Clipboard.setData(ClipboardData(text: text));
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          fehlerProtokoll.istLeer
                              ? 'Keine Fehler protokolliert.'
                              : 'Fehlerprotokoll in die Zwischenablage kopiert!',
                        ),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      );

  static void _zeigeDatenschutzDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Marke.kartenFlaeche,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radien.mittel_),
          side: const BorderSide(color: Farben.rahmen),
        ),
        title: const Text(
          'Datenschutz & Datensicherheit',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '• Reine Offline-Nutzung: Sämtliche Spieldaten, Notizen und Fortschritte verbleiben auf Ihrem Gerät.\n'
                '• Kein Tracking, keine Werbung, keine externen Analyse-Dienste.\n'
                '• Berater-Netzwerkzugriff: Nur wenn Sie ausdrücklich einen KI-Endpunkt konfigurieren, wird die aktuelle Spielsituation verschlüsselt (HTTPS) dorthin übertragen. Es werden keine personenbezogenen Daten übermittelt.\n'
                '• Vollständige Angaben siehe docs/datenschutz.md.',
                style: TextStyle(
                    color: Colors.white70, fontSize: typoLabel, height: 1.4),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            child: const Text('Schließen', style: TextStyle(color: Marke.blau)),
            onPressed: () => Navigator.of(ctx).pop(),
          ),
        ],
      ),
    );
  }
}
