// ARC-07: Teil des Aufgaben-Sheets (`code_review_sheet.dart`) — Aufloesung, Team-Reaktionen und Spuren-Tabelle.
part of 'code_review_sheet.dart';

extension on _RaetselSheetState {
  Widget _aufloesung() {
    final r = widget.raetsel;
    final richtig = _istRichtig ?? (_gewaehlt == r.richtig);

    final String titel;
    if (r.format == AufgabenFormat.fehlerzeile) {
      if (richtig) {
        titel = r.effektiveFehlerZeile == 0
            ? 'Richtig: Kein Fehler im Code.'
            : 'Richtig: Fehler in Zeile ${r.effektiveFehlerZeile} gefunden!';
      } else {
        titel = _gewaehlt == 0
            ? 'Falsch — du hast „Kein Fehler“ gewählt.'
            : 'Falsch — du hast Zeile $_gewaehlt gewählt.';
      }
    } else if (r.format == AufgabenFormat.multipleChoice) {
      final gewaehltText =
          _gewaehlt != null && _gewaehlt! >= 0 && _gewaehlt! < r.optionen.length
              ? r.optionen[_gewaehlt!]
              : '';
      titel = richtig
          ? 'Richtig: ${r.richtigeOption}'
          : 'Falsch — du hast „$gewaehltText“ gewählt.';
    } else if (r.format == AufgabenFormat.versionVergleich) {
      final zielVersion =
          (r.bessereVersion ?? 0) == 0 ? 'Version A' : 'Version B';
      final kritText = (r.kriterien != null &&
              r.richtigesKriterium != null &&
              r.richtigesKriterium! < r.kriterien!.length)
          ? r.kriterien![r.richtigesKriterium!]
          : (r.optionen.isNotEmpty
              ? r.optionen[r.richtig]
              : 'Kriterium erfüllt');
      titel = richtig
          ? 'Richtig: $zielVersion ist die bessere Wahl ($kritText)!'
          : 'Falsch — empfohlen wird $zielVersion ($kritText).';
    } else if (r.format == AufgabenFormat.testAuswahl) {
      final ziel = r.fehlschlagenderTest ?? r.richtig;
      titel = richtig
          ? 'Richtig: Test ${ziel + 1} schlägt fehl und findet den Fehler!'
          : 'Falsch — der gewählte Test besteht. Test ${ziel + 1} schlägt fehl!';
    } else {
      titel = richtig ? 'Richtig gelöst!' : 'Leider noch nicht ganz richtig.';
    }

    final String? fehlschluss;
    if (richtig) {
      fehlschluss = null;
    } else if (r.format == AufgabenFormat.multipleChoice && _gewaehlt != null) {
      fehlschluss = r.fehlschluss[_gewaehlt];
    } else if (r.format == AufgabenFormat.fehlerzeile && _gewaehlt != null) {
      fehlschluss = r.fehlschluss[_gewaehlt] ??
          'Zeile $_gewaehlt ist fehlerfrei. Der tatsächliche Fehler liegt in Zeile ${r.effektiveFehlerZeile}.';
    } else {
      fehlschluss = r.fehlschluss[_gewaehlt ?? 0];
    }

    return Container(
      key: const Key('raetsel-aufloesung'),
      width: double.infinity,
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: BoxDecoration(
        color: richtig
            ? Farben.erfolg.withValues(alpha: 0.15)
            : Farben.rotDunkel.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(KitRadien.karte),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                richtig ? Icons.check_circle : Icons.cancel,
                color: richtig ? Farben.erfolg : Farben.rotDunkel,
                size: 18,
              ),
              const SizedBox(width: Abstaende.s),
              Expanded(
                child: Text(
                  titel,
                  style: TextStyle(
                    color: richtig ? Farben.erfolg : Farben.rotDunkel,
                    fontSize: typoLabel,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (richtig && widget.bonusBetrag > 0) ...[
                const SizedBox(width: Abstaende.s),
                Container(
                  key: const Key('raetsel-bonus-badge'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: Abstaende.s,
                    vertical: Abstaende.xs,
                  ),
                  decoration: BoxDecoration(
                    color: Farben.erfolg.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(KitRadien.kreis),
                    border:
                        Border.all(color: Farben.erfolg.withValues(alpha: 0.5)),
                  ),
                  child: Text(
                    '+${formatGeld(widget.bonusBetrag)} Bonus',
                    style: const TextStyle(
                      color: Farben.erfolgText,
                      fontSize: typoMetaFein,
                      fontWeight: FontWeight.w800,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: Abstaende.s),
          Text(
            r.erklaerung,
            style: const TextStyle(
                color: Farben.textPrimaer, fontSize: typoTextKlein),
          ),
          if (fehlschluss != null && fehlschluss.isNotEmpty) ...[
            const SizedBox(height: Abstaende.s),
            Text(
              r.format == AufgabenFormat.multipleChoice
                  ? 'Warum „${_gewaehlt != null && _gewaehlt! >= 0 && _gewaehlt! < r.optionen.length ? r.optionen[_gewaehlt!] : ''}" falsch ist: $fehlschluss'
                  : 'Fehlschluss: $fehlschluss',
              style: const TextStyle(
                  color: Farben.textGedaempft, fontSize: typoMetaFein),
            ),
          ],
          if (r.format == AufgabenFormat.versionVergleich) ...[
            const SizedBox(height: Abstaende.s),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Farben.flaeche3,
                borderRadius: BorderRadius.circular(KitRadien.karte),
              ),
              child: Text(
                'Entscheidungskriterium: ${(r.kriterien != null && r.richtigesKriterium != null && r.richtigesKriterium! < r.kriterien!.length) ? r.kriterien![r.richtigesKriterium!] : (r.optionen.isNotEmpty ? r.optionen[r.richtig] : "")}',
                style: const TextStyle(
                  color: Farben.akzent,
                  fontSize: typoMetaFein,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
          if (r.format == AufgabenFormat.wertVerfolgen) ...[
            _baueSpurenTabelle(r),
          ],
          // LO-05: Sprüche und Reaktionen im Team
          _baueTeamReaktion(richtig),
          const SizedBox(height: Abstaende.s),
          SizedBox(
            width: double.infinity,
            child: SpielKnopf(
              key: const Key('raetsel-weiter'),
              rolle: KnopfRolle.primaer,
              beschriftung: 'Weiter',
              onDruck: () => Navigator.of(context).pop(),
            ),
          ),
        ],
      ),
    );
  }

  /// LO-05: Sprüche und Reaktionen im Team auf richtige/falsche Antworten.
  Widget _baueTeamReaktion(bool richtig) {
    final reaktion = TeamReaktionenKatalog.waehleReaktion(
      richtig: richtig,
      raetselId: widget.raetsel.id,
      bevorzugterSprecher: widget.autorName,
    );

    return Container(
      key: const Key('team-reaktion-spruch'),
      margin: const EdgeInsets.only(top: Abstaende.s),
      padding: const EdgeInsets.symmetric(
        horizontal: Abstaende.m,
        vertical: Abstaende.s,
      ),
      decoration: BoxDecoration(
        color: Farben.flaeche3,
        borderRadius: BorderRadius.circular(KitRadien.karte),
        border: Border.all(
          color: (richtig ? Farben.erfolg : Farben.warnung)
              .withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Portraet(
            key: const Key('team-reaktion-avatar'),
            groesse: 28,
            farbe: richtig ? Farben.erfolg : Farben.warnung,
          ),
          const SizedBox(width: Abstaende.s),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${reaktion.sprecher} (${reaktion.sprecherRolle}):',
                  key: const Key('team-reaktion-autor'),
                  style: TextStyle(
                    color: richtig ? Farben.erfolg : Farben.warnung,
                    fontSize: typoMikro,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '„${reaktion.spruch}“',
                  key: const Key('team-reaktion-text'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: typoTextKlein,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _baueSpurenTabelle(CodeRaetsel r) {
    final spuren = r.spuren ?? _generiereSpurenFallback(r);
    if (spuren.isEmpty) return const SizedBox.shrink();

    final alleKeys = <String>{};
    for (final s in spuren) {
      alleKeys.addAll(s.keys);
    }
    final metaKeys = {'schritt', 'zeile', 'code'};
    final variablenKeys =
        alleKeys.where((k) => !metaKeys.contains(k.toLowerCase())).toList();

    return Container(
      key: const Key('trace-tabelle'),
      margin: const EdgeInsets.only(top: Abstaende.m),
      decoration: BoxDecoration(
        color: Farben.flaeche2,
        borderRadius: BorderRadius.circular(KitRadien.karte),
        border: Border.all(color: Farben.flaeche4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: Abstaende.m, vertical: Abstaende.s),
            decoration: const BoxDecoration(
              color: Farben.flaeche3,
              borderRadius:
                  BorderRadius.vertical(top: Radius.circular(KitRadien.karte)),
            ),
            child: const Text(
              'Ablauf- und Wertetabelle:',
              style: TextStyle(
                color: Farben.akzent,
                fontSize: typoMetaFein,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Table(
            border: const TableBorder.symmetric(
                inside: BorderSide(color: Farben.flaeche4, width: 1)),
            children: [
              TableRow(
                decoration: const BoxDecoration(color: Farben.flaeche3),
                children: [
                  _tabellenZelle('Zeile', istHeader: true),
                  _tabellenZelle('Code', istHeader: true),
                  for (final v in variablenKeys)
                    _tabellenZelle(v, istHeader: true),
                  if (variablenKeys.isEmpty)
                    _tabellenZelle(r.zielVariable ?? 'Wert', istHeader: true),
                ],
              ),
              for (var i = 0; i < spuren.length; i++)
                TableRow(
                  children: [
                    _tabellenZelle('${spuren[i]['zeile'] ?? (i + 1)}'),
                    _tabellenZelle(
                        '${spuren[i]['code'] ?? (i < r.code.length ? r.code[i] : "-")}'),
                    for (final v in variablenKeys)
                      _tabellenZelle('${spuren[i][v] ?? "-"}'),
                    if (variablenKeys.isEmpty)
                      _tabellenZelle(
                          '${spuren[i]['wert'] ?? (i == spuren.length - 1 ? r.richtigeOption : "-")}'),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> _generiereSpurenFallback(CodeRaetsel r) {
    final ergebnis = <Map<String, dynamic>>[];
    final max = r.zielZeile ?? r.code.length;
    for (var i = 0; i < max && i < r.code.length; i++) {
      final istLetzter = i == max - 1;
      ergebnis.add({
        'zeile': i + 1,
        'code': r.code[i],
        if (r.zielVariable != null)
          r.zielVariable!: istLetzter ? r.richtigeOption : '...',
      });
    }
    return ergebnis;
  }

  Widget _tabellenZelle(String text, {bool istHeader = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Abstaende.s, vertical: 6),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: istHeader ? Farben.akzent : Farben.textPrimaer,
          fontSize: typoMetaFein,
          fontWeight: istHeader ? FontWeight.w700 : FontWeight.w500,
          fontFamily: 'JetBrainsMono',
        ),
      ),
    );
  }
}
