// AN-03 / UX-10 — Die sichtbare Simulations-BERATUNG an den drei Einbauorten.
//
// UX-10: Monte-Carlo-Ergebnisse erscheinen als ein Satz mit Ampelfarbe
// („In 16 von 100 Probeläufen gewonnen – knapp wird es um Tag 22“).
// Spannweite p10–p90, Zahl der Läufe und Kosten je Punkt stehen hinter „Details“.
// In der Entscheidungskarte steht der Kasten eingeklappt unter den Optionen.

import 'package:flutter/material.dart';

import '../core/sim_beratung.dart';
import '../ui/format.dart';
import 'marke.dart';
import '../ui/tokens/tokens.dart';

/// Die kompakte Beratungs-Karte (AN-03 / UX-10 / BAL-03 / PERF-01).
class SimBeratungKarte extends StatefulWidget {
  final SimBeratung? beratung;

  /// Der fuehrende Satz, damit der Einbauort seinen eigenen Ton setzen kann
  /// ("Mit diesem Plan" / "Diese Besetzung" / "Vor dieser Wahl").
  final String? ueberschrift;

  /// Anzahl der Nachkommastellen fuer die Kapitalwerte in EUR. Standard 0
  /// (ganze EUR) — die Beratung ist eine Schaetzung, keine Buchhaltung.
  final int eurNachkomma;

  /// UX-10: In der Entscheidungskarte startet der Kasten eingeklappt.
  final bool eingeklappt;

  /// BAL-03: Optionale Beratungswerte fuer einzelne Entscheidungs-Optionen.
  final List<OptionBeratungEintrag>? optionsBeratung;

  const SimBeratungKarte({
    super.key,
    this.beratung,
    this.ueberschrift,
    this.eurNachkomma = 0,
    this.eingeklappt = false,
    this.optionsBeratung,
  });

  const SimBeratungKarte.ladend({
    super.key,
    this.ueberschrift,
    this.eurNachkomma = 0,
    this.eingeklappt = false,
    this.optionsBeratung,
  }) : beratung = null;

  @override
  State<SimBeratungKarte> createState() => _SimBeratungKarteState();
}

class _SimBeratungKarteState extends State<SimBeratungKarte> {
  late bool _kastenOffen = !widget.eingeklappt;
  bool _detailsOffen = false;

  /// Die Farbe der Siegchance: gruen ab 50 %, amber ab 25 %, sonst rot.
  Color get _siegFarbe {
    final b = widget.beratung;
    if (b == null) return Colors.white38;
    if (b.siegAnteil >= 0.5) return Marke.gruen;
    if (b.siegAnteil >= 0.25) return Marke.hinweis;
    return Farben.gefahr;
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.beratung;

    if (b == null) {
      return Container(
        key: const Key('sim-beratung'),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: Marke.kartenFlaeche,
          borderRadius: BorderRadius.circular(Radien.klein),
          border: Border.all(color: Marke.rahmenKarte),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.hourglass_top_rounded,
              size: 14,
              color: Marke.blau,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                widget.ueberschrift != null
                    ? '${widget.ueberschrift} (wird berechnet…)'
                    : 'Simulation wird berechnet…',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: typoMetaHalbfein,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (!_kastenOffen) {
      return InkWell(
        key: const Key('sim-beratung-aufklappen'),
        onTap: () => setState(() => _kastenOffen = true),
        borderRadius: BorderRadius.circular(Radien.klein),
        child: Container(
          key: const Key('sim-beratung'),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: Marke.kartenFlaeche,
            borderRadius: BorderRadius.circular(Radien.klein),
            border: Border.all(color: Marke.rahmenKarte),
          ),
          child: Row(
            children: [
              const Icon(Icons.science_outlined, color: Marke.blau, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.ueberschrift ?? 'Simulation vor dieser Wahl anzeigen',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: typoMetaHalbfein,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Icon(Icons.expand_more, color: Colors.white54, size: 18),
            ],
          ),
        ),
      );
    }

    final knapperTag =
        b.engsterTag > 0 ? ' – knapp wird es um Tag ${b.engsterTag}' : '';
    final satz = 'In ${b.siegProzent} von 100 Probeläufen gewonnen$knapperTag.';

    return Container(
      key: const Key('sim-beratung'),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Marke.kartenFlaeche,
        borderRadius: BorderRadius.circular(Radien.klein),
        border: Border.all(color: Marke.rahmenKarte),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.science_outlined, color: Marke.blau, size: 14),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  widget.ueberschrift ?? 'Beratung',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: typoMetaHalbfein,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (_detailsOffen)
                Text(
                  '${b.laeufe} Läufe',
                  style: const TextStyle(
                      color: Colors.white38, fontSize: typoMetaFein),
                ),
            ],
          ),
          const SizedBox(height: 6),
          // UX-10: Monte-Carlo-Ergebnisse erscheinen als ein Satz mit Ampelfarbe.
          Text(
            satz,
            key: const Key('sim-beratung-sieg'),
            style: TextStyle(
              color: _siegFarbe,
              fontSize: typoTextKlein,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (widget.optionsBeratung != null &&
              widget.optionsBeratung!.isNotEmpty) ...[
            const SizedBox(height: 6),
            for (final opt in widget.optionsBeratung!) ...[
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  'Mit „${opt.titel}“: ${opt.beratung.siegProzent} % Sieg, ohne: ${b.siegProzent} %',
                  key: Key('sim-beratung-option-${opt.id}'),
                  style: TextStyle(
                    color: opt.beratung.siegAnteil >= b.siegAnteil
                        ? Marke.gruen
                        : Farben.gefahr,
                    fontSize: typoMetaHalbfein,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ],
          const SizedBox(height: 4),
          // UX-10: Spannweite p10–p90, Zahl der Läufe und Kosten je Punkt stehen hinter „Details".
          InkWell(
            key: const Key('sim-beratung-details-toggle'),
            onTap: () => setState(() => _detailsOffen = !_detailsOffen),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _detailsOffen ? 'Details ausblenden' : 'Details',
                    style: const TextStyle(
                      color: Marke.blau,
                      fontSize: typoMetaFein,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Icon(
                    _detailsOffen ? Icons.expand_less : Icons.expand_more,
                    color: Marke.blau,
                    size: 14,
                  ),
                ],
              ),
            ),
          ),
          if (_detailsOffen) ...[
            const SizedBox(height: 6),
            Text(
              'Endkapital p10–p90: '
              '${_eur(b.kapitalP10)} – ${_eur(b.kapitalP90)}',
              key: const Key('sim-beratung-kapital'),
              style: const TextStyle(
                  color: Colors.white54, fontSize: typoMetaFein),
            ),
            const SizedBox(height: 2),
            Text(
              '${b.laeufe} Läufe gerechnet',
              style:
                  const TextStyle(color: Colors.white38, fontSize: typoMikro),
            ),
            if (b.liquiditaetsSatz.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                b.liquiditaetsSatz,
                key: const Key('sim-beratung-liquiditaet'),
                style: TextStyle(
                  color: b.brauchtPuffer ? Farben.gefahr : Colors.white38,
                  fontSize: typoMetaFein,
                  fontWeight:
                      b.brauchtPuffer ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
            if (b.kostenProPunkt > 0) ...[
              const SizedBox(height: 4),
              Text(
                b.angebotsSatz,
                key: const Key('sim-beratung-angebot'),
                style: const TextStyle(
                    color: Colors.white38, fontSize: typoMetaFein),
              ),
            ],
          ],
        ],
      ),
    );
  }

  String _eur(double v) => formatGeld(v);
}
