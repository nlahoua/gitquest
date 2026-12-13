// Team-Screen — die laufende Besetzung und ihre Aenderungen (TW-03).
//
// WARUM ES DIESE DATEI GIBT
//   Die Start-Dialogkette waehlt die Besetzung EINMAL. Danach zeigt dieses
//   Widget, was daraus geworden ist — und erlaubt die zwei Aenderungen,
//   die der Spieler wirklich hat:
//
//     * AUFSTOCKEN — eine neue Kraft kommt an einem Tag. Sie startet mit
//       Einarbeitung bei NULL: der Tagessatz laeuft sofort, die Leistung
//       noch nicht. Genau das ist die Kostenfalle (siehe [Aufstockung]).
//     * ENTLASSEN — eine Kraft geht. Auch das ist nicht gratis: die
//       Abfindung kostet einen Monatslohn (siehe [Entlassung]).
//
//   Beide Aenderungen sind durch [TeamAenderungen] gedeckelt: hoechstens
//   zwei pro Sprint. Der Deckel macht daraus einen Handel statt eines
//   Schiebereglers.
//
//   Das Widget rechnet NICHTS selbst (SIM-02): Kosten und Grenzen kommen
//   aus dem Kern. Es stellt dar und meldet die Absicht zurueck.
//
// Determinismus (SIM-01): feste Rechnungen, kein Zufall.

import 'package:flutter/material.dart';
import '../core/projektart.dart';
import '../core/teamwahl.dart';
import '../core/vertrag.dart';
import 'marke.dart';
import '../ui/format.dart';
import '../ui/komponenten/komponenten.dart';
import '../ui/tokens/tokens.dart';

/// Zeigt die Besetzung und erlaubt Aufstockung/Entlassung.
///
/// Der Aufrufer haelt die Buecher ([TeamAenderungen]) und die Rolle des
/// Teams; jede geplante Aenderung kommt ueber die beiden Callbacks zurueck.
/// Der Screen selbst entscheidet nie, ob eine Aenderung ERLAUBT ist — er
/// fragt [TeamAenderungen.darfAendern] und sperrt die Knoepfe danach.
class TeamAenderungsKarte extends StatelessWidget {
  /// Die aktuelle Besetzung (Rollen-Ids der laufenden Partie).
  final List<Rolle> rollen;

  /// Die Projektart — fuer das Rollenangebot beim Aufstocken.
  final Projektart art;

  /// Die bereits gebuchten Aenderungen dieser Partie.
  final TeamAenderungen aenderungen;

  /// Der aktuelle Sprint (0-basiert) und seine Laenge.
  final int sprint;
  final int sprintTage;

  /// Der Tag, an dem eine Aenderung wirken soll (i.d.R. der heutige Tag).
  final int tag;

  /// Meldet eine geplante Aufstockung. Nichts passiert, wenn der Deckel
  /// des Sprints erreicht ist — das prueft dieser Screen ueber
  /// [TeamAenderungen.darfAendern].
  final void Function(Aufstockung) onAufstocken;

  /// Meldet eine geplante Entlassung (ebenfalls gedeckelt).
  final void Function(Entlassung) onEntlassen;

  const TeamAenderungsKarte({
    super.key,
    required this.rollen,
    required this.art,
    required this.aenderungen,
    required this.sprint,
    required this.sprintTage,
    required this.tag,
    required this.onAufstocken,
    required this.onEntlassen,
  });

  bool get _darfAendern => aenderungen.darfAendern(sprint, sprintTage);

  /// Rollen, die zu dieser Projektart passen — dieselbe Regel wie bei der
  /// Start-Teamwahl, damit es keine zweite Eignungsliste gibt.
  List<Rolle> get _aufstockbar =>
      RollenKatalog.alle.where((r) => RollenKatalog.passtZu(r, art)).toList();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('team-aenderungen'),
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: BoxDecoration(
        color: Marke.kartenFlaeche,
        borderRadius: BorderRadius.circular(Radien.mittel),
        border: Border.all(color: Farben.aktionsSockel),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _kopfBesetzung(),
          const SizedBox(height: 10),
          _deckel(),
          const SizedBox(height: Abstaende.m),
          const Text(
            'Aufstocken',
            style: TextStyle(
              color: Colors.white70,
              fontSize: typoBestandFliess,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: Abstaende.xs),
          const Text(
            'Eine neue Kraft kommt heute und startet mit Einarbeitung. '
            'Der Tagessatz läuft sofort, die Leistung noch nicht.',
            style: TextStyle(color: Colors.white38, fontSize: typoMikro),
          ),
          const SizedBox(height: 6),
          for (final r in _aufstockbar) ...[
            _aufstockZeile(r),
            const SizedBox(height: 6),
          ],
          const SizedBox(height: 6),
          const Text(
            'Entlassen',
            style: TextStyle(
              color: Colors.white70,
              fontSize: typoBestandFliess,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: Abstaende.xs),
          const Text(
            'Eine Kraft geht heute. Die Abfindung ist ein Monatslohn.',
            style: TextStyle(color: Colors.white38, fontSize: typoMikro),
          ),
          const SizedBox(height: 6),
          if (rollen.isEmpty)
            const Text(
              'Keine Kräfte im Team.',
              style: TextStyle(color: Colors.white38, fontSize: typoMetaFein),
            )
          else
            ...() {
              final seen = <Rolle, int>{};
              final widgets = <Widget>[];
              for (final r in rollen) {
                final idx = seen[r] ?? 0;
                seen[r] = idx + 1;
                widgets.add(_entlassZeile(r, idx));
                widgets.add(const SizedBox(height: 6));
              }
              return widgets;
            }(),
        ],
      ),
    );
  }

  Widget _kopfBesetzung() {
    final besetzung = TeamBesetzung(
      wahl: _zaehle(rollen),
      projektTage: sprintTage * (sprint + 1),
    );
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Marke.hintergrund,
        borderRadius: BorderRadius.circular(Radien.klein),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.groups, color: Colors.amber, size: 16),
              const SizedBox(width: 6),
              const Text(
                'Eure Besetzung',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: typoLabel,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Text(
                '${besetzung.koepfe} Köpfe',
                style:
                    const TextStyle(color: Colors.white70, fontSize: typoMikro),
              ),
            ],
          ),
          const SizedBox(height: 6),
          for (final e in _zaehle(rollen))
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text(
                '•  ${e.anzahl}× ${e.rolle.bezeichnung} '
                '(${_eur(e.rolle.stundensatz)}/h)',
                style: const TextStyle(
                    color: Colors.white70, fontSize: typoMetaFein),
              ),
            ),
          const SizedBox(height: Abstaende.xs),
          Text(
            'Tagessatz ${_eur(besetzung.tagessatz)} · '
            'Leistung ${_zahl(besetzung.leistungProTag)} P/Tag · '
            '${_eur(besetzung.euroProPunkt)} je Punkt',
            style: const TextStyle(color: Colors.white54, fontSize: typoMikro),
          ),
        ],
      ),
    );
  }

  /// Der Aenderungs-Deckel: sichtbar, damit „geht gerade nicht" erklaert
  /// ist, statt den Knopf nur wirkungslos zu machen.
  Widget _deckel() {
    final imSprint = aenderungen.imSprint(sprint, sprintTage);
    final farbe = _darfAendern ? Farben.erfolgText : Farben.warnung;
    return Row(
      children: [
        Icon(
          _darfAendern ? Icons.lock_open : Icons.lock,
          size: 14,
          color: farbe,
        ),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            _darfAendern
                ? 'Noch ${plural(TeamAenderungen.proSprint - imSprint, 'Änderung', 'Änderungen')} '
                    'in diesem Sprint.'
                : 'Deckel erreicht: höchstens '
                    '${TeamAenderungen.proSprint} Änderungen pro Sprint.',
            style: TextStyle(color: farbe, fontSize: typoMikro),
          ),
        ),
      ],
    );
  }

  Widget _aufstockZeile(Rolle r) {
    final a = Aufstockung(r, tag);
    return _zeile(
      key: Key('aufstocken-${r.id}'),
      titel: r.bezeichnung,
      detail: 'Tagessatz ${_eur(a.tagessatz)} · '
          'verlorene Punkte ${_zahl(a.verlorenePunkte)} · '
          '${a.verloreneStunden.round()} h Einarbeitung',
      knopfText: 'Aufstocken',
      farbe: const Color(0xFF5FD08A),
      aktiv: _darfAendern,
      onTap: () => onAufstocken(a),
    );
  }

  Widget _entlassZeile(Rolle r, int idx) {
    final e = Entlassung(r, tag);
    return _zeile(
      key: Key(idx == 0 ? 'entlassen-${r.id}' : 'entlassen-${r.id}-$idx'),
      titel: r.bezeichnung,
      detail: 'Abfindung ${_eur(e.abfindung)}',
      knopfText: 'Entlassen',
      farbe: Farben.gefahr,
      aktiv: _darfAendern,
      onTap: () => onEntlassen(e),
    );
  }

  Widget _zeile({
    required Key key,
    required String titel,
    required String detail,
    required String knopfText,
    required Color farbe,
    required bool aktiv,
    required VoidCallback onTap,
  }) =>
      Container(
        key: key,
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: Marke.hintergrund,
          borderRadius: BorderRadius.circular(Radien.klein),
          border: const Border(
            left: BorderSide(color: Marke.rahmenKarte, width: 3),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titel,
                    style: const TextStyle(
                        color: Colors.white, fontSize: typoMikro),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    detail,
                    style: const TextStyle(
                        color: Colors.white54, fontSize: typoMikro),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            // Welle 5 (Kit-Migration, AAA-VIS-08): Der Rollen-Knopf als
            // [SpielKnopf] (primaer). Ist die Rolle nicht verfuegbar, bleibt
            // onDruck null — der Kit-Knopf wirkt dann deaktiviert.
            SpielKnopf(
              beschriftung: knopfText,
              rolle: KnopfRolle.primaer,
              onDruck: aktiv ? onTap : null,
            ),
          ],
        ),
      );

  /// Fasst die flache Rollenliste zu Rollenwahlen je Id zusammen.
  List<Rollenwahl> _zaehle(List<Rolle> rollen) {
    final zaehler = <String, int>{};
    for (final r in rollen) {
      zaehler[r.id] = (zaehler[r.id] ?? 0) + 1;
    }
    return [
      for (final e in zaehler.entries)
        Rollenwahl(RollenKatalog.nachId(e.key), e.value),
    ];
  }

  String _eur(double v) => v.isFinite ? formatGeld(v) : '—';

  String _zahl(double v) {
    if (v == v.roundToDouble()) return v.round().toString();
    return v.toStringAsFixed(1);
  }
}
