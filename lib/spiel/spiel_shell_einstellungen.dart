// R4-SON-02 (Variante b): Die EINSTELLUNGEN der Spiel-Shell — die Ansicht
// selbst sowie die drei Zusatz-Karten (Datenschutz, Gruendung, Simulations-
// modus) und der "Neues Spiel"-Streifen.
//
// WARUM AUSGELAGERT:
//   spiel_shell.dart bleibt die State-Datei; die Ansichten werden bewusst
//   getrennt (Weg b). Die Klasse bekommt eine explizite Wert-/Callback-API:
//   nur die Werte als Konstruktor-Parameter und die Aktionen als Callbacks.
//   Die setState-Logik bleibt im _SpielShellState.
//
// VERHALTEN BITGLEICH: derselbe Aufbau, nur als eigenes Widget parametrisiert.

import 'package:flutter/material.dart';

import '../core/barrierefreiheit.dart';
import '../core/berater.dart';
import '../core/llm_transport.dart';
import '../core/tarif.dart';
import '../render/marke.dart';
import '../ui/komponenten/komponenten.dart';
import '../ui/tokens/tokens.dart';
import '../render/settings_skin.dart';
import '../render/token_speicher.dart';
import 'spiel_shell_overlays.dart' show UnterKopf;

/// #114: Die Einstellungen als eigene Ansicht. Der Berater wird (falls
/// konfiguriert) an den Abschluss weitergereicht.
class SpielShellEinstellungenAnsicht extends StatelessWidget {
  final TokenSpeicher tokenSpeicher;
  final EinstellungSpeicher einstellungen;
  final Berater berater;
  final LlmTransport llmTransport;

  /// Ist der "Neues Spiel"-Weg da (Callback gesetzt)?
  final bool mitNeuesSpiel;

  final void Function(Berater b) onBeraterGeaendert;
  final VoidCallback onZurueck;
  final VoidCallback onNeuesSpiel;
  final VoidCallback? onHauptmenue;
  final VoidCallback onSimulationModusOeffnen;

  const SpielShellEinstellungenAnsicht({
    super.key,
    required this.tokenSpeicher,
    required this.einstellungen,
    required this.berater,
    required this.llmTransport,
    required this.mitNeuesSpiel,
    required this.onBeraterGeaendert,
    required this.onZurueck,
    required this.onNeuesSpiel,
    this.onHauptmenue,
    required this.onSimulationModusOeffnen,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        UnterKopf(titel: 'Einstellungen', onZurueck: onZurueck),
        Expanded(
          child: SettingsSkin(
            speicher: tokenSpeicher,
            einstellungen: einstellungen,
            berater: berater,
            transport: llmTransport,
            onBeraterGeaendert: onBeraterGeaendert,
            // GP-PAY-10/05: Die "keine Ueberwachung"-Zusage und das
            // Gruendungs-Angebot werden IN den SettingsSkin-Listenkopf
            // gehaengt (kein verschachteltes Scrollable).
            zusatzKarten: [
              const BarrierefreiheitKarte(),
              const DatenschutzKarte(),
              // AN-03: Der eigene Simulations-MODUS ist aus der Kopfzeile
              // ins Menue gewandert — hier findbar fuer Lehre und Neugier.
              SimulationModusKarte(onOeffnen: onSimulationModusOeffnen),
            ],
          ),
        ),
        // BUG-02: Sichtbarer Weg ins Hauptmenue und bewusster Weg fuer "Neues Spiel".
        Container(
          width: double.infinity,
          color: Marke.kartenFlaeche,
          padding: const EdgeInsets.all(10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (onHauptmenue != null) ...[
                SpielKnopf(
                  key: const Key('hauptmenue-knopf'),
                  beschriftung: 'Hauptmenü (Spielstand bleibt erhalten)',
                  icon: Icons.home,
                  rolle: KnopfRolle.sekundaer,
                  onDruck: onHauptmenue,
                ),
                if (mitNeuesSpiel) const SizedBox(height: 8),
              ],
              if (mitNeuesSpiel)
                SpielKnopf(
                  key: const Key('neues-spiel'),
                  beschriftung: 'Neues Spiel (Spielstand verwerfen)',
                  icon: Icons.restart_alt,
                  rolle: KnopfRolle.gefahr,
                  onDruck: onNeuesSpiel,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// AAA-QA-01: Die Karte fuer "Bewegung reduzieren".
///
/// WARUM HIER UND NICHT ALS KLASSISCHER SWITCH IM SettingsSkin:
///   Der SettingsSkin ist ein StatefulWidget mit einem eigenen Speicher;
///   der Bewegung-Schalter ist aber ein GLOBALER, beobachtbarer Wert
///   ([bewegungReduzieren]), den jede Animation lesen kann. Eine Karte, die
///   direkt an den [ValueNotifier] haengt, kann ihn setzen UND seinen
///   Zustand zeigen, ohne dass der Wert durch Widgets gereicht wird. Die
///   Optik folgt den bestehenden Karten dieser Datei (Rahmen, Radius 10).
class BarrierefreiheitKarte extends StatelessWidget {
  const BarrierefreiheitKarte({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Marke.kartenFlaeche,
        borderRadius: BorderRadius.circular(Radien.mittel),
        border: Border.all(color: Marke.rahmenKarte),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.accessibility_new, color: Marke.blau, size: 15),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Barrierefreiheit',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: typoLabel,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Kuerzere Animationen — fuer alle, die auf Bewegung empfindlich '
            'reagieren. Uebergaenge bleiben sichtbar, ziehen aber nicht mehr.',
            style: TextStyle(color: Colors.white60, fontSize: typoMetaHalbfein),
          ),
          const SizedBox(height: Abstaende.xs),
          // Der Schalter liest und setzt den globalen Wert. ValueListenable
          // baut die Zeile beim Kippen neu — so zeigt der Switch sofort den
          // echten Zustand, egal wer ihn aendert.
          ValueListenableBuilder<bool>(
            valueListenable: bewegungReduzieren,
            builder: (context, an, _) => Row(
              children: [
                const Expanded(
                  child: Text(
                    'Bewegung reduzieren',
                    style: TextStyle(color: Colors.white, fontSize: typoLabel),
                  ),
                ),
                Semantics(
                  label: 'Bewegung reduzieren',
                  child: Switch(
                    key: const Key('bewegungReduzierenSchalter'),
                    value: an,
                    activeThumbColor: Colors.amber,
                    onChanged: (v) => bewegungReduzieren.value = v,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// GP-PAY-10: Die "keine Ueberwachung"-Zusage als Karte.
class DatenschutzKarte extends StatelessWidget {
  const DatenschutzKarte({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF16211A),
        borderRadius: BorderRadius.circular(Radien.mittel),
        border: Border.all(color: Farben.erfolg.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // UI-07: Schloss als Material-Icon statt Emoji im Funktionstitel.
          const Row(
            children: [
              Icon(Icons.lock, color: Farben.erfolgText, size: 14),
              SizedBox(width: 6),
              Flexible(
                child: Text(
                  DatenschutzZusage.titel,
                  style: TextStyle(
                    color: Farben.erfolgText,
                    fontSize: typoLabel,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          for (final p in DatenschutzZusage.punkte)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                '• $p',
                style: const TextStyle(
                    color: Colors.white70, fontSize: typoMetaHalbfein),
              ),
            ),
        ],
      ),
    );
  }
}

/// AN-03: Die Karte fuer den eigenen Simulations-MODUS im Menue.
///
/// WARUM HIER UND NICHT MEHR IN DER KOPFZEILE:
///   Der Modus hatte einen Kopfzeilen-Knopf — mitten im Spiel, wo er den
///   Blick auf das Geschehen verdeckte. Seit AN-03 ist die Simulation an
///   den drei Stellen BERAET (Planning, Teamwahl, Situation mit Chance).
///   Der eigene Modus bleibt fuer Lehre und Neugier: wer die volle
///   Streuung sehen will, findet ihn hier im Menue.
class SimulationModusKarte extends StatelessWidget {
  final VoidCallback onOeffnen;

  const SimulationModusKarte({super.key, required this.onOeffnen});

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('menue-simulation'),
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Marke.kartenFlaeche,
        borderRadius: BorderRadius.circular(Radien.mittel),
        border: Border.all(color: Marke.rahmenKarte),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.science_outlined, color: Marke.blau, size: 15),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Simulationsmodus',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: typoLabel,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Monte-Carlo offen: derselbe Plan viele Male mit anderem '
            'Zufall — die volle Streuung. Fuer Lehre und Neugier; die '
            'kurze Beratung steht direkt im Planning, bei der Teamwahl '
            'und vor jeder Situation mit Chance.',
            style: TextStyle(color: Colors.white60, fontSize: typoMetaHalbfein),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: SpielKnopf(
              key: const Key('simulation-modus-oeffnen'),
              beschriftung: 'Simulationsmodus öffnen',
              icon: Icons.insights_rounded,
              rolle: KnopfRolle.sekundaer,
              onDruck: onOeffnen,
            ),
          ),
        ],
      ),
    );
  }
}
