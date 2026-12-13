// ARC-07: Teil der Akademie-Ansicht (`akademie_ansicht.dart`) — Trainingsbanner, Wiederholungskarte und Modulliste.
part of 'akademie_ansicht.dart';

extension on _AkademieAnsichtState {
  Widget _baueTrainingBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Abstaende.m,
        vertical: Abstaende.s,
      ),
      decoration: BoxDecoration(
        color: Farben.flaeche2,
        borderRadius: BorderRadius.circular(KitRadien.karte),
        border: Border.all(color: Farben.akzent.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(Abstaende.s),
                decoration: BoxDecoration(
                  color: Farben.akzent.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.fitness_center_rounded,
                    color: Farben.akzent, size: 20),
              ),
              const SizedBox(width: Abstaende.s),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Freies Training',
                      style: TextStyle(
                        color: Farben.textPrimaer,
                        fontSize: typoLabel,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Übe Aufgaben ohne Druck oder Budget-Einfluss',
                      style: TextStyle(
                        color: Farben.textGedaempft,
                        fontSize: typoMetaFein,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Abstaende.s),
          SizedBox(
            width: double.infinity,
            child: SpielKnopf.kompakt(
              key: const Key('akademie-freies-training'),
              rolle: KnopfRolle.primaer,
              icon: Icons.play_arrow_rounded,
              beschriftung: 'Training starten',
              onDruck: _starteFreiesTraining,
            ),
          ),
        ],
      ),
    );
  }

  /// TR-05: Karte für den Fehlerstapel („Wiederholen, was schiefging“).
  Widget _baueWiederholungskarte() {
    final hatFehler = _fortschritt.hatFehler;
    final anzahl = _fortschritt.anzahlFehler;

    return Container(
      key: const Key('akademie-wiederholungskarte'),
      padding: const EdgeInsets.symmetric(
        horizontal: Abstaende.m,
        vertical: Abstaende.s,
      ),
      decoration: BoxDecoration(
        color: Farben.flaeche2,
        borderRadius: BorderRadius.circular(KitRadien.karte),
        border: Border.all(
          color: hatFehler
              ? Farben.warnung.withValues(alpha: 0.5)
              : Farben.erfolg.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(Abstaende.s),
                decoration: BoxDecoration(
                  color: hatFehler
                      ? Farben.warnung.withValues(alpha: 0.15)
                      : Farben.erfolg.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  hatFehler ? Icons.replay_rounded : Icons.check_circle_outline,
                  color: hatFehler ? Farben.warnung : Farben.erfolg,
                  size: 20,
                ),
              ),
              const SizedBox(width: Abstaende.s),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Flexible(
                          child: Text(
                            'Wiederholen, was schiefging',
                            style: TextStyle(
                              color: Farben.textPrimaer,
                              fontSize: typoLabel,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (hatFehler) ...[
                          const SizedBox(width: Abstaende.s),
                          Container(
                            key: const Key('akademie-fehler-anzahl'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Farben.warnung.withValues(alpha: 0.2),
                              borderRadius:
                                  BorderRadius.circular(KitRadien.chip),
                            ),
                            child: Text(
                              '$anzahl',
                              style: const TextStyle(
                                color: Farben.warnung,
                                fontSize: typoMikro,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hatFehler
                          ? '$anzahl ${anzahl == 1 ? "Aufgabe" : "Aufgaben"} im Fehlerstapel — jetzt gezielt wiederholen!'
                          : 'Keine offenen Fehler — alle wiederholten Aufgaben gemeistert!',
                      key: hatFehler
                          ? null
                          : const Key('akademie-wiederholen-leer'),
                      style: TextStyle(
                        color: hatFehler
                            ? Farben.textSekundaer
                            : Farben.erfolgText,
                        fontSize: typoMetaFein,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (hatFehler) ...[
            const SizedBox(height: Abstaende.s),
            SpielKnopf.kompakt(
              key: const Key('akademie-wiederholen-knopf'),
              rolle: KnopfRolle.primaer,
              icon: Icons.replay_rounded,
              beschriftung: 'Fehler wiederholen ($anzahl)',
              onDruck: _starteWiederholung,
            ),
          ],
        ],
      ),
    );
  }

  Widget _baueUebersichtHeader() {
    final freigeschaltet = AkademieKatalog.module
        .where((m) => _fortschritt.istModulFreigeschaltet(m))
        .length;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Flexible(
          child: Text(
            'Lernpfad-Module',
            style: TextStyle(
              color: Farben.textPrimaer,
              fontSize: typoLabel,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: Abstaende.xs),
        Flexible(
          child: Text(
            '$freigeschaltet von ${AkademieKatalog.module.length} freigeschaltet',
            textAlign: TextAlign.end,
            style: const TextStyle(
              color: Farben.textGedaempft,
              fontSize: typoMetaFein,
            ),
          ),
        ),
      ],
    );
  }

  Widget _baueModulListe() {
    final module = AkademieKatalog.module;
    return Column(
      key: const Key('akademie-modul-liste'),
      children: [
        for (final m in module) _baueModulKarte(m),
      ],
    );
  }

  Widget _baueModulKarte(AkademieModul modul) {
    final freigeschaltet = _fortschritt.istModulFreigeschaltet(modul);
    final geloest = _fortschritt.geloesteAufgabenInModul(modul);
    final gesamt = modul.anzahlAufgaben;
    final abgeschlossen = _fortschritt.istModulAbgeschlossen(modul);

    return Container(
      key: Key('akademie-modul-${modul.id}'),
      margin: const EdgeInsets.only(bottom: Abstaende.s),
      decoration: BoxDecoration(
        color: freigeschaltet
            ? Farben.flaeche1
            : Farben.flaeche1.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(KitRadien.karte),
        border: Border.all(
          color: abgeschlossen
              ? Farben.erfolg.withValues(alpha: 0.3)
              : freigeschaltet
                  ? Farben.rahmenKarte
                  : Farben.rahmen.withValues(alpha: 0.2),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(KitRadien.karte),
          onTap: () {
            if (!freigeschaltet) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Modul gesperrt: Erreiche Stufe ${modul.stufe} im Einstufungstest oder schließe vorherige Module ab.',
                  ),
                  duration: const Duration(seconds: 3),
                ),
              );
              return;
            }
            _oeffneLernkarte(modul);
          },
          child: Padding(
            padding: const EdgeInsets.all(Abstaende.m),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(Abstaende.s),
                  decoration: BoxDecoration(
                    color: abgeschlossen
                        ? Farben.erfolg.withValues(alpha: 0.15)
                        : freigeschaltet
                            ? Farben.flaeche3
                            : Farben.flaeche2,
                    borderRadius: BorderRadius.circular(KitRadien.chip),
                  ),
                  child: Icon(
                    abgeschlossen
                        ? Icons.check_circle_rounded
                        : freigeschaltet
                            ? Icons.school
                            : Icons.lock_outline,
                    key: freigeschaltet
                        ? null
                        : Key('modul-gesperrt-${modul.id}'),
                    color: abgeschlossen
                        ? Farben.erfolg
                        : freigeschaltet
                            ? Farben.akzent
                            : Farben.textGedaempft,
                    size: 20,
                  ),
                ),
                const SizedBox(width: Abstaende.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              modul.titel,
                              style: TextStyle(
                                color: freigeschaltet
                                    ? Farben.textPrimaer
                                    : Farben.textGedaempft,
                                fontSize: typoLabel,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: freigeschaltet
                                  ? Farben.flaeche4
                                  : Farben.flaeche3,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              freigeschaltet
                                  ? 'Stufe ${modul.stufe}'
                                  : 'Gesperrt',
                              key: freigeschaltet
                                  ? null
                                  : Key('modul-status-gesperrt-${modul.id}'),
                              style: TextStyle(
                                color: freigeschaltet
                                    ? Farben.akzent
                                    : Farben.textGedaempft,
                                fontSize: typoMikro,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        modul.beschreibung,
                        style: TextStyle(
                          color: freigeschaltet
                              ? Farben.textGedaempft
                              : Farben.textGedaempft.withValues(alpha: 0.6),
                          fontSize: typoMetaFein,
                        ),
                      ),
                      const SizedBox(height: Abstaende.xs),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              freigeschaltet
                                  ? (abgeschlossen
                                      ? 'Alle $gesamt Aufgaben gelöst'
                                      : '$geloest / $gesamt gelöst · Thema: ${modul.thema}')
                                  : 'Erfordert Stufe ${modul.stufe}',
                              style: TextStyle(
                                color: abgeschlossen
                                    ? Farben.erfolg
                                    : Farben.textGedaempft,
                                fontSize: typoMikro,
                                fontWeight: abgeschlossen
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                              ),
                            ),
                          ),
                          const SizedBox(width: Abstaende.xs),
                          if (freigeschaltet) ...[
                            IconButton(
                              key: Key('modul-lernkarte-knopf-${modul.id}'),
                              icon: const Icon(Icons.menu_book_rounded,
                                  size: 18, color: Farben.akzent),
                              tooltip: 'Lernkarte anzeigen',
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              onPressed: () => _oeffneLernkarte(modul),
                            ),
                            const SizedBox(width: Abstaende.s),
                            const Icon(
                              Icons.arrow_forward_ios,
                              size: 12,
                              color: Farben.textGedaempft,
                            ),
                          ] else
                            const Icon(
                              Icons.lock,
                              size: 12,
                              color: Farben.textGedaempft,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
