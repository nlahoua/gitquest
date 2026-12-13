// LO-02: Hackathon-Wochenende — spielerische Prototypen und Wissenstransfer.
import 'package:flutter/material.dart';

import '../core/hackathon.dart';
import '../ui/tokens/tokens.dart';
import '../ui/komponenten/komponenten.dart';
import 'marke.dart';

class HackathonSheet extends StatefulWidget {
  final List<HackathonProjekt> projekte;
  final void Function(HackathonProjekt gewaehlt)? onHackathonAbgeschlossen;

  const HackathonSheet({
    super.key,
    required this.projekte,
    this.onHackathonAbgeschlossen,
  });

  @override
  State<HackathonSheet> createState() => _HackathonSheetState();
}

class _HackathonSheetState extends State<HackathonSheet> {
  int? _ausgewaehltesIndex;
  bool _abgeschlossen = false;

  @override
  Widget build(BuildContext context) {
    final ausgewaehlt = _ausgewaehltesIndex != null
        ? widget.projekte[_ausgewaehltesIndex!]
        : null;

    return Container(
      key: const Key('hackathon-sheet'),
      padding: const EdgeInsets.all(Abstaende.l),
      decoration: const BoxDecoration(
        color: Marke.kartenFlaeche,
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(Radien.mittel)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.rocket_launch_rounded,
                  size: 24, color: Farben.akzent),
              const SizedBox(width: Abstaende.s),
              const Expanded(
                child: Text(
                  'Hackathon-Wochenende',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: typoTitel,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, color: Colors.white54),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Das Team schiebt ein Wochenende lang den Alltag beiseite, um Prototypen zu hacken und neues Wissen aufzubauen.',
            style: TextStyle(color: Colors.white70, fontSize: typoMikro),
          ),
          const SizedBox(height: Abstaende.m),
          if (!_abgeschlossen) ...[
            const Text(
              'Wähle ein Hackathon-Projekt für dein Team:',
              style: TextStyle(
                color: Colors.white,
                fontSize: typoLabel,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: Abstaende.s),
            for (var i = 0; i < widget.projekte.length; i++) ...[
              _baueProjektKarte(i, widget.projekte[i]),
              const SizedBox(height: Abstaende.s),
            ],
            const SizedBox(height: Abstaende.m),
            SizedBox(
              width: double.infinity,
              child: SpielKnopf(
                key: const Key('hackathon-durchfuehren-knopf'),
                rolle: KnopfRolle.primaer,
                icon: Icons.bolt,
                beschriftung: 'Hackathon starten!',
                onDruck: _ausgewaehltesIndex == null
                    ? null
                    : () {
                        setState(() {
                          _abgeschlossen = true;
                        });
                        widget.onHackathonAbgeschlossen?.call(ausgewaehlt!);
                      },
              ),
            ),
          ] else if (ausgewaehlt != null) ...[
            Container(
              key: const Key('hackathon-erfolg-zusammenfassung'),
              padding: const EdgeInsets.all(Abstaende.m),
              decoration: BoxDecoration(
                color: Farben.erfolg.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(Radien.klein),
                border: Border.all(color: Farben.erfolg),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.emoji_events,
                          color: Farben.erfolg, size: 22),
                      const SizedBox(width: Abstaende.s),
                      Text(
                        'Hackathon-Erfolg: ${ausgewaehlt.titel}',
                        style: const TextStyle(
                          color: Farben.erfolg,
                          fontWeight: FontWeight.bold,
                          fontSize: typoLabel,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    ausgewaehlt.lernerfolg,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: typoTextKlein,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      _badge('+${ausgewaehlt.qualitaetBonus} Qualität',
                          Farben.akzent),
                      _badge('-${ausgewaehlt.techDebtAbbau} Tech-Schulden',
                          Farben.erfolg),
                      _badge('+${ausgewaehlt.punkteErtrag} Story Points',
                          Colors.lightBlueAccent),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: Abstaende.m),
            SizedBox(
              width: double.infinity,
              child: SpielKnopf(
                key: const Key('hackathon-schliessen-knopf'),
                rolle: KnopfRolle.primaer,
                beschriftung: 'Ergebnisse feiern',
                onDruck: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _baueProjektKarte(int index, HackathonProjekt p) {
    final istGewaehlt = _ausgewaehltesIndex == index;

    return InkWell(
      key: Key('hackathon-karte-${p.id}'),
      onTap: () {
        setState(() {
          _ausgewaehltesIndex = index;
        });
      },
      child: Container(
        padding: const EdgeInsets.all(Abstaende.m),
        decoration: BoxDecoration(
          color: istGewaehlt ? Farben.flaeche4 : Marke.hintergrund,
          borderRadius: BorderRadius.circular(Radien.klein),
          border: Border.all(
            color: istGewaehlt ? Farben.akzent : Farben.aktionsSockel,
            width: istGewaehlt ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    p.titel,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: typoLabel,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  p.teamTandem,
                  style: const TextStyle(
                    color: Farben.akzent,
                    fontSize: typoMikro,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              p.beschreibung,
              style:
                  const TextStyle(color: Colors.white70, fontSize: typoMikro),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  '+${p.qualitaetBonus} Qualität · -${p.techDebtAbbau} Tech-Debt · +${p.punkteErtrag} P',
                  style: const TextStyle(
                    color: Farben.erfolg,
                    fontSize: typoMikro,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _badge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(Radien.klein_),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: typoMikro,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
