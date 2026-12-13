// Juice-Widgets (Spaß-Strategie 3).
//
// Zahlen-Animation (count-up, gruen/rot) und kritische Warnfarbe. Die
// Animationen sind testbar: ein Widget-Test pumpt die Zeit und prueft den
// Zwischen- und Endwert (kein Zufall, kein Sleep).
import 'package:flutter/material.dart';
import '../core/economy.dart';
import '../core/huerden.dart';
import '../core/juice.dart';
import 'marke.dart';
import '../ui/tokens/tokens.dart';

/// Die kritische Vignette: ein farbiger Rand, wenn das Kapital kippt.
///
/// [stufe]: 0 = ok, 1 = Warnung, 2 = kritisch. Bewusst ein statischer
/// Rahmen (kein Pulsieren) — die Animation ist der [ZahlTicker]; die
/// Warnfarbe muss in Tests sofort und stabil lesbar sein.
class KapitalVignette extends StatelessWidget {
  final int stufe;
  final Widget child;

  const KapitalVignette({super.key, required this.stufe, required this.child});

  Color get _farbe {
    switch (stufe) {
      case 2:
        return Farben.gefahr;
      case 1:
        return Farben.warnung;
      default:
        return Colors.transparent;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: _farbe, width: stufe > 0 ? 2 : 0),
      ),
      child: child,
    );
  }
}

/// GP-LOOP-10: Der Tages-Zusammenfassungs-Chip.
///
/// Zeigt nach dem Vorruecken einen kompakten Streifen: Netto des Tages,
/// Richtung (gruen/rot) und Anzahl der Buchungen. Ein Tap oeffnet den
/// Tages-Feed.
class TagesZusammenfassungChip extends StatelessWidget {
  final TagesZusammenfassung zusammenfassung;
  final VoidCallback? onTap;

  const TagesZusammenfassungChip({
    super.key,
    required this.zusammenfassung,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final farbe = Color(JuiceTexte.farbeFuerBetrag(zusammenfassung.netto));
    // UI-07: Richtung als Material-Icon statt Emoji (Funktionsbild).
    final icon = switch (zusammenfassung.richtung) {
      1 => Icons.trending_up,
      -1 => Icons.trending_down,
      _ => Icons.remove,
    };
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(Radien.klein),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: farbe.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(Radien.klein),
          border: Border.all(color: farbe.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            Icon(icon, color: farbe, size: 15),
            const SizedBox(width: Abstaende.s),
            Expanded(
              child: Text(
                zusammenfassung.text,
                style: TextStyle(
                  color: farbe,
                  fontSize: typoMikro,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (!zusammenfassung.leer)
              const Icon(Icons.chevron_right, color: Colors.white38, size: 16),
          ],
        ),
      ),
    );
  }
}

/// SD-02 (Review 3): Eine LEICHTE Huerde als ruhige Zeile im Tages-Feed.
///
/// Leichte Huerden unterbrechen den Spieler NICHT mehr mit einer Karte —
/// ihre Wirkung ist bereits verbucht, hier steht nur der Hinweis. Die Zeile
/// ist bewusst stiller als die Ereigniskarte (kein Popt, kein Modal), aber
/// sichtbar: der Spieler soll wissen, dass etwas passiert ist.
class LeichteHuerdeZeile extends StatelessWidget {
  final Huerde huerde;
  const LeichteHuerdeZeile({super.key, required this.huerde});

  @override
  Widget build(BuildContext context) {
    return Container(
      key: key ?? Key('leichte-huerde-${huerde.art.name}-${huerde.day}'),
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: const BoxDecoration(
        color: Marke.kartenFlaeche,
        borderRadius: BorderRadius.all(Radius.circular(8)),
        border: Border(
          left: BorderSide(color: Marke.hinweis, width: 3),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('· ',
              style: TextStyle(color: Marke.hinweis, fontSize: typoTextKlein)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tag ${huerde.day} · ${huerde.titel}',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: typoMikro,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  huerde.beschreibung,
                  style: const TextStyle(
                      color: Colors.white54, fontSize: typoMetaHalbfein),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// UI-07: Das Material-Icon je Feed-Zeile. Der Feed-Eintrag nennt einen
/// festen Titel (z. B. 'Merge', 'CI rot'); daraus wird das Funktionsbild
/// abgeleitet. Emojis leben nur noch in echten Texten, nie als Bild.
IconData _feedIcon(String titel) => switch (titel) {
      'Merge' => Icons.merge,
      'Release' => Icons.rocket_launch,
      'Bug behoben' => Icons.bug_report,
      'CI rot' => Icons.error,
      'Rückruf' => Icons.undo,
      'Security-Alarm' => Icons.lock,
      'Alt-Bug' => Icons.auto_delete,
      'Störung' => Icons.bolt,
      'Fixkosten' => Icons.receipt_long,
      'Entscheidung' => Icons.balance,
      'Grossauftrag' => Icons.work,
      'Tech-Debt-Zins' => Icons.trending_down,
      _ => Icons.circle,
    };

/// Der Ereignis-Feed — die letzten Buchungen als Drama-Zeilen.
class EreignisFeedListe extends StatelessWidget {
  final List<LedgerEntry> buchungen;
  final int anzahl;

  const EreignisFeedListe({
    super.key,
    required this.buchungen,
    this.anzahl = 12,
  });

  @override
  Widget build(BuildContext context) {
    final eintraege = EreignisFeed.letzte(buchungen, anzahl);
    if (eintraege.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(Abstaende.m),
        child: Text(
          'Noch nichts passiert — spielt den ersten Tag.',
          style: TextStyle(color: Colors.white38, fontSize: typoMikro),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final e in eintraege) _zeile(e),
      ],
    );
  }

  Widget _zeile(FeedEintrag e) {
    final farbe = e.istKritisch
        ? Farben.gefahr
        : Color(JuiceTexte.farbeFuerBetrag(e.betrag));
    // UI-07: Der Feed zeigt je Buchungsart ein Material-Icon als
    // Funktionsbild — kein Emoji mehr.
    final icon = _feedIcon(e.titel);
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Marke.kartenFlaeche,
        borderRadius: BorderRadius.circular(Radien.klein),
        border: Border(
          left: BorderSide(color: farbe, width: 3),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: farbe, size: 16),
          const SizedBox(width: Abstaende.s),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tag ${e.tag} · ${e.titel}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: typoMikro,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  e.text,
                  style: const TextStyle(
                      color: Colors.white54, fontSize: typoMikro),
                ),
              ],
            ),
          ),
          if (e.betrag != 0)
            Text(
              e.betrag > 0
                  ? '+${e.betrag.toStringAsFixed(0)}'
                  : e.betrag.toStringAsFixed(0),
              style: TextStyle(
                color: farbe,
                fontSize: typoMikro,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
    );
  }
}
