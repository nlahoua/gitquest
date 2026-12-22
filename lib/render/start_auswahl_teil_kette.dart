part of 'start_auswahl.dart';

/// Das Ergebnis der Start-Dialogkette: Projektart, Periode, Sprintlaenge und
/// die gewaehlte Besetzung — genau die vier Dinge, die die drei Schritte
/// erfragen. Bewusst ein eigener Typ statt eines Tupels, damit die Schritte
/// sprechend bleiben.
class _StartKetteErgebnis {
  final Projektart art;
  final int projektTage;
  final int sprintTage;
  final TeamBesetzung besetzung;

  const _StartKetteErgebnis({
    required this.art,
    required this.projektTage,
    required this.sprintTage,
    required this.besetzung,
  });
}

/// UI-04 (Review 3): Der OPTIONALE „Anpassen"-Dialog.
///
/// Frueher eine dreistufige Pflicht-Kette (Art/Zeit/Team). Jetzt EIN Dialog
/// mit allen Wahlfeldern untereinander — freiwillig ueber „Anpassen"
/// erreichbar. Der Standardweg („Los geht's") braucht diesen Dialog NICHT.
///
/// Wichtig fuer Tests/Abdeckung: die Wahlfelder tragen weiterhin ihre Keys
/// (`kette-art-*`, `kette-tage-*`, `kette-sprint-*`) und das Team wird ueber
/// die TeamWahlKarte gewaehlt. Der Abschluss liefert wie zuvor ein
/// [_StartKetteErgebnis].
class _StartKetteDialog extends StatefulWidget {
  final Projektart startart;
  final int startTage;
  final int startSprintTage;
  final TeamBesetzung? startBesetzung;

  const _StartKetteDialog({
    required this.startart,
    required this.startTage,
    required this.startSprintTage,
    required this.startBesetzung,
  });

  @override
  State<_StartKetteDialog> createState() => _StartKetteDialogState();
}

class _StartKetteDialogState extends State<_StartKetteDialog> {
  late Projektart _art = widget.startart;
  late int _projektTage = widget.startTage;
  late int _sprintTage = widget.startSprintTage;
  late TeamBesetzung _besetzung = widget.startBesetzung ??
      TeamBesetzung(
        wahl: Teamwahl.vorlage(
            Teamstrategie.realistisch, widget.startart, widget.startTage),
        projektTage: widget.startTage,
      );

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Marke.kartenFlaeche,
      title: const Row(
        children: [
          Text(
            'Anpassen',
            style: TextStyle(color: Farben.textPrimaer, fontSize: typoText),
          ),
          SizedBox(width: Abstaende.s),
          Expanded(
            child: Text(
              'optional — sonst startet das Spiel sofort',
              style: TextStyle(
                  color: Farben.textGedaempft, fontSize: typoMetaHalbfein),
            ),
          ),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _schrittArt(),
              const SizedBox(height: Abstaende.l),
              _schrittZeit(),
              const SizedBox(height: Abstaende.l),
              const Text(
                'Wie stellt ihr das Team auf?',
                style: TextStyle(
                    color: Farben.textSekundaer, fontSize: typoBestandFliess),
              ),
              const SizedBox(height: Abstaende.s),
              TeamWahlKarte(
                besetzung: _besetzung,
                art: _art,
                projektTage: _projektTage,
                onWahlGeaendert: (b) => setState(() => _besetzung = b),
              ),
            ],
          ),
        ),
      ),
      actions: _aktionen(),
    );
  }

  /// Schritt 1: die Projektart. Dieselben vier Karten wie am Startbildschirm,
  /// hier als reine Auswahl in der Kette.
  Widget _schrittArt() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Die Art bestimmt Backlog, Aufwand und wer „fertig“ entscheidet.',
            style: TextStyle(
                color: Farben.textGedaempft, fontSize: typoMetaHalbfein),
          ),
          const SizedBox(height: 10),
          for (final a in Projektart.values) ...[
            InkWell(
              key: Key('kette-art-${a.name}'),
              borderRadius: BorderRadius.circular(Radien.klein),
              onTap: () => setState(() {
                if (_art != a) {
                  _art = a;
                  _projektTage = a.empfohleneTage;
                  _besetzung = TeamBesetzung(
                    wahl: Teamwahl.vorlage(
                      Teamstrategie.realistisch,
                      a,
                      a.empfohleneTage,
                    ),
                    projektTage: a.empfohleneTage,
                    ki: _besetzung.ki,
                  );
                }
              }),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: _art == a
                      ? Farben.akzent.withValues(alpha: 0.12)
                      : Marke.kartenFlaeche,
                  borderRadius: BorderRadius.circular(Radien.klein),
                  border: Border(
                    left: BorderSide(
                      color: _art == a ? Farben.akzent : Marke.rahmenKarte,
                      width: 3,
                    ),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      a.bezeichnung,
                      style: const TextStyle(
                        color: Farben.textPrimaer,
                        fontSize: typoLabel,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      a.beschreibung,
                      style: const TextStyle(
                          color: Farben.textGedaempft, fontSize: typoMikro),
                    ),
                    const SizedBox(height: 2),
                    // OEK-16: Das Geschaeftsmodell als Kurzzeile — die
                    // Kette zeigt damit nicht nur WAS gebaut wird, sondern
                    // auch WOHER das Geld kommt.
                    Text(
                      'Geschäftsmodell: ${Geschaeftsmodell.fuer(a).name}',
                      style: const TextStyle(
                          color: Farben.akzent, fontSize: typoMikro),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      );

  /// Schritt 2: Projektperiode und Sprintlaenge. Die Vorschlaege folgen der
  /// gewaehlten Art — die Periode bleibt aber frei.
  Widget _schrittZeit() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Projektperiode',
            style: TextStyle(
                color: Farben.textSekundaer,
                fontSize: typoBestandFliess,
                fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in SpielKonfiguration.periodenPresets)
                _ketteChip(
                  key: ValueKey('kette-tage-$t'),
                  text: '$t Tage',
                  aktiv: _projektTage == t,
                  onTap: () => setState(() => _projektTage = t),
                ),
              _ketteChip(
                key: const ValueKey('kette-tage-auto'),
                text: 'Auto (${_art.empfohleneTage})',
                aktiv: _projektTage == _art.empfohleneTage,
                onTap: () => setState(() => _projektTage = _art.empfohleneTage),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'Sprintlänge',
            style: TextStyle(
                color: Farben.textSekundaer,
                fontSize: typoBestandFliess,
                fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in SpielKonfiguration.sprintTagePresets)
                _ketteChip(
                  key: ValueKey('kette-sprint-$t'),
                  text: '$t Tage',
                  aktiv: _sprintTage == t,
                  onTap: () => setState(() => _sprintTage = t),
                ),
            ],
          ),
        ],
      );

  // Welle 5 (Kit-Migration, AAA-VIS-08): Startkette-Chip als [SpielChip].
  Widget _ketteChip({
    required Key key,
    required String text,
    required bool aktiv,
    required VoidCallback onTap,
  }) =>
      SpielChip(
        key: key,
        beschriftung: text,
        farbe: aktiv ? Farben.akzent : Farben.textGedaempft,
        onTap: onTap,
      );

  List<Widget> _aktionen() {
    // UI-04: EIN Dialog — kein „Zurueck/Weiter" mehr. „Abbrechen" schliesst
    // ohne Start, „Team steht — los" gibt die gewaehlten Werte gebuendelt
    // zurueck und startet das Spiel.
    //
    // Welle 9 (AAA-VIS-08): migriert auf die KOMPAKTE Kit-Form.
    // WARUM JETZT MIGRIERT: Welle 5 liess die Knoepfe stehen, weil der
    // [SpielKnopf] im engen actions-Slot um ~100 px ueberlief. Die neue
    // [SpielKnopf.kompakt]-Form erzwingt keine Mindestbreite und kuerzt den
    // Text (Ellipse) — die 44-dp-Hoehe (Tippziel) bleibt. Damit passen die
    // Knoepfe in den Slot UND tragen endlich die Spiel-Anmutung.
    final zurueck = SpielKnopf.kompakt(
      key: const Key('kette-zurueck'),
      beschriftung: 'Abbrechen',
      rolle: KnopfRolle.sekundaer,
      onDruck: () => Navigator.of(context).pop(),
    );
    final weiter = SpielKnopf.kompakt(
      key: const Key('kette-weiter'),
      beschriftung: 'Team steht — los',
      onDruck: () {
        Navigator.of(context).pop<_StartKetteErgebnis>(
          _StartKetteErgebnis(
            art: _art,
            projektTage: _projektTage,
            sprintTage: _sprintTage,
            besetzung: _besetzung,
          ),
        );
      },
    );
    return [zurueck, weiter];
  }
}
