// Menü-Seiten: Einstellungen und Freischaltungen (PROF-01 / P2).
//
// WARUM EINE EIGENE DATEI:
//   Das Menü führt zu zwei Seiten, die NICHT die SpielShell brauchen:
//     * Einstellungen   — dieselbe [SettingsSkin] wie im Spiel, hier ohne
//                         laufende Firma (reine Konfiguration).
//     * Freischaltungen — macht den bestehenden Meta-Loop sichtbar
//                         ([MetaLoop] aus spiel_dynamik.dart).
//
// DETERMINISMUS (SIM-01):
//   Beide Seiten lesen/schreiben nur Konfiguration bzw. Meta-Punkte. Beide
//   rechnen NICHT am laufenden Spiel und ziehen keine Zeit in die
//   Spiel-Konfiguration. Der Freischalt-Pfad ist zudem ausdrücklich als
//   reiner Kern gebaut und headless getestet.
//
// KEIN UI-PAKET: Material-Icons, sonst nichts.

import 'package:flutter/material.dart';

import '../core/berater.dart';
import '../core/lernziele.dart';
import '../core/perspektive.dart';
import '../core/spiel_dynamik.dart';
import '../spiel/spiel_shell_einstellungen.dart'
    show BarrierefreiheitKarte, DatenschutzKarte;
import 'llm_http_transport.dart';
import 'marke.dart';
import '../ui/tokens/tokens.dart';
import '../ui/komponenten/komponenten.dart';
import 'settings_skin.dart';
import 'token_speicher.dart';

/// Die Einstellungen als Menü-Seite: [SettingsSkin] in einem Scaffold mit
/// AppBar. Der Berater bleibt der lokale (kein Netz) — dieselbe Trennung
/// wie im Spiel; die Seite reicht nur Speicher/Transport durch.
class EinstellungenSeite extends StatelessWidget {
  final EinstellungSpeicher? einstellungen;
  final TokenSpeicher? tokenSpeicher;
  final Berater? berater;
  final void Function(Berater)? onBeraterGeaendert;

  const EinstellungenSeite({
    super.key,
    this.einstellungen,
    this.tokenSpeicher,
    this.berater,
    this.onBeraterGeaendert,
  });

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Marke.hintergrund,
        appBar: AppBar(
          backgroundColor: Marke.kartenFlaeche,
          title: const Text('Einstellungen'),
        ),
        body: SettingsSkin(
          speicher: tokenSpeicher ?? NurImSpeicher(),
          einstellungen: einstellungen,
          berater: berater ?? const LokalerBerater(),
          transport: const HttpLlmTransport(),
          onBeraterGeaendert: onBeraterGeaendert,
          zusatzKarten: const [
            BarrierefreiheitKarte(),
            DatenschutzKarte(),
          ],
        ),
      );
}

/// Die Lernziele (LRN-01): zeigt den Katalog aus `core/lernziele.dart`.
///
/// WARUM DIESE SEITE: Der Katalog darf kein toter Kern sein. Er ist die
/// Absicht des Spiels — welches Lernziel an welcher Mechanik haengt und
/// woran der Lernende den Effekt abliest. Diese Seite macht ihn sichtbar:
/// aus dem Menue erreichbar, ohne laufende Partie (wie die Freischaltungen).
///
/// SIM-01: reine Anzeige eines konstanten Katalogs, kein Random, kein Datum.
class LernzieleAnsicht extends StatelessWidget {
  /// Optionaler Filter: nur Ziele EINER Mechanik (z. B. aus einer Station).
  final Mechanik? mechanik;

  const LernzieleAnsicht({super.key, this.mechanik});

  List<Lernziel> get _ziele => mechanik == null
      ? LernzielKatalog.alle
      : LernzielKatalog.fuerMechanik(mechanik!);

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Marke.hintergrund,
        appBar: AppBar(
          backgroundColor: Marke.kartenFlaeche,
          title: const Text('Lernziele'),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
              children: [
                Text(
                  'Was dieses Spiel lehrt, an welcher Mechanik es erfahrbar '
                  'wird und woran ihr es ablest.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.6),
                    fontSize: typoBestandFliess,
                  ),
                ),
                const SizedBox(height: Abstaende.l),
                for (final z in _ziele) _karte(z),
              ],
            ),
          ),
        ),
      );

  Widget _karte(Lernziel z) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Marke.kartenFlaeche,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: Marke.blau.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(Radien.klein_),
                    ),
                    child: Text(
                      z.id,
                      style: const TextStyle(
                        color: Marke.blau,
                        fontSize: typoMetaHalbfein,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: Abstaende.s),
                  Expanded(
                    child: Text(
                      z.titel.isEmpty
                          ? z.titel
                          : '${z.titel[0].toUpperCase()}${z.titel.substring(1)}',
                      style: const TextStyle(
                        color: Farben.textPrimaer,
                        fontSize: typoTextKlein,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: Abstaende.xs),
                  Container(
                    key: Key('lernziel-rolle-${z.id}'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: Abstaende.s,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Farben.flaeche3,
                      borderRadius: BorderRadius.circular(Radien.klein_),
                    ),
                    child: Text(
                      'Rolle: ${PerspektivenKatalog.fuer(PerspektivenKatalog.rolleFuerLernziel(z.id)).kuerzel}',
                      style: const TextStyle(
                        color: Farben.akzent,
                        fontSize: typoMetaFein,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                z.situation,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: typoBestandFliess,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Kennzahl: ${z.kennzahl.bezeichnung}',
                style: TextStyle(
                  color: Marke.gruen.withValues(alpha: 0.85),
                  fontSize: typoMikro,
                ),
              ),
            ],
          ),
        ),
      );
}

/// Die Freischaltungen: zeigt Punktestand und Upgrades des Meta-Loops.
///
/// Der Speicher ist standardmaessig ein In-Memory-Speicher ([DynamikSpeicherImSpeicher]):
/// derselbe Vertrag wie der Meta-Loop-Test, kein Plugin. Persistenz über
/// App-Neustarts hinweg braucht eine Plattform-Ablage — die ist ein eigener
/// Schritt (wie beim Spielstand), hier NICHT vorweggenommen.
class FreischaltungenAnsicht extends StatefulWidget {
  /// Optionaler Speicher — Tests reichen einen eigenen herein.
  final PersistenzSchnittstelle? speicher;

  const FreischaltungenAnsicht({super.key, this.speicher});

  @override
  State<FreischaltungenAnsicht> createState() => _FreischaltungenAnsichtState();
}

class _FreischaltungenAnsichtState extends State<FreischaltungenAnsicht> {
  late final MetaLoop _meta = MetaLoop(
    widget.speicher ?? DynamikSpeicherImSpeicher(),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Marke.hintergrund,
        appBar: AppBar(
          backgroundColor: Marke.kartenFlaeche,
          title: const Text('Freischaltungen'),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
              children: [
                // Punktestand — die „Währung" des Meta-Loops.
                Container(
                  padding: const EdgeInsets.all(Abstaende.l),
                  decoration: BoxDecoration(
                    color: Marke.kartenFlaeche,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.stars_rounded,
                          color: Marke.hinweis, size: 28),
                      const SizedBox(width: Abstaende.m),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Punkte',
                              style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: typoBestandFliess),
                            ),
                            Text(
                              '${_meta.punkte}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: Abstaende.l),
                Text(
                  'Upgrades für den nächsten Lauf',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.6),
                    fontSize: typoBestandFliess,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: Abstaende.s),
                for (final f in MetaLoop.standard()) _karte(f),
              ],
            ),
          ),
        ),
      );

  Widget _karte(Freischaltung f) {
    final frei = _meta.istFrei(f.id);
    final bezahlbar = _meta.punkte >= f.kostenPunkte;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Marke.kartenFlaeche,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: frei
                ? Marke.gruen.withValues(alpha: 0.5)
                : Colors.white.withValues(alpha: 0.06),
          ),
        ),
        child: Row(
          children: [
            Icon(
              frei ? Icons.lock_open_rounded : Icons.lock_outline_rounded,
              color: frei ? Marke.gruen : Colors.white54,
              size: 22,
            ),
            const SizedBox(width: Abstaende.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    f.titel,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    f.beschreibung,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.6),
                      fontSize: typoBestandFliess,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: Abstaende.s),
            if (frei)
              const Text(
                'Frei',
                style: TextStyle(
                  color: Marke.gruen,
                  fontSize: typoBestandFliess,
                  fontWeight: FontWeight.w600,
                ),
              )
            else
              SpielKnopf.kompakt(
                key: Key('freischaltung-kaufen-${f.id}'),
                beschriftung: '${f.kostenPunkte} P',
                rolle: KnopfRolle.sekundaer,
                onDruck: bezahlbar
                    ? () => setState(() => _meta.schalteFrei(f))
                    : null,
              ),
          ],
        ),
      ),
    );
  }
}
