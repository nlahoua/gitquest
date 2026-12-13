// LO-03: Bug-Jagd — Interaktives Mini-Event zur gemeinsamen Fehlersuche.
import 'package:flutter/material.dart';

import '../core/bug_jagd.dart';
import '../ui/komponenten/komponenten.dart';
import '../ui/tokens/tokens.dart';
import 'marke.dart';

class BugJagdSheet extends StatefulWidget {
  final List<BugAufgabe> aufgaben;
  final int offeneProjektBugs;
  final void Function(BugJagdErgebnis ergebnis)? onBeendet;

  const BugJagdSheet({
    super.key,
    required this.aufgaben,
    this.offeneProjektBugs = 3,
    this.onBeendet,
  });

  @override
  State<BugJagdSheet> createState() => _BugJagdSheetState();
}

class _BugJagdSheetState extends State<BugJagdSheet> {
  int _aktuellerIndex = 0;
  int? _gewaehlteZeile;
  int _gefundeneBugs = 0;
  bool _abgeschlossen = false;

  BugAufgabe get _aktuelleAufgabe => widget.aufgaben[_aktuellerIndex];

  void _waehleZeile(int zeile) {
    if (_gewaehlteZeile != null) return;
    setState(() {
      _gewaehlteZeile = zeile;
      if (_aktuelleAufgabe.istRichtig(zeile)) {
        _gefundeneBugs++;
      }
    });
  }

  void _weiter() {
    if (_aktuellerIndex < widget.aufgaben.length - 1) {
      setState(() {
        _aktuellerIndex++;
        _gewaehlteZeile = null;
      });
    } else {
      final ergebnis = BugJagdErgebnis.berechne(
        gefundeneBugs: _gefundeneBugs,
        offeneProjektBugs: widget.offeneProjektBugs,
      );
      setState(() {
        _abgeschlossen = true;
      });
      widget.onBeendet?.call(ergebnis);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('bug-jagd-sheet'),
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
              const Icon(Icons.bug_report_rounded,
                  size: 24, color: Farben.gefahr),
              const SizedBox(width: Abstaende.s),
              const Expanded(
                child: Text(
                  'Bug-Jagd im Team',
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
            'Finde die fehlerhafte Zeile im Code! Gemeinsam jagen wir 3 Bugs am Stück.',
            style: TextStyle(color: Colors.white70, fontSize: typoMikro),
          ),
          const SizedBox(height: Abstaende.m),
          if (!_abgeschlossen) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Bug ${_aktuellerIndex + 1} von ${widget.aufgaben.length}: ${_aktuelleAufgabe.titel}',
                    key: const Key('bug-jagd-schritt'),
                    style: const TextStyle(
                      color: Farben.akzent,
                      fontSize: typoLabel,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Gefangen: $_gefundeneBugs',
                  style: const TextStyle(
                    color: Farben.erfolg,
                    fontSize: typoMikro,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: Abstaende.s),
            CodeBlock(
              code: _aktuelleAufgabe.code,
              onZeileTipp: _gewaehlteZeile == null ? _waehleZeile : null,
              gewaehlteZeile: _gewaehlteZeile,
              richtigeZeile: _aktuelleAufgabe.fehlerZeile,
              zeigeAufloesung: _gewaehlteZeile != null,
            ),
            if (_gewaehlteZeile != null) ...[
              const SizedBox(height: Abstaende.m),
              Container(
                key: const Key('bug-jagd-erklaerung'),
                padding: const EdgeInsets.all(Abstaende.m),
                decoration: BoxDecoration(
                  color: _aktuelleAufgabe.istRichtig(_gewaehlteZeile!)
                      ? Farben.erfolg.withValues(alpha: 0.15)
                      : Farben.gefahr.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(Radien.klein),
                  border: Border.all(
                    color: _aktuelleAufgabe.istRichtig(_gewaehlteZeile!)
                        ? Farben.erfolg
                        : Farben.gefahr,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _aktuelleAufgabe.istRichtig(_gewaehlteZeile!)
                          ? '🎯 Volltreffer! Bug eliminiert.'
                          : '❌ Knapp daneben! Der Bug steckte in Zeile ${_aktuelleAufgabe.fehlerZeile}.',
                      style: TextStyle(
                        color: _aktuelleAufgabe.istRichtig(_gewaehlteZeile!)
                            ? Farben.erfolg
                            : Farben.gefahr,
                        fontWeight: FontWeight.bold,
                        fontSize: typoLabel,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _aktuelleAufgabe.erklaerung,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: typoTextKlein,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Abstaende.m),
              SizedBox(
                width: double.infinity,
                child: SpielKnopf(
                  key: const Key('bug-jagd-weiter-knopf'),
                  rolle: KnopfRolle.primaer,
                  beschriftung: _aktuellerIndex < widget.aufgaben.length - 1
                      ? 'Nächster Bug →'
                      : 'Jagd abschließen',
                  onDruck: _weiter,
                ),
              ),
            ],
          ] else ...[
            Container(
              key: const Key('bug-jagd-abschluss-karte'),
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
                      const Icon(Icons.bug_report,
                          color: Farben.erfolg, size: 24),
                      const SizedBox(width: Abstaende.s),
                      Text(
                        'Bug-Jagd erfolgreich: $_gefundeneBugs von ${widget.aufgaben.length} gefangen!',
                        style: const TextStyle(
                          color: Farben.erfolg,
                          fontWeight: FontWeight.bold,
                          fontSize: typoLabel,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Durch den gemeinsamen Einsatz des Teams wurden Projekt-Fehlertickets behoben und die Software-Qualität spürbar gesteigert.',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: typoTextKlein,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      _badge('-$_gefundeneBugs Bugs im Projekt', Farben.erfolg),
                      _badge('+${_gefundeneBugs * 4} Qualität', Farben.akzent),
                      _badge('Ruf +${_gefundeneBugs * 2}',
                          Colors.lightGreenAccent),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: Abstaende.m),
            SizedBox(
              width: double.infinity,
              child: SpielKnopf(
                key: const Key('bug-jagd-beenden-knopf'),
                rolle: KnopfRolle.primaer,
                beschriftung: 'Jagd beenden',
                onDruck: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ],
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
        style: const TextStyle(
          color: Colors.white,
          fontSize: typoMikro,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
