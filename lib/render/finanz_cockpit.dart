// DAR-01 (Review 5): DAS FINANZ-COCKPIT im HUD — die sichtbare Leiste.
//
// WARUM EINE EIGENE DATEI
//   Die vier Geldzahlen (Kasse, Reichweite, Monatsergebnis, offene
//   Forderungen) gehoeren in den KOPF der Spiel-Shell, also in jede Ansicht.
//   Als eigenes Widget bleibt der Kopf uebersichtlich, und die Leiste ist
//   headless pruefbar (je Wert ein Key).
//
// WARUM UEBERHAUPT SICHTBAR
//   Kasse und Ergebnis muessen GLEICHZEITIG dastehen — sonst bleibt die
//   Liquiditaetslektion (OEK-03) unsichtbar: ein Monat im Plus bei leerer
//   Kasse sieht sonst aus wie "alles gut". Unter [FinanzCockpit.warnTage]
//   Tagen Reichweite faerbt sich die Zahl in die Warnfarbe.
//
// WARUM UMBRUCH STATT ABSCHNEIDEN
//   KLAR-06: Auf schmalen Geraeten schnitt die horizontale Scroll-Zeile
//   das Label ab („Ergebnis (Monat) -"). Ein [Wrap] bricht um, statt zu
//   kuertzen — jede Kennzahl bleibt mit ihrem Label vollstaendig lesbar.
//
// KEIN ZWEITES WISSEN: die Leiste rechnet NICHTS. Sie zeigt nur, was
// [FinanzCockpit] aus dem Hauptbuch abgeleitet hat.

import 'package:flutter/material.dart';

import '../core/finanz_cockpit.dart';
import '../ui/format.dart';
import '../ui/tokens/tokens.dart';

/// Die Cockpit-Zeile: Kasse · Reichweite · Ergebnis (Monat) · Forderungen.
///
/// Ein Tipp auf die Zeile oeffnet die Firmenakte ([onTipp]).
class FinanzCockpitLeiste extends StatelessWidget {
  final FinanzCockpit cockpit;
  final VoidCallback onTipp;

  const FinanzCockpitLeiste({
    super.key,
    required this.cockpit,
    required this.onTipp,
  });

  /// TXT-04: Einheitliches Geldformat mit Tausenderpunkt und €
  static String eur(double v) => formatGeld(v);

  @override
  Widget build(BuildContext context) {
    final reichweite = cockpit.reichweiteTage == null
        ? 'kein Verbrauch'
        : (cockpit.reichweiteTage! > 99
            ? 'über 99 Tage'
            : '${cockpit.reichweiteTage} Tage');

    return InkWell(
      key: const Key('finanz-cockpit'),
      onTap: onTipp,
      borderRadius: BorderRadius.circular(Radien.klein),
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: Abstaende.s, vertical: 2),
        decoration: BoxDecoration(
          color: Farben.flaeche2,
          borderRadius: BorderRadius.circular(Radien.klein),
          border: Border.all(
            color:
                cockpit.reichweiteWarnung ? Farben.warnung : Farben.rahmenKarte,
          ),
        ),
        child: Wrap(
          spacing: Abstaende.s,
          runSpacing: 2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _CockpitWert(
              schluessel: 'cockpit-kasse',
              label: 'Kasse',
              wert: eur(cockpit.kasse),
              farbe: cockpit.kasseNegativ ? Farben.gefahr : Farben.erfolgText,
            ),
            _CockpitWert(
              schluessel: 'cockpit-reichweite',
              label: 'Reichweite',
              wert: reichweite,
              farbe: cockpit.reichweiteWarnung
                  ? Farben.warnung
                  : Farben.textPrimaer,
              warnung: cockpit.reichweiteWarnung,
            ),
            _CockpitWert(
              schluessel: 'cockpit-ergebnis',
              label: 'Ergebnis (Monat)',
              wert: eur(cockpit.ergebnisMonat),
              farbe:
                  cockpit.ergebnisMonat < 0 ? Farben.gefahr : Farben.erfolgText,
            ),
            _CockpitWert(
              schluessel: 'cockpit-forderungen',
              label: 'Offene Forderungen',
              wert: eur(cockpit.offeneForderungen),
              farbe: Farben.textPrimaer,
            ),
            const Icon(Icons.chevron_right,
                color: Farben.textGedaempft, size: 14),
          ],
        ),
      ),
    );
  }
}

/// EIN Cockpit-Wert in EINER Zeile: Label (gedaempft) + Wert (farbig).
/// [warnung] setzt ein Warnsymbol davor — dieselbe Sprache wie die
/// Kapital-Warnstufe im Kopf.
class _CockpitWert extends StatelessWidget {
  final String schluessel;
  final String label;
  final String wert;
  final Color farbe;
  final bool warnung;

  const _CockpitWert({
    required this.schluessel,
    required this.label,
    required this.wert,
    required this.farbe,
    this.warnung = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      key: Key(schluessel),
      mainAxisSize: MainAxisSize.min,
      children: [
        if (warnung) ...[
          const Icon(Icons.warning_amber_outlined,
              color: Farben.warnung, size: 11),
          const SizedBox(width: 2),
        ],
        Text(
          '$label ',
          style:
              const TextStyle(color: Farben.textGedaempft, fontSize: typoMikro),
        ),
        Text(
          wert,
          style: TextStyle(
            color: farbe,
            fontSize: typoMikro,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
