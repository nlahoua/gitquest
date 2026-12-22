// CR-09 / AUF-01: Ein Aufgaben-Sheet für alle Formate (Kopf, Code, Antwortbereich, Auflösung).
// AUF-02: Fehlerzeile direkt im Code antippen.
import 'package:flutter/material.dart';

import '../core/code_raetsel.dart';
import '../core/gummiente.dart';
import '../core/team_reaktionen.dart';
import '../ui/format.dart';
import '../ui/komponenten/komponenten.dart';
import '../ui/tokens/tokens.dart';

part 'code_review_sheet_teil_aufloesung.dart';

/// Das Ergebnis einer Raetsel-Antwort: richtig oder falsch (Index der Wahl).
class RaetselAntwort {
  final int gewaehlt;
  final bool richtig;
  const RaetselAntwort(this.gewaehlt, this.richtig);
}

/// Das allgemeine Aufgaben- und Review-Sheet (AUF-01).
class RaetselSheet extends StatefulWidget {
  final CodeRaetsel raetsel;
  final int bonusBetrag;
  final String prTitel;
  final void Function(RaetselAntwort)? onAntwort;
  final bool trainermodus;
  final String? autorName;
  final String? autorRolle;
  final String? autorAvatar;

  const RaetselSheet({
    super.key,
    required this.raetsel,
    required this.bonusBetrag,
    required this.prTitel,
    this.onAntwort,
    this.trainermodus = false,
    this.autorName,
    this.autorRolle,
    this.autorAvatar,
  });

  @override
  State<RaetselSheet> createState() => _RaetselSheetState();
}

class _RaetselSheetState extends State<RaetselSheet> {
  int? _gewaehlt;
  bool? _istRichtig;

  // TR-04: Aufgedeckte Hinweise (0: keine, 1: Stufe 1, 2: Stufe 2)
  int _aufgedeckteHinweise = 0;

  // TR-09: Trainermodus: Musterlösung aufdecken
  bool _trainerLoesungSichtbar = false;

  // LO-04: Gummiente fragen
  bool _gummienteOffen = false;

  // AUF-03: Ordnen
  late List<String> _ordnenZeilen;
  List<bool>? _ordnenStatus;

  // AUF-04: Lücke
  late List<String?> _gesetzteBausteine;
  late List<String> _verfuegbareBausteine;

  // AUF-05: Werte verfolgen
  int _aktuellerSchritt = 1;

  // AUF-06: Versionen vergleichen
  int? _gewaehlteVersion;
  int? _gewaehltesKriterium;
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _nachAntwortScrollen() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scrollController.hasClients) {
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      }
    });
  }

  @override
  void initState() {
    super.initState();
    final r = widget.raetsel;
    _ordnenZeilen = List.of(r.ungeordneteZeilen ??
        (r.code.length > 1 ? r.code : ['a = 1', 'b = 2', 'c = a + b']));
    final loesungsLaenge = r.anzahlLuecken;
    _gesetzteBausteine = List.filled(loesungsLaenge, null);
    _verfuegbareBausteine = List.of(r.bausteine ??
        (r.optionen.isNotEmpty ? r.optionen : ['range(3)', '<=', 'return']));
  }

  @override
  void didUpdateWidget(covariant RaetselSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.raetsel.id != widget.raetsel.id) {
      _gewaehlt = null;
      _istRichtig = null;
      _aufgedeckteHinweise = 0;
      _aktuellerSchritt = 1;
      _gewaehlteVersion = null;
      _gewaehltesKriterium = null;
      _ordnenStatus = null;
      final r = widget.raetsel;
      _ordnenZeilen = List.of(r.ungeordneteZeilen ??
          (r.code.length > 1 ? r.code : ['a = 1', 'b = 2', 'c = a + b']));
      final loesungsLaenge = r.anzahlLuecken;
      _gesetzteBausteine = List.filled(loesungsLaenge, null);
      _verfuegbareBausteine = List.of(r.bausteine ??
          (r.optionen.isNotEmpty ? r.optionen : ['range(3)', '<=', 'return']));
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.raetsel;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: Abstaende.m,
        vertical: Abstaende.s,
      ),
      decoration: const BoxDecoration(
        color: Farben.flaeche1,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(KitRadien.sheet),
          topRight: Radius.circular(KitRadien.sheet),
        ),
      ),
      child: SingleChildScrollView(
        controller: _scrollController,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Kopf: Herkunft, Stufe, Wirkung
            _kopf(),
            if (widget.autorName != null) ...[
              const SizedBox(height: Abstaende.s),
              _autorBanner(),
            ],
            const SizedBox(height: Abstaende.s),
            Text(
              r.frage,
              style: const TextStyle(
                color: Farben.textPrimaer,
                fontSize: typoTextKlein,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: Abstaende.s),
            // Code-Bereich je nach Format
            _codeBereich(),
            const SizedBox(height: Abstaende.s),
            // Antwort-Bereich je nach Format
            _antwortBereich(),
            if (_gewaehlt == null) ...[
              const SizedBox(height: Abstaende.s),
              // TR-04: Hinweise in zwei Stufen
              _hinweisBereich(),
              const SizedBox(height: Abstaende.s),
              // LO-04: Gummiente fragen
              _gummienteBereich(),
            ],
            // TR-09: Trainermodus: Didaktik & Musterlösung
            if (widget.trainermodus) ...[
              const SizedBox(height: Abstaende.s),
              _trainerLoesungBereich(),
            ],
            // Auflösung: dieselbe für alle Formate
            if (_gewaehlt != null) ...[
              const SizedBox(height: Abstaende.s),
              _aufloesung(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _autorBanner() {
    return Container(
      key: const Key('raetsel-autor-banner'),
      padding: const EdgeInsets.symmetric(
        horizontal: Abstaende.m,
        vertical: Abstaende.s,
      ),
      decoration: BoxDecoration(
        color: Farben.flaeche2,
        borderRadius: BorderRadius.circular(Radien.klein),
        border: Border.all(color: Farben.akzent.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              const Portraet(
                key: Key('raetsel-autor-avatar'),
                groesse: 28,
                farbe: Farben.akzent,
              ),
              if (widget.autorAvatar != null)
                Positioned(
                  right: -4,
                  bottom: -4,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
                    decoration: BoxDecoration(
                      color: Farben.akzent,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      widget.autorAvatar!,
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: typoMetaFein,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: Abstaende.s),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      widget.autorName!,
                      key: const Key('raetsel-autor-name'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: typoLabel,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (widget.autorRolle != null) ...[
                      const SizedBox(width: 6),
                      Text(
                        '(${widget.autorRolle})',
                        key: const Key('raetsel-autor-rolle'),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: typoMikro,
                        ),
                      ),
                    ],
                  ],
                ),
                Text(
                  '${widget.autorName} bittet um deine Einschätzung zu dieser Aufgabe.',
                  style: const TextStyle(
                    color: Colors.white60,
                    fontSize: typoMikro,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _kopf() {
    final r = widget.raetsel;
    final herkunftText = r.herkunft ?? widget.prTitel;
    final String badgeText;
    if (r.wirkung != null && r.wirkung!.trim().isNotEmpty) {
      badgeText = 'Stufe ${r.stufe} · ${r.wirkung}';
    } else if (widget.bonusBetrag > 0) {
      badgeText = 'Stufe ${r.stufe} · +${widget.bonusBetrag} €';
    } else {
      badgeText = 'Stufe ${r.stufe}';
    }
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                herkunftText,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Farben.textPrimaer,
                  fontSize: typoTextKlein,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (r.thema.isNotEmpty)
                Text(
                  r.thema,
                  style: const TextStyle(
                    color: Farben.textGedaempft,
                    fontSize: typoMetaFein,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: Abstaende.s),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: Abstaende.s,
            vertical: Abstaende.xs,
          ),
          decoration: BoxDecoration(
            color: Farben.flaeche4,
            borderRadius: BorderRadius.circular(KitRadien.chip),
          ),
          child: Text(
            badgeText,
            style: const TextStyle(
              color: Farben.akzent,
              fontSize: typoMikro,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: Abstaende.xs),
        SizedBox(
          width: 44,
          height: 44,
          child: SpielKnopf.icon(
            key: const Key('raetsel-schliessen'),
            beschriftung: 'Schließen',
            iconData: Icons.close,
            rolle: KnopfRolle.sekundaer,
            onDruck: () => Navigator.of(context).maybePop(),
          ),
        ),
      ],
    );
  }

  Widget _codeBereich() {
    final r = widget.raetsel;
    switch (r.effektivesFormat) {
      case AufgabenFormat.fehlerzeile:
        return CodeBlock(
          code: r.code,
          onZeileTipp: _gewaehlt == null ? _waehleFehlerZeile : null,
          gewaehlteZeile: _gewaehlt,
          richtigeZeile: r.effektiveFehlerZeile,
          zeigeAufloesung: _gewaehlt != null,
        );
      case AufgabenFormat.wertVerfolgen:
        return CodeBlock(
          code: r.code,
          markierteZeile: _aktuellerSchritt,
          zeigeAufloesung: _gewaehlt != null,
        );
      case AufgabenFormat.versionVergleich:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Version A:',
                style: TextStyle(
                    color: Farben.textGedaempft,
                    fontSize: typoLabel,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: Abstaende.xs),
            CodeBlock(code: r.code),
            const SizedBox(height: Abstaende.m),
            const Text('Version B:',
                style: TextStyle(
                    color: Farben.textGedaempft,
                    fontSize: typoLabel,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: Abstaende.xs),
            CodeBlock(code: r.codeB ?? r.code),
          ],
        );
      case AufgabenFormat.ordnen:
        return const SizedBox.shrink();
      case AufgabenFormat.luecke:
        var lueckenIndex = 0;
        final angezeigterCode = <String>[];
        for (final zeile in r.code) {
          var modZeile = zeile;
          while (modZeile.contains(RegExp(r'___+')) &&
              lueckenIndex < _gesetzteBausteine.length) {
            final eingesetzt = _gesetzteBausteine[lueckenIndex];
            final ersatz = eingesetzt != null ? '[ $eingesetzt ]' : '_____';
            modZeile = modZeile.replaceFirst(RegExp(r'___+'), ersatz);
            lueckenIndex++;
          }
          angezeigterCode.add(modZeile);
        }
        return CodeBlock(code: angezeigterCode);
      case AufgabenFormat.testAuswahl:
      case AufgabenFormat.multipleChoice:
        return CodeBlock(code: r.code);
    }
  }

  Widget _antwortBereich() {
    final r = widget.raetsel;
    switch (r.effektivesFormat) {
      case AufgabenFormat.fehlerzeile:
        return _baueFehlerzeile();
      case AufgabenFormat.ordnen:
        return _baueOrdnen();
      case AufgabenFormat.luecke:
        return _baueLuecke();
      case AufgabenFormat.wertVerfolgen:
        return _baueWertVerfolgen();
      case AufgabenFormat.versionVergleich:
        return _baueVersionVergleich();
      case AufgabenFormat.testAuswahl:
        return _baueTestAuswahl();
      case AufgabenFormat.multipleChoice:
        return _baueMultipleChoice();
    }
  }

  // --- Format 1: Multiple Choice ---
  Widget _baueMultipleChoice() {
    final r = widget.raetsel;
    return Column(
      children: [
        for (var i = 0; i < r.optionen.length; i++) _multipleChoiceKnopf(i),
      ],
    );
  }

  Widget _multipleChoiceKnopf(int i) {
    final r = widget.raetsel;
    final buchstabe = String.fromCharCode(65 + i); // A, B, C, D
    final gewaehlt = _gewaehlt == i;
    final istRichtig = r.richtig == i;
    final zeigeAufloesung = _gewaehlt != null;
    final rot = zeigeAufloesung && gewaehlt && !istRichtig;
    final gruen = zeigeAufloesung && istRichtig;

    final farbe = gruen
        ? Farben.erfolg
        : rot
            ? Farben.rotDunkel
            : gewaehlt
                ? Farben.akzent
                : Farben.flaeche3;

    return Padding(
      padding: const EdgeInsets.only(bottom: Abstaende.s),
      child: Semantics(
        button: true,
        label: 'Option $buchstabe: ${r.optionen[i]}',
        child: Material(
          color: farbe,
          borderRadius: BorderRadius.circular(KitRadien.karte),
          child: InkWell(
            key: Key('raetsel-option-$i'),
            onTap: _gewaehlt == null ? () => _waehleOption(i) : null,
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(
                  horizontal: Abstaende.m, vertical: Abstaende.m),
              child: Row(
                children: [
                  Text(buchstabe,
                      style: const TextStyle(
                          color: Farben.textPrimaer,
                          fontSize: typoLabel,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(width: Abstaende.m),
                  Expanded(
                    child: Text(
                      r.optionen[i],
                      style: const TextStyle(
                          color: Farben.textPrimaer, fontSize: typoLabel),
                    ),
                  ),
                  if (gruen)
                    const Icon(Icons.check,
                        color: Farben.textPrimaer, size: 18),
                  if (rot)
                    const Icon(Icons.close,
                        color: Farben.textPrimaer, size: 18),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _waehleOption(int index) {
    if (_gewaehlt != null) return;
    final r = widget.raetsel;
    final richtig = r.istRichtig(index);
    setState(() {
      _gewaehlt = index;
      _istRichtig = richtig;
    });
    _nachAntwortScrollen();
    widget.onAntwort?.call(RaetselAntwort(index, richtig));
  }

  // --- Format 2: AUF-02 Fehlerzeile antippen ---
  Widget _baueFehlerzeile() {
    final r = widget.raetsel;
    final zeigeAufloesung = _gewaehlt != null;
    final keinFehlerGewaehlt = _gewaehlt == 0;
    final istRichtig = r.effektiveFehlerZeile == 0;
    final gruen = zeigeAufloesung && istRichtig;
    final rot = zeigeAufloesung && keinFehlerGewaehlt && !istRichtig;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Tippe die fehlerhafte Zeile direkt im Code oben an:',
          style: TextStyle(color: Farben.textGedaempft, fontSize: typoLabel),
        ),
        const SizedBox(height: Abstaende.s),
        SpielKnopf(
          key: const Key('raetsel-kein-fehler'),
          rolle: gruen
              ? KnopfRolle.primaer
              : (rot
                  ? KnopfRolle.gefahr
                  : (keinFehlerGewaehlt
                      ? KnopfRolle.primaer
                      : KnopfRolle.sekundaer)),
          icon: gruen
              ? Icons.check
              : (rot ? Icons.close : Icons.check_circle_outline),
          beschriftung: 'Kein Fehler im Code',
          onDruck: _gewaehlt == null ? () => _waehleFehlerZeile(0) : null,
        ),
      ],
    );
  }

  void _waehleFehlerZeile(int zeile) {
    if (_gewaehlt != null) return;
    final r = widget.raetsel;
    final richtig = zeile == r.effektiveFehlerZeile;
    setState(() {
      _gewaehlt = zeile;
      _istRichtig = richtig;
    });
    _nachAntwortScrollen();
    widget.onAntwort?.call(RaetselAntwort(zeile, richtig));
  }

  // --- Format 3: AUF-03 Ordnen ---
  Widget _baueOrdnen() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_gewaehlt == null)
          ReorderableListView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            // ignore: deprecated_member_use
            onReorder: (oldIndex, newIndex) {
              setState(() {
                final item = _ordnenZeilen.removeAt(oldIndex);
                _ordnenZeilen.insert(newIndex, item);
              });
            },
            children: [
              for (var i = 0; i < _ordnenZeilen.length; i++)
                _baueOrdnenZeile(i,
                    key: ValueKey('ordnen-item-$i-${_ordnenZeilen[i]}')),
            ],
          )
        else
          for (var i = 0; i < _ordnenZeilen.length; i++)
            _baueOrdnenZeile(i,
                key: ValueKey('ordnen-item-$i-${_ordnenZeilen[i]}')),
        if (_gewaehlt == null) ...[
          const SizedBox(height: Abstaende.s),
          SpielKnopf(
            key: const Key('ordnen-pruefen'),
            rolle: KnopfRolle.primaer,
            beschriftung: 'Prüfen',
            onDruck: _pruefeOrdnen,
          ),
        ],
      ],
    );
  }

  Widget _baueOrdnenZeile(int i, {required Key key}) {
    final status = _ordnenStatus != null ? _ordnenStatus![i] : null;
    return Padding(
      key: key,
      padding: const EdgeInsets.only(bottom: Abstaende.xs),
      child: Semantics(
        label:
            'Zeile ${i + 1}: ${_ordnenZeilen[i]}${status != null ? (status ? ", richtig platziert" : ", falsch platziert") : ""}',
        child: Container(
          padding: const EdgeInsets.symmetric(
              horizontal: Abstaende.m, vertical: Abstaende.s),
          decoration: BoxDecoration(
            color: Farben.flaeche3,
            borderRadius: BorderRadius.circular(KitRadien.karte),
            border: status != null
                ? Border.all(
                    color: status ? Farben.erfolg : Farben.rotDunkel,
                    width: 1.5,
                  )
                : null,
          ),
          child: Row(
            children: [
              if (_gewaehlt == null) ...[
                ReorderableDragStartListener(
                  index: i,
                  child: const Padding(
                    padding: EdgeInsets.only(right: Abstaende.xs),
                    child: Icon(Icons.drag_handle,
                        color: Farben.textGedaempft, size: 20),
                  ),
                ),
              ],
              Text('${i + 1}.',
                  style: const TextStyle(
                      color: Farben.textGedaempft,
                      fontSize: typoLabel,
                      fontFamily: 'JetBrainsMono')),
              const SizedBox(width: Abstaende.s),
              Expanded(
                child: Text(
                  _ordnenZeilen[i],
                  style: const TextStyle(
                      color: Farben.textPrimaer,
                      fontSize: typoLabel,
                      fontFamily: 'JetBrainsMono'),
                ),
              ),
              if (status != null) ...[
                Icon(
                  status ? Icons.check_circle : Icons.cancel,
                  color: status ? Farben.erfolg : Farben.rotDunkel,
                  size: 18,
                ),
                const SizedBox(width: Abstaende.xs),
              ],
              if (_gewaehlt == null) ...[
                IconButton(
                  key: Key('ordnen-hoch-$i'),
                  tooltip: 'Zeile nach oben',
                  icon: const Icon(Icons.arrow_upward, size: 18),
                  onPressed: i > 0
                      ? () {
                          setState(() {
                            final item = _ordnenZeilen.removeAt(i);
                            _ordnenZeilen.insert(i - 1, item);
                          });
                        }
                      : null,
                ),
                IconButton(
                  key: Key('ordnen-runter-$i'),
                  tooltip: 'Zeile nach unten',
                  icon: const Icon(Icons.arrow_downward, size: 18),
                  onPressed: i < _ordnenZeilen.length - 1
                      ? () {
                          setState(() {
                            final item = _ordnenZeilen.removeAt(i);
                            _ordnenZeilen.insert(i + 1, item);
                          });
                        }
                      : null,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _pruefeOrdnen() {
    final r = widget.raetsel;
    final zielZeilen = r.richtigeReihenfolge != null
        ? [
            for (final idx in r.richtigeReihenfolge!)
              (r.ungeordneteZeilen ?? r.code)[idx]
          ]
        : r.code;

    final status = <bool>[];
    for (var i = 0; i < _ordnenZeilen.length; i++) {
      status.add(i < zielZeilen.length && _ordnenZeilen[i] == zielZeilen[i]);
    }
    final richtig = !status.contains(false);
    setState(() {
      _ordnenStatus = status;
      _gewaehlt = richtig ? 1 : 0;
      _istRichtig = richtig;
    });
    _nachAntwortScrollen();
    widget.onAntwort?.call(RaetselAntwort(richtig ? 1 : 0, richtig));
  }

  // --- Format 4: AUF-04 Lücke mit Bausteinen ---
  Widget _baueLuecke() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Eingesetzte Bausteine:',
            style: TextStyle(color: Farben.textGedaempft, fontSize: typoLabel)),
        const SizedBox(height: Abstaende.xs),
        Wrap(
          spacing: Abstaende.s,
          runSpacing: Abstaende.s,
          children: [
            for (var i = 0; i < _gesetzteBausteine.length; i++)
              Semantics(
                label: _gesetzteBausteine[i] != null
                    ? 'Lücke ${i + 1}: ${_gesetzteBausteine[i]}, zum Entfernen antippen'
                    : 'Lücke ${i + 1}: leer',
                child: ActionChip(
                  key: Key('luecke-feld-$i'),
                  label: Text(
                    _gesetzteBausteine[i] ?? '[ Lücke ${i + 1} ]',
                    style: TextStyle(
                      fontFamily: 'JetBrainsMono',
                      fontWeight: _gesetzteBausteine[i] != null
                          ? FontWeight.w700
                          : FontWeight.w400,
                      color: _gesetzteBausteine[i] != null
                          ? Farben.textPrimaer
                          : Farben.textGedaempft,
                    ),
                  ),
                  backgroundColor: _gesetzteBausteine[i] != null
                      ? Farben.flaeche4
                      : Farben.flaeche2,
                  onPressed: _gewaehlt == null && _gesetzteBausteine[i] != null
                      ? () {
                          setState(() {
                            final b = _gesetzteBausteine[i]!;
                            _gesetzteBausteine[i] = null;
                            _verfuegbareBausteine.add(b);
                          });
                        }
                      : null,
                ),
              ),
          ],
        ),
        const SizedBox(height: Abstaende.m),
        const Text('Verfügbare Bausteine (antippen):',
            style: TextStyle(color: Farben.textGedaempft, fontSize: typoLabel)),
        const SizedBox(height: Abstaende.xs),
        Wrap(
          spacing: Abstaende.s,
          runSpacing: Abstaende.s,
          children: [
            for (var i = 0; i < _verfuegbareBausteine.length; i++)
              Semantics(
                label: 'Baustein: ${_verfuegbareBausteine[i]}',
                child: ActionChip(
                  key: Key('baustein-$i'),
                  label: Text(
                    _verfuegbareBausteine[i],
                    style: const TextStyle(
                      fontFamily: 'JetBrainsMono',
                      fontWeight: FontWeight.w600,
                      color: Farben.textPrimaer,
                    ),
                  ),
                  backgroundColor: Farben.flaeche3,
                  onPressed: _gewaehlt == null
                      ? () {
                          final freierSlot = _gesetzteBausteine.indexOf(null);
                          if (freierSlot != -1) {
                            setState(() {
                              final b = _verfuegbareBausteine.removeAt(i);
                              _gesetzteBausteine[freierSlot] = b;
                            });
                          }
                        }
                      : null,
                ),
              ),
          ],
        ),
        if (_gewaehlt == null) ...[
          const SizedBox(height: Abstaende.m),
          SpielKnopf(
            key: const Key('luecke-pruefen'),
            rolle: KnopfRolle.primaer,
            beschriftung: 'Prüfen',
            onDruck: !_gesetzteBausteine.contains(null) ? _pruefeLuecke : null,
          ),
        ],
      ],
    );
  }

  void _pruefeLuecke() {
    final r = widget.raetsel;
    final gewaehlteListe = [for (final b in _gesetzteBausteine) b ?? ''];
    final richtig = r.istGueltigeLueckenLoesung(gewaehlteListe);
    setState(() {
      _gewaehlt = richtig ? 1 : 0;
      _istRichtig = richtig;
    });
    _nachAntwortScrollen();
    widget.onAntwort?.call(RaetselAntwort(richtig ? 1 : 0, richtig));
  }

  // --- Format 5: AUF-05 Werte Schritt für Schritt verfolgen ---
  Widget _baueWertVerfolgen() {
    final r = widget.raetsel;
    final maxZeile = r.zielZeile ?? r.code.length;
    final amZiel = _aktuellerSchritt >= maxZeile;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Schritt $_aktuellerSchritt von $maxZeile',
                style: const TextStyle(
                  color: Farben.textGedaempft,
                  fontSize: typoLabel,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (_gewaehlt == null) ...[
              if (_aktuellerSchritt > 1)
                SpielKnopf.kompakt(
                  key: const Key('trace-zurueck'),
                  rolle: KnopfRolle.sekundaer,
                  icon: Icons.arrow_back,
                  beschriftung: 'Zurück',
                  onDruck: () {
                    setState(() => _aktuellerSchritt--);
                  },
                ),
              if (_aktuellerSchritt > 1 && !amZiel)
                const SizedBox(width: Abstaende.s),
              if (!amZiel)
                SpielKnopf.kompakt(
                  key: const Key('trace-schritt'),
                  rolle: KnopfRolle.primaer,
                  icon: Icons.arrow_forward,
                  beschriftung: 'Schritt',
                  onDruck: () {
                    setState(() => _aktuellerSchritt++);
                  },
                ),
            ],
          ],
        ),
        if (amZiel) ...[
          const SizedBox(height: Abstaende.m),
          Text(
            'Welchen Wert hat ${r.zielVariable ?? "das Ergebnis"} nach Zeile $maxZeile?',
            style:
                const TextStyle(color: Farben.textPrimaer, fontSize: typoLabel),
          ),
          const SizedBox(height: Abstaende.s),
          for (var i = 0; i < r.optionen.length; i++) _multipleChoiceKnopf(i),
        ],
      ],
    );
  }

  // --- Format 6: AUF-06 Versionen vergleichen ---
  Widget _baueVersionVergleich() {
    final r = widget.raetsel;
    final kriterien = r.kriterien ??
        const [
          'Besser lesbar und verständlich',
          'Behandelt Randfälle korrekt',
          'Einfacher automatisiert testbar'
        ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_gewaehlteVersion == null) ...[
          const Text('Welche Version würdest du mergen?',
              style: TextStyle(
                  color: Farben.textPrimaer,
                  fontSize: typoLabel,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: Abstaende.s),
          Row(
            children: [
              Expanded(
                child: SpielKnopf(
                  key: const Key('version-a'),
                  rolle: KnopfRolle.primaer,
                  beschriftung: 'Version A mergen',
                  onDruck: () => setState(() => _gewaehlteVersion = 0),
                ),
              ),
              const SizedBox(width: Abstaende.s),
              Expanded(
                child: SpielKnopf(
                  key: const Key('version-b'),
                  rolle: KnopfRolle.primaer,
                  beschriftung: 'Version B mergen',
                  onDruck: () => setState(() => _gewaehlteVersion = 1),
                ),
              ),
            ],
          ),
        ] else if (_gewaehltesKriterium == null) ...[
          Text(
              'Warum ist Version ${_gewaehlteVersion == 0 ? "A" : "B"} besser?',
              style: const TextStyle(
                  color: Farben.textPrimaer,
                  fontSize: typoLabel,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: Abstaende.s),
          for (var i = 0; i < kriterien.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: Abstaende.s),
              child: SpielKnopf(
                key: Key('kriterium-$i'),
                rolle: KnopfRolle.sekundaer,
                beschriftung: kriterien[i],
                onDruck: () {
                  final zielVersion = r.bessereVersion ?? 0;
                  final zielKriterium = r.richtigesKriterium ?? 0;
                  final richtig =
                      _gewaehlteVersion == zielVersion && i == zielKriterium;
                  setState(() {
                    _gewaehltesKriterium = i;
                    _gewaehlt = richtig ? 1 : 0;
                    _istRichtig = richtig;
                  });
                  _nachAntwortScrollen();
                  widget.onAntwort
                      ?.call(RaetselAntwort(richtig ? 1 : 0, richtig));
                },
              ),
            ),
        ],
      ],
    );
  }

  // --- Format 7: AUF-07 Test-Auswahl ---
  Widget _baueTestAuswahl() {
    final r = widget.raetsel;
    final tests = r.testFaelle ?? r.optionen;
    final ziel = r.fehlschlagenderTest ?? r.richtig;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Welcher Testfall schlägt fehl?',
            style: TextStyle(color: Farben.textGedaempft, fontSize: typoLabel)),
        const SizedBox(height: Abstaende.s),
        for (var i = 0; i < tests.length; i++)
          Padding(
            key: Key('testfall-$i'),
            padding: const EdgeInsets.only(bottom: Abstaende.s),
            child: Material(
              color: _gewaehlt == null
                  ? Farben.flaeche3
                  : (i == ziel
                      ? Farben.rotDunkel.withValues(alpha: 0.3)
                      : (_gewaehlt == i
                          ? Farben.erfolg.withValues(alpha: 0.25)
                          : Farben.flaeche3)),
              borderRadius: BorderRadius.circular(KitRadien.karte),
              child: InkWell(
                key: Key('raetsel-option-$i'),
                onTap: _gewaehlt == null
                    ? () {
                        final richtig = i == ziel;
                        setState(() {
                          _gewaehlt = i;
                          _istRichtig = richtig;
                        });
                        _nachAntwortScrollen();
                        widget.onAntwort?.call(RaetselAntwort(i, richtig));
                      }
                    : null,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.all(Abstaende.m),
                  child: Row(
                    children: [
                      Text('Test ${i + 1}: ',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: Farben.textPrimaer)),
                      Expanded(
                        child: Text(tests[i],
                            style: const TextStyle(
                                fontFamily: 'JetBrainsMono',
                                fontSize: typoLabel,
                                color: Farben.textPrimaer)),
                      ),
                      if (_gewaehlt != null && i == ziel) ...[
                        const SizedBox(width: Abstaende.s),
                        Container(
                          key: const Key('test-roter-balken'),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Farben.rotDunkel,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'FAIL (rot)',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: typoMikro,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ] else if (_gewaehlt == i && i != ziel) ...[
                        const SizedBox(width: Abstaende.s),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Farben.erfolg,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'PASS (grün)',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: typoMikro,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  /// TR-04: Zweistufiger Hinweis-Bereich (Stufe 1 Denkanstoß, Stufe 2 konkreter Code-Tipp).
  Widget _hinweisBereich() {
    final r = widget.raetsel;
    return Column(
      key: const Key('raetsel-hinweis-bereich'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_aufgedeckteHinweise >= 1) ...[
          Container(
            key: const Key('raetsel-hinweis-stufe-1'),
            padding: const EdgeInsets.all(Abstaende.m),
            decoration: BoxDecoration(
              color: Farben.flaeche2,
              borderRadius: BorderRadius.circular(KitRadien.karte),
              border: Border.all(color: Farben.warnung.withValues(alpha: 0.5)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.lightbulb_outline,
                        color: Farben.warnung, size: 16),
                    SizedBox(width: Abstaende.s),
                    Text(
                      'Hinweis 1: Denkanstoß',
                      style: TextStyle(
                        color: Farben.warnung,
                        fontSize: typoMetaFein,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Abstaende.xs),
                Text(
                  r.hinweisStufe1,
                  style: const TextStyle(
                    color: Farben.textPrimaer,
                    fontSize: typoTextKlein,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Abstaende.s),
        ],
        if (_aufgedeckteHinweise >= 2) ...[
          Container(
            key: const Key('raetsel-hinweis-stufe-2'),
            padding: const EdgeInsets.all(Abstaende.m),
            decoration: BoxDecoration(
              color: Farben.flaeche2,
              borderRadius: BorderRadius.circular(KitRadien.karte),
              border: Border.all(color: Farben.akzent.withValues(alpha: 0.5)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.search, color: Farben.akzent, size: 16),
                    SizedBox(width: Abstaende.s),
                    Text(
                      'Hinweis 2: Konkreter Code-Tipp',
                      style: TextStyle(
                        color: Farben.akzent,
                        fontSize: typoMetaFein,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Abstaende.xs),
                Text(
                  r.hinweisStufe2,
                  style: const TextStyle(
                    color: Farben.textPrimaer,
                    fontSize: typoTextKlein,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Abstaende.s),
        ],
        if (_aufgedeckteHinweise < 2)
          Align(
            alignment: Alignment.centerLeft,
            child: SpielKnopf.kompakt(
              key: const Key('raetsel-hinweis-knopf'),
              rolle: KnopfRolle.sekundaer,
              icon: _aufgedeckteHinweise == 0
                  ? Icons.lightbulb_outline
                  : Icons.search,
              beschriftung: _aufgedeckteHinweise == 0
                  ? 'Hinweis anzeigen (Stufe 1)'
                  : 'Konkreten Code-Tipp anzeigen (Stufe 2)',
              onDruck: () {
                setState(() {
                  _aufgedeckteHinweise++;
                });
              },
            ),
          ),
      ],
    );
  }

  /// LO-04: Gummiente fragen (Rubber Duck Debugging).
  Widget _gummienteBereich() {
    final r = widget.raetsel;
    final tipp = Gummiente.tippFuerAufgabe(
      raetselId: r.id,
      thema: r.thema,
    );

    return Column(
      key: const Key('gummiente-bereich'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!_gummienteOffen) ...[
          Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: SpielKnopf.kompakt(
                key: const Key('gummiente-knopf'),
                rolle: KnopfRolle.sekundaer,
                iconWidget: const Icon(Icons.psychology_alt_rounded,
                    size: 18, color: Farben.akzent),
                beschriftung: 'Gummiente fragen (Rubber Duck Debugging)',
                onDruck: () {
                  setState(() {
                    _gummienteOffen = true;
                  });
                },
              ),
            ),
          ),
        ] else ...[
          Container(
            key: const Key('gummiente-tipp-box'),
            padding: const EdgeInsets.all(Abstaende.m),
            decoration: BoxDecoration(
              color: Farben.akzent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(KitRadien.karte),
              border: Border.all(color: Farben.akzent.withValues(alpha: 0.4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.psychology_alt_rounded,
                        size: 20, color: Farben.akzent),
                    const SizedBox(width: Abstaende.s),
                    const Expanded(
                      child: Text(
                        'Die Gummiente rät zur Selbsthilfe:',
                        style: TextStyle(
                          color: Farben.akzentHell,
                          fontWeight: FontWeight.bold,
                          fontSize: typoLabel,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close,
                          size: 16, color: Colors.white54),
                      onPressed: () {
                        setState(() {
                          _gummienteOffen = false;
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  tipp,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: typoTextKlein,
                    fontStyle: FontStyle.italic,
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: SpielKnopf.kompakt(
                    key: const Key('gummiente-danke-knopf'),
                    rolle: KnopfRolle.sekundaer,
                    beschriftung: 'Danke, Ente!',
                    onDruck: () {
                      setState(() {
                        _gummienteOffen = false;
                      });
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  /// VER-02 / AUF-01: Die einheitliche Auflösung für alle Formate.
  Widget _trainerLoesungBereich() {
    final r = widget.raetsel;
    final loesungsText = r.richtigeOption.isNotEmpty
        ? r.richtigeOption
        : (r.fehlerZeile != null
            ? 'Zeile ${r.fehlerZeile}'
            : (r.richtigeReihenfolge != null
                ? 'Reihenfolge: ${r.richtigeReihenfolge!.map((idx) => idx + 1).join(" -> ")}'
                : 'Richtig'));

    return Container(
      key: const Key('trainer-loesung-container'),
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: BoxDecoration(
        color: Farben.flaeche2,
        borderRadius: BorderRadius.circular(KitRadien.karte),
        border: Border.all(color: Farben.akzent.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.school_rounded, size: 18, color: Farben.akzent),
              const SizedBox(width: Abstaende.s),
              const Expanded(
                child: Text(
                  'Trainermodus: Didaktik & Lösung',
                  style: TextStyle(
                    color: Farben.akzent,
                    fontSize: typoLabel,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              SpielKnopf.kompakt(
                key: const Key('trainer-loesung-knopf'),
                rolle: KnopfRolle.sekundaer,
                icon: _trainerLoesungSichtbar
                    ? Icons.visibility_off_rounded
                    : Icons.visibility_rounded,
                beschriftung: _trainerLoesungSichtbar
                    ? 'Ausblenden'
                    : 'Musterlösung zeigen',
                onDruck: () => setState(
                    () => _trainerLoesungSichtbar = !_trainerLoesungSichtbar),
              ),
            ],
          ),
          if (_trainerLoesungSichtbar) ...[
            const SizedBox(height: Abstaende.s),
            Container(
              key: const Key('trainer-loesung-bereich'),
              padding: const EdgeInsets.all(Abstaende.m),
              decoration: BoxDecoration(
                color: Farben.flaeche1,
                borderRadius: BorderRadius.circular(KitRadien.karte),
                border:
                    Border.all(color: Farben.erfolg.withValues(alpha: 0.35)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.check_circle_rounded,
                          color: Farben.erfolg, size: 18),
                      const SizedBox(width: Abstaende.s),
                      Expanded(
                        child: Text(
                          'Musterlösung: $loesungsText',
                          style: const TextStyle(
                            color: Farben.erfolg,
                            fontSize: typoMetaFein,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: Abstaende.s),
                  Text(
                    'Erklärung: ${r.erklaerung}',
                    style: const TextStyle(
                      color: Farben.textPrimaer,
                      fontSize: typoMikro,
                    ),
                  ),
                  if (r.fehlschluss.isNotEmpty) ...[
                    const SizedBox(height: Abstaende.s),
                    const Text(
                      'Typische Denkfallen & Fehlschlüsse der Lernenden:',
                      style: TextStyle(
                        color: Farben.warnung,
                        fontSize: typoMikro,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    for (final entry in r.fehlschluss.entries)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '• Option ${entry.key < r.optionen.length ? r.optionen[entry.key] : "${entry.key}"}: ',
                              style: const TextStyle(
                                color: Farben.textGedaempft,
                                fontSize: typoMikro,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                entry.value,
                                style: const TextStyle(
                                  color: Farben.textGedaempft,
                                  fontSize: typoMikro,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
