// DAR-01 (Review 5): DIE FIRMENAKTE als eigene Sicht.
//
// WARUM ES DIESE DATEI GIBT
//   Das Finanz-Cockpit im HUD zeigt vier Zahlen; ein Tipp darauf soll die
//   FIRMENAKTE oeffnen (Abnahme DAR-01). Die Firmenakte gab es bisher nur als
//   Kapitel im Abschluss-Report (DAR-02). Diese Sicht holt sie ins laufende
//   Spiel — sie zeigt dieselben Ableitungen ([Firmenakte]) plus das Cockpit.
//
// KEIN ZWEITES WISSEN: die Sicht rechnet NICHTS. Sie ordnet nur an, was
// [Firmenakte] und [FinanzCockpit] bereits aus dem Hauptbuch abgeleitet haben.

import 'package:flutter/material.dart';

import '../core/finanz_cockpit.dart';
import '../core/firmenakte.dart';
import '../core/geldfluss.dart';
import '../ui/tokens/tokens.dart';
import 'finanz_cockpit.dart';
import 'geldfluss_bild.dart';
import 'marke.dart';

/// Die Firmenakte: die vier Cockpit-Zahlen, die GuV, die Bilanz und der
/// Kapitalfluss. [tage] ist der laufende Spieltag (nur fuer die Ueberschrift).
class FirmenakteSicht extends StatelessWidget {
  final Firmenakte akte;
  final FinanzCockpit cockpit;
  final int tage;

  /// UX-06: Filtert auf den gewaehlten Untertab ('guv', 'bilanz', 'geldfluss' oder null fuer alles).
  final String? abschnitt;

  const FirmenakteSicht({
    super.key,
    required this.akte,
    required this.cockpit,
    required this.tage,
    this.abschnitt,
  });

  @override
  Widget build(BuildContext context) {
    final alle = abschnitt == null;
    final zeigeGuv = alle || abschnitt == 'guv';
    final zeigeBilanz = alle || abschnitt == 'bilanz';
    final zeigeFluss = alle || abschnitt == 'geldfluss';

    return ListView(
      key: const Key('firmenakte-sicht'),
      padding: const EdgeInsets.fromLTRB(
          Abstaende.m, Abstaende.m, Abstaende.m, Abstaende.xxl),
      children: [
        _kopf(),
        if (alle) ...[
          const SizedBox(height: Abstaende.m),
          _cockpit(),
        ],
        if (zeigeGuv) ...[
          const SizedBox(height: Abstaende.m),
          _gruppe('guv', 'Gewinn- und Verlustrechnung (GuV)', [
            ('Erträge', akte.ertraege.fold<double>(0, (a, p) => a + p.betrag)),
            (
              'Aufwendungen',
              akte.aufwendungen.fold<double>(0, (a, p) => a + p.betrag)
            ),
            ('Ergebnis', akte.ergebnis),
          ]),
        ],
        if (zeigeBilanz) ...[
          const SizedBox(height: Abstaende.s),
          _gruppe('bilanz', 'Bilanz', [
            ('Aktiva', akte.aktiva),
            ('Passiva', akte.passiva),
            ('Anlagevermögen', akte.anlagevermoegen),
            ('Eigenkapital', akte.eigenkapital),
            ('Verbindlichkeiten', akte.verbindlichkeiten),
          ]),
        ],
        if (zeigeFluss) ...[
          const SizedBox(height: Abstaende.s),
          _gruppe('kapitalfluss', 'Kapitalfluss', [
            (
              'Einzahlungen',
              akte.einzahlungen.fold<double>(0, (a, p) => a + p.betrag)
            ),
            (
              'Auszahlungen',
              akte.auszahlungen.fold<double>(0, (a, p) => a + p.betrag)
            ),
            ('Kasse', akte.kasse),
          ]),
          const SizedBox(height: Abstaende.s),
          // DAR-03: der Kapitalfluss nicht nur als Zahlenblock, sondern als
          // BILD — links was hereinkommt, rechts was hinausgeht, dazwischen der
          // Saldo. Beides stammt aus derselben Firmenakte (kein zweites Wissen).
          GeldflussBild(fluss: Geldfluss.aus(akte)),
        ],
        if (alle) ...[
          const SizedBox(height: Abstaende.s),
          _partie(),
        ],
      ],
    );
  }

  Widget _kopf() => Row(
        children: [
          const Expanded(
            child: Text(
              'Firmenakte',
              style: TextStyle(
                color: Farben.textPrimaer,
                fontSize: typoTextKlein,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Text(
            'Tag $tage',
            style: const TextStyle(
                color: Farben.textGedaempft, fontSize: typoMikro),
          ),
        ],
      );

  /// Die vier Cockpit-Zahlen — dieselbe Leiste wie im HUD, hier mit etwas
  /// Luft, damit das Antippen im HUD sichtbar dieselben Werte zeigt.
  Widget _cockpit() => FinanzCockpitLeiste(cockpit: cockpit, onTipp: () {});

  /// Eine Kennzahlen-Gruppe: Zeilen aus Label/Wert, Ergebnis farbig.
  Widget _gruppe(
      String schluessel, String titel, List<(String, double)> zeilen) {
    return Container(
      key: Key('firmenakte-$schluessel'),
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: BoxDecoration(
        color: Marke.kartenFlaeche,
        borderRadius: BorderRadius.circular(Radien.mittel_),
        border: Border.all(color: Marke.rahmenKarte),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titel,
            style: const TextStyle(
              color: Farben.textPrimaer,
              fontSize: typoMikro,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: Abstaende.xs),
          for (final z in zeilen)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      z.$1,
                      style: const TextStyle(
                          color: Farben.textSekundaer, fontSize: typoMikro),
                    ),
                  ),
                  Text(
                    FinanzCockpitLeiste.eur(z.$2),
                    style: TextStyle(
                      color: z.$2 < 0 ? Farben.gefahr : Farben.textPrimaer,
                      fontSize: typoMikro,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// Die Partie-Zeile: ist die Bilanz ausgeglichen? (Phase-1-Gate.)
  Widget _partie() => Row(
        key: const Key('firmenakte-bilanz-ausgeglichen'),
        children: [
          Icon(
            akte.bilanzAusgeglichen
                ? Icons.check_circle_outline
                : Icons.error_outline,
            color: akte.bilanzAusgeglichen ? Farben.erfolgText : Farben.gefahr,
            size: 14,
          ),
          const SizedBox(width: Abstaende.xs),
          Text(
            akte.bilanzAusgeglichen
                ? 'Die Bilanz ist ausgeglichen (Aktiva = Passiva).'
                : 'Die Bilanz ist NICHT ausgeglichen.',
            style: const TextStyle(
                color: Farben.textSekundaer, fontSize: typoMikro),
          ),
        ],
      );
}
