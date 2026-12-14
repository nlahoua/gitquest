// R4-SON-02 (Variante b): Die FUSSZEILE der Spiel-Shell — Tagessteuerung,
// Auto-Takt-Leiste, Takt-Knopf und die Tages-Zusammenfassung.
//
// WARUM AUSGELAGERT:
//   spiel_shell.dart bleibt die State-Datei; die Ansichten werden bewusst
//   getrennt (Weg b). Diese Klassen sind REINE StatelessWidgets mit expliziter
//   Wert-/Callback-API. Die setState- und Timer-Logik bleibt im State.
//
// VERHALTEN BITGLEICH: derselbe Aufbau, nur als eigene Widgets parametrisiert.

import 'package:flutter/material.dart';

import '../core/huerden.dart';
import '../core/takt.dart';
import '../render/geld_bewegung.dart';
import '../render/marke.dart';
import '../render/tool_skin.dart';
import '../ui/format.dart';
import '../ui/komponenten/komponenten.dart';
import '../ui/tokens/tokens.dart';

/// Die Fusszeile (Tagessteuerung) — nur auf den Phasen-Screens sichtbar.
///
/// NAV-04: Ein geteilter Knopf. „Weiter" rueckt einen Tag vor (laeuft der
/// Auto-Takt, zeigt er „Pause"); der Pfeil daneben oeffnet das Zeit-Sheet
/// mit Bis Ereignis, Bis zur naechsten Entscheidung, +5 Tage und dem
/// Auto-Takt (an/aus + Tempo). Die Tages-Zusammenfassung bleibt als eine
/// Zeile ueber dem Knopf.
class SpielShellFusszeile extends StatelessWidget {
  final int tag;
  final int projektTage;

  /// Auto-Takt-Zustand.
  final Takt takt;

  /// Die Tages-Zusammenfassung des letzten Sprungs (null = keine).
  final SprungZusammenfassung? sprungZusammenfassung;

  /// Die leichten Huerden im Feed.
  final List<Huerde> leichteHuerdenFeed;

  /// Animationen an/aus (UI-02, Buchungs-Flug).
  final bool animationenAn;
  final double kapital;
  final int kapitalWarnStufe;

  final VoidCallback onNaechsterTag;
  final VoidCallback onAbschlussOeffnen;
  final VoidCallback onVorspulen;
  final VoidCallback onBisEreignis;
  final VoidCallback onBisEntscheidung;
  final VoidCallback onTaktUmschalten;
  final void Function(TaktTempo tempo) onTempoWaehlen;

  /// UX-04: Phasen-gebundene Aktion zusammen mit "Weiter" in EINER Leiste.
  final WerkzeugAktion? aktion;

  const SpielShellFusszeile({
    super.key,
    required this.tag,
    required this.projektTage,
    required this.takt,
    required this.sprungZusammenfassung,
    required this.leichteHuerdenFeed,
    required this.animationenAn,
    required this.kapital,
    required this.kapitalWarnStufe,
    required this.onNaechsterTag,
    required this.onAbschlussOeffnen,
    required this.onVorspulen,
    required this.onBisEreignis,
    required this.onBisEntscheidung,
    required this.onTaktUmschalten,
    required this.onTempoWaehlen,
    this.aktion,
  });

  /// NAV-04: Oeffnet das Zeit-Sheet mit allen Zeitfunktionen.
  void _zeigeZeitSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => SpielShellZeitSheet(
        takt: takt,
        onVorspulen: onVorspulen,
        onBisEreignis: onBisEreignis,
        onBisEntscheidung: onBisEntscheidung,
        onTaktUmschalten: onTaktUmschalten,
        onTempoWaehlen: onTempoWaehlen,
      ),
    );
  }

  void _zeigeDetailsSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(ctx).size.height * 0.70,
        ),
        child: Container(
          decoration: const BoxDecoration(
            color: Marke.kartenFlaeche,
            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
          ),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Meldungen des Sprungs',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: typoUeberschrift,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    key: const Key('details-schliessen'),
                    icon: const Icon(Icons.close, color: Colors.white70),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
              const Divider(color: Colors.white24),
              const SizedBox(height: 8),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: _baueAggregierteMeldungen(leichteHuerdenFeed),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _baueAggregierteMeldungen(List<Huerde> feed) {
    final Map<String, List<Huerde>> gruppen = {};
    for (final h in feed) {
      gruppen.putIfAbsent(h.titel, () => []).add(h);
    }

    final widgets = <Widget>[];
    int index = 0;
    for (final eintrag in gruppen.entries) {
      final titel = eintrag.key;
      final liste = eintrag.value;
      final count = liste.length;
      final tage = liste.map((e) => e.day).toList()..sort();
      final minTag = tage.first;
      final maxTag = tage.last;

      final kopfText = count == 1
          ? '$titel · Tag $minTag'
          : (minTag == maxTag
              ? '$titel · $count× an Tag $minTag'
              : '$titel · $count× zwischen Tag $minTag und $maxTag');

      var beschreibung = liste.first.beschreibung;
      if (beschreibung.startsWith(titel)) {
        beschreibung = beschreibung.substring(titel.length).trim();
        if (beschreibung.startsWith(':') ||
            beschreibung.startsWith('·') ||
            beschreibung.startsWith('-')) {
          beschreibung = beschreibung.substring(1).trim();
        }
      }

      widgets.add(Container(
        key: Key('details-huerde-$index'),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(8),
          border: const Border(
            left: BorderSide(color: Marke.hinweis, width: 3),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              kopfText,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: typoMetaHalbfein,
              ),
            ),
            if (beschreibung.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                beschreibung,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: typoMikro,
                ),
              ),
            ],
          ],
        ),
      ));
      index++;
    }
    return widgets;
  }

  @override
  Widget build(BuildContext context) {
    final z = sprungZusammenfassung;
    return Container(
      constraints: const BoxConstraints(maxHeight: 220),
      padding: const EdgeInsets.fromLTRB(
        Abstaende.m,
        Abstaende.s,
        Abstaende.m,
        Abstaende.m,
      ),
      decoration: BoxDecoration(
        color: Marke.kartenFlaeche,
        border: Border(
          top: BorderSide(color: Farben.rahmen.withValues(alpha: 0.7)),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // BUG-01: Genau eine kompakte Zeile, z. B. „9 Tage · Sprint-Planning steht an · +6.494 €",
          // mit einem Knopf "Details". Die Meldungen oeffnen sich im Bottom-Sheet.
          if (z != null) ...[
            SpielShellTagesZusammenfassungChip(
              zusammenfassung: z,
              hatDetails: leichteHuerdenFeed.isNotEmpty,
              onDetails: () => _zeigeDetailsSheet(context),
            ),
            if (z.kapitalDelta.abs() > 100) ...[
              const SizedBox(height: 6),
              BuchungsFlug(
                key: const Key('sprung-buchungs-flug'),
                betrag: z.kapitalDelta,
                kontostand: kapital,
                kapitalStufe: kapitalWarnStufe,
                animiert: animationenAn,
              ),
            ],
            const SizedBox(height: Abstaende.s),
          ],
          // UX-04: Die Aktionsleiste und Weiter sind in EINER Leiste zusammengelegt.
          if (aktion != null) ...[
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        aktion!.label,
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                        style: TextStyle(
                          color: aktion!.verfuegbar
                              ? Farben.textPrimaer
                              : Farben.textGedaempft,
                          fontSize: typoMetaHalbfein,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        aktion!.beschreibung,
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                        style: const TextStyle(
                          color: Farben.textGedaempft,
                          fontSize: typoMikro,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: Abstaende.s),
                SpielKnopf.kompakt(
                  key: Key('werkzeug-aktion-${aktion!.label}'),
                  beschriftung: aktion!.verfuegbar ? 'Ausführen' : 'wartet',
                  rolle: KnopfRolle.sekundaer,
                  onDruck: aktion!.verfuegbar ? aktion!.onTap : null,
                ),
              ],
            ),
            const SizedBox(height: Abstaende.s),
          ],
          // NAV-04: Ein geteilter Knopf. "Weiter" rueckt einen Tag vor;
          // laeuft der Auto-Takt, zeigt er "Pause". Der Pfeil daneben
          // oeffnet das Zeit-Sheet.
          Row(
            children: [
              Expanded(
                child: SpielKnopf(
                  key: const Key('naechsterTag'),
                  beschriftung: takt.laeuft
                      ? 'Pause'
                      : (tag < projektTage ? 'Weiter' : 'Abschluss ansehen'),
                  rolle: KnopfRolle.primaer,
                  kuerzen: true,
                  onDruck: takt.laeuft
                      ? onTaktUmschalten
                      : (tag < projektTage
                          ? onNaechsterTag
                          : onAbschlussOeffnen),
                ),
              ),
              const SizedBox(width: Abstaende.xs),
              if (tag < projektTage && !takt.laeuft) ...[
                Tooltip(
                  message: 'Bis zum nächsten Ereignis vorspulen (F)',
                  child: Semantics(
                    label: 'Bis zum nächsten Ereignis vorspulen',
                    button: true,
                    child: Material(
                      color: Farben.transparent,
                      child: InkWell(
                        key: const Key('weiter-bis-ereignis-direkt'),
                        borderRadius: BorderRadius.circular(KitRadien.chip),
                        onTap: onBisEreignis,
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 44),
                          padding: const EdgeInsets.symmetric(
                            horizontal: Abstaende.s,
                          ),
                          decoration: BoxDecoration(
                            color: Farben.flaeche2,
                            borderRadius: BorderRadius.circular(KitRadien.chip),
                            border: Border.all(
                              color: Farben.rahmenKarte.withValues(alpha: 0.9),
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.fast_forward_rounded,
                                size: 16,
                                color: Farben.akzentHell,
                              ),
                              SizedBox(width: Abstaende.xs),
                              Text(
                                'Sprung',
                                style: TextStyle(
                                  color: Farben.textPrimaer,
                                  fontSize: typoMikro,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: Abstaende.xs),
              ],
              SpielKnopf.icon(
                key: const Key('weiter-sheet'),
                beschriftung: 'Zeit & Tempo',
                iconData: Icons.arrow_drop_up,
                rolle: KnopfRolle.sekundaer,
                onDruck: () => _zeigeZeitSheet(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// NAV-04: Das Zeit-Sheet — alle Zeitfunktionen an einem Ort.
///
/// Sprung-Aktionen (Bis Ereignis, Bis Entscheidung, +5 Tage) schliessen das
/// Sheet und fuehren die Aktion aus; der Auto-Takt bleibt offen, damit der
/// Spieler Start/Pause und Tempo sieht.
class SpielShellZeitSheet extends StatefulWidget {
  final Takt takt;
  final VoidCallback onVorspulen;
  final VoidCallback onBisEreignis;
  final VoidCallback onBisEntscheidung;
  final VoidCallback onTaktUmschalten;
  final void Function(TaktTempo tempo) onTempoWaehlen;

  const SpielShellZeitSheet({
    super.key,
    required this.takt,
    required this.onVorspulen,
    required this.onBisEreignis,
    required this.onBisEntscheidung,
    required this.onTaktUmschalten,
    required this.onTempoWaehlen,
  });

  @override
  State<SpielShellZeitSheet> createState() => _SpielShellZeitSheetState();
}

class _SpielShellZeitSheetState extends State<SpielShellZeitSheet> {
  /// Fuehrt eine Sprung-Aktion aus und schliesst das Sheet.
  void _sprung(VoidCallback aktion) {
    Navigator.of(context).pop();
    aktion();
  }

  @override
  Widget build(BuildContext context) {
    return Sheet(
      titel: 'Zeit & Tempo',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sprungKnopf(
            key: const Key('bisEreignis'),
            icon: Icons.fast_forward,
            label: 'Bis Ereignis',
            onTap: () => _sprung(widget.onBisEreignis),
          ),
          const SizedBox(height: Abstaende.s),
          _sprungKnopf(
            key: const Key('bisEntscheidung'),
            icon: Icons.forward,
            label: 'Bis zur nächsten Entscheidung',
            onTap: () => _sprung(widget.onBisEntscheidung),
          ),
          const SizedBox(height: Abstaende.s),
          _sprungKnopf(
            key: const Key('tagVorspulen'),
            icon: Icons.skip_next,
            label: '+5 Tage',
            onTap: () => _sprung(widget.onVorspulen),
          ),
          const SizedBox(height: Abstaende.l),
          // Auto-Takt: Start/Pause + Tempo. Bleibt offen, damit der Spieler
          // den Zustand sieht; bei Aenderung wird das Sheet neu gezeichnet.
          SpielShellTaktLeiste(
            takt: widget.takt,
            onUmschalten: () {
              widget.onTaktUmschalten();
              setState(() {});
            },
            onTempoWaehlen: (t) {
              widget.onTempoWaehlen(t);
              setState(() {});
            },
          ),
        ],
      ),
    );
  }

  Widget _sprungKnopf({
    required Key key,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return SpielKnopf(
      key: key,
      beschriftung: label,
      icon: icon,
      rolle: KnopfRolle.sekundaer,
      onDruck: onTap,
    );
  }
}

/// Der Auto-Takt in der Fusszeile: Start/Pause, Tempo-Wahl und die Restzeit
/// bis zum naechsten faelligen Tag. Der Klick bleibt daneben unveraendert
/// bestehen — der Timer kommt ZUSAETZLICH.
class SpielShellTaktLeiste extends StatelessWidget {
  final Takt takt;
  final VoidCallback onUmschalten;
  final void Function(TaktTempo tempo) onTempoWaehlen;

  const SpielShellTaktLeiste({
    super.key,
    required this.takt,
    required this.onUmschalten,
    required this.onTempoWaehlen,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Der bestehende "Nächster Tag"-Knopf ist das Sofort-Vorruecken;
        // dieser Knopf schaltet nur den Auto-Takt an/aus.
        // Welle 9 (AAA-VIS-08): IconButton -> SpielKnopf.icon.
        // WARUM: Takt-Knopf ist icon-only; die Icon-Form zeigt das Symbol,
        // die Beschriftung dient als Semantik-Label (AAA-QA-01) und haelt
        // das Tippziel von 44 dp. Die Groesse wird NICHT mehr auf 40x36
        // gequetscht (das war unter dem 44-dp-Tippziel).
        SpielKnopf.icon(
          key: const Key('taktStartPause'),
          beschriftung: takt.laeuft ? 'Takt pausieren' : 'Takt starten',
          iconData: takt.laeuft ? Icons.pause : Icons.play_arrow,
          rolle: KnopfRolle.sekundaer,
          onDruck: takt.tempo.istPause ? null : onUmschalten,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: DropdownButton<TaktTempo>(
            key: const Key('taktTempo'),
            value: takt.tempo,
            isExpanded: true,
            dropdownColor: Marke.kartenFlaeche,
            underline: const SizedBox.shrink(),
            style: const TextStyle(
                color: Colors.white70, fontSize: typoMetaHalbfein),
            items: [
              for (final t in taktTempi)
                DropdownMenuItem(value: t, child: Text(t.titel)),
            ],
            onChanged: (t) {
              if (t == null) return;
              onTempoWaehlen(t);
            },
          ),
        ),
        const SizedBox(width: 6),
        // Restzeit bis zum naechsten Tag (nur, wenn der Takt laeuft).
        if (takt.laeuft)
          Text(
            '${(takt.restBisNaechstemTag.inMilliseconds / 1000).toStringAsFixed(1)}s',
            style:
                const TextStyle(color: Colors.white38, fontSize: typoMetaFein),
          ),
      ],
    );
  }
}

/// GP-ONB-03: Die Tages-Zusammenfassung nach einem Sprung — Tage, Grund und
/// die Kapital-Aenderung (gruen/rot).
class SpielShellTagesZusammenfassungChip extends StatelessWidget {
  final SprungZusammenfassung zusammenfassung;
  final bool hatDetails;
  final VoidCallback? onDetails;

  const SpielShellTagesZusammenfassungChip({
    super.key,
    required this.zusammenfassung,
    this.hatDetails = false,
    this.onDetails,
  });

  @override
  Widget build(BuildContext context) {
    final z = zusammenfassung;
    final farbe = z.kapitalDelta >= 0 ? Farben.erfolgText : Farben.gefahr;
    return Container(
      key: const Key('tages-zusammenfassung'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Marke.kartenFlaeche,
        borderRadius: BorderRadius.circular(Radien.klein_),
        border: const Border(left: BorderSide(color: Farben.akzent, width: 3)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${z.tage} ${z.tage == 1 ? 'Tag' : 'Tage'} · ${z.grund}',
              overflow: TextOverflow.ellipsis,
              style:
                  const TextStyle(color: Colors.white60, fontSize: typoMikro),
            ),
          ),
          const SizedBox(width: 6),
          // Welle 5 (Kit-Migration, AAA-MOT-04): Der Geldbetrag des Sprungs
          // ZAEHLT von 0 auf den Endwert hoch — der Kit-[ZahlTicker] mit
          // Tabellenziffern (kein Breiten-Springen).
          ZahlTicker(
            von: 0,
            auf: z.kapitalDelta,
            formatierer: formatGeld,
            farbe: farbe,
            stufe: Typo.metaFein,
          ),
          if (hatDetails) ...[
            const SizedBox(width: 8),
            SpielKnopf.kompakt(
              key: const Key('sprung-details-knopf'),
              beschriftung: 'Details',
              rolle: KnopfRolle.sekundaer,
              onDruck: onDetails,
            ),
          ],
        ],
      ),
    );
  }
}

/// Eine oeffentliche, unveraenderliche Sicht auf die Sprung-Zusammenfassung.
///
/// Der State haelt seine private [_SprungZusammenfassung]; fuer das Widget
/// wird sie hierueber uebergeben (Wert-API, kein Zugriff auf State-Felder).
class SprungZusammenfassung {
  final int tage;
  final double kapitalDelta;
  final String grund;
  const SprungZusammenfassung({
    required this.tage,
    required this.kapitalDelta,
    required this.grund,
  });
}
