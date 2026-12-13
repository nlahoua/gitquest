// AAA-MOM-02 — Die inszenierte Review-Sequenz (Kunden-Reaktion + Bonus).
//
// WARUM ES DIESE DATEI GIBT
//   Das Review zeigt die Kundenreaktion heute als ABSATZ, und den Bonus als
//   ENDZAHL. Beides ist ein Ergebnis, kein Moment. AAA-MOM-02 verlangt eine
//   SEQUENZ: die Reaktion tritt in Stufen auf (der Kunde meldet sich, dann
//   urteilt er), und der Bonus wird als HOCHZAEHLENDE Zahl gefeiert — nicht
//   als stiller Betrag.
//
// WAS DIESER ERSTE SCHNITT WIRKLICH INSZENIERT
//   * Einen STUFEN-Ablauf: die Reaktion erscheint ueber eine gefuehrte
//     Animation in drei Schritten (0 = nichts, 1 = Kunde meldet sich,
//     2 = Urteil sichtbar, 3 = Bonus). Die Stufen laufen aus EINEM
//     Controller — kein Zufall, kein Timer-Roulette.
//   * Einen Bonus mit [ZahlTicker] (AAA-MOT-04): der Betrag zaehlt von 0
//     auf den Zielwert hoch, mit Tabellenziffern.
//   * Bewegung aus den Tokens; bei "Bewegung reduzieren" ist der Endzustand
//     (Stufe 3, Bonus am Ziel) nach <= 150 ms erreicht.
//
// WAS FEHLT (ehrlich)
//   Es ist EIN Reaktions-Block, keine volle Regie (keine Sprachblase mit
//   Avatar-Posen, keine selektive Tonuntermalung). Die Anbindung an den
//   echten [SprintReport] erfolgt durch den Aufrufer — dieses Widget nimmt
//   fertige Texte/Zahlen (bleibt eigenstaendig testbar).

import 'package:flutter/material.dart';

import '../../core/barrierefreiheit.dart';
import '../format.dart';
import '../komponenten/komponenten.dart';
import '../tokens/tokens.dart';

/// Die drei sichtbaren Stufen der Review-Sequenz.
enum ReviewStufe {
  /// Nichts zu sehen (Start der Sequenz).
  ruhe,

  /// Der Kunde meldet sich ("Der Kunde sieht sich den Sprint an ...").
  kundeMeldetSich,

  /// Das Urteil steht (Reaktionstext sichtbar).
  urteil,

  /// Der Bonus wird hochgezaehlt.
  bonus,
}

/// Die inszenierte Review-Sequenz (AAA-MOM-02).
class ReviewSequenz extends StatefulWidget {
  /// Die Kundenreaktion (ein Satz, aus dem [SprintReport]).
  final String kundenreaktion;

  /// Ob das Ziel erreicht wurde (steuert Farbe/Emblem).
  final bool zielErreicht;

  /// Der Bonus-Betrag (0 = kein Bonus, dann entfaellt die letzte Stufe).
  final double bonus;

  /// Animation an/aus (Tests schalten ab — Standbild auf der Endstufe).
  final bool animiert;

  const ReviewSequenz({
    super.key,
    required this.kundenreaktion,
    this.zielErreicht = true,
    this.bonus = 0,
    this.animiert = true,
  });

  @override
  State<ReviewSequenz> createState() => ReviewSequenzState();
}

class ReviewSequenzState extends State<ReviewSequenz>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: BewegungsDauer.gross);
    bewegungReduzieren.addListener(_aufSchalter);
    _starten();
  }

  /// Startet (oder setzt) die Sequenz passend zum Bewegungs-Schalter.
  void _starten() {
    if (!widget.animiert || bewegungReduzieren.value) {
      _c.value = 1; // Endzustand sofort.
    } else {
      _c.forward(from: 0);
    }
  }

  void _aufSchalter() {
    if (!mounted) return;
    if (bewegungReduzieren.value) _c.value = 1;
    setState(() {});
  }

  @override
  void dispose() {
    bewegungReduzieren.removeListener(_aufSchalter);
    _c.dispose();
    super.dispose();
  }

  /// Die aktuell sichtbare Stufe — aus dem Controller-Wert abgeleitet.
  ReviewStufe get stufe {
    final t = _c.value;
    if (t <= 0.001) return ReviewStufe.ruhe;
    if (t < 0.34) return ReviewStufe.kundeMeldetSich;
    if (t < 0.67) return ReviewStufe.urteil;
    return ReviewStufe.bonus;
  }

  @override
  Widget build(BuildContext context) {
    // WICHTIG: Die Farbe ist konstant (haengt nur vom Widget ab). Die STUFE
    // dagegen haengt am Controller und MUSS im Builder gelesen werden — ein
    // `final s = stufe;` AUSSERHALB des AnimatedBuilder wuerde beim ersten
    // Build (Wert 0) eingefroren und nie aktualisiert.
    final farbe = widget.zielErreicht ? Farben.erfolg : Farben.gefahr;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final s = stufe;
        return Container(
          padding: const EdgeInsets.all(Abstaende.l),
          decoration: BoxDecoration(
            color: Farben.flaeche1,
            borderRadius: BorderRadius.circular(Radien.mittel_),
            border: Border.all(color: farbe.withValues(alpha: 0.5)),
            boxShadow: Tiefe.moment.schattenListe,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    widget.zielErreicht
                        ? Icons.sentiment_very_satisfied
                        : Icons.sentiment_dissatisfied,
                    color: farbe,
                    size: Typo.ueberschrift.groesse,
                  ),
                  const SizedBox(width: Abstaende.s),
                  Expanded(
                    child: Text(
                      s == ReviewStufe.ruhe
                          ? 'Der Kunde sieht sich den Sprint an …'
                          : 'Kunden-Reaktion',
                      style: const TextStyle(
                        color: Farben.textPrimaer,
                        fontSize: typoLabel,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              // Stufe 2+: das Urteil.
              if (s.index >= ReviewStufe.urteil.index) ...[
                const SizedBox(height: Abstaende.m),
                Text(
                  widget.kundenreaktion,
                  style: const TextStyle(
                    color: Farben.textSekundaer,
                    fontSize: typoMikro,
                  ),
                ),
              ],
              // Stufe 3: der Bonus, hochgezaehlt.
              if (s == ReviewStufe.bonus && widget.bonus > 0) ...[
                const SizedBox(height: Abstaende.m),
                Container(
                  padding: const EdgeInsets.all(Abstaende.m),
                  decoration: BoxDecoration(
                    color: farbe.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(Radien.klein_),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.card_giftcard,
                          color: Farben.auszeichnung, size: 18),
                      const SizedBox(width: Abstaende.s),
                      const Text(
                        'Bonus ',
                        style: TextStyle(
                          color: Farben.textSekundaer,
                          fontSize: typoMikro,
                        ),
                      ),
                      const Spacer(),
                      ZahlTicker(
                        key: const Key('review-bonus'),
                        von: 0,
                        auf: widget.bonus,
                        dauer: BewegungsDauer.gross,
                        formatierer: formatGeld,
                        farbe: farbe,
                        stufe: Typo.text,
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
