// TR-01 / TR-02 / TR-03: Akademie als eigener Ort, Lernpfad und Lernkarten.
import 'package:flutter/material.dart';

import '../core/akademie.dart';
import '../core/code_raetsel.dart';
import '../core/code_raetsel_katalog.dart';
import '../core/code_review.dart';
import '../ui/komponenten/komponenten.dart';
import '../ui/tokens/tokens.dart';
import 'code_review_sheet.dart';
import 'medaille_grafik.dart';

part 'akademie_ansicht_teil_module.dart';

/// Die Ansicht der Akademie (TR-01 / TR-02 / TR-03).
///
/// Kann sowohl aus dem Hauptmenü (ohne Spielstand) als auch
/// im Spiel aus der SpielShell geöffnet werden.
class AkademieAnsicht extends StatefulWidget {
  final LernpfadFortschritt? initialerFortschritt;
  final void Function(LernpfadFortschritt)? onFortschrittGeaendert;

  /// TR-07: Optionales Datum für deterministische Tests (SIM-01).
  final DateTime? datum;

  const AkademieAnsicht({
    super.key,
    this.initialerFortschritt,
    this.onFortschrittGeaendert,
    this.datum,
  });

  @override
  State<AkademieAnsicht> createState() => _AkademieAnsichtState();
}

class _AkademieAnsichtState extends State<AkademieAnsicht> {
  late LernpfadFortschritt _fortschritt;
  int _aktivesRaetselIndex = 0;

  DateTime get _heute => widget.datum ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    _fortschritt = widget.initialerFortschritt ?? const LernpfadFortschritt();
  }

  void _oeffneUebung(
    CodeRaetsel raetsel, {
    String? titelPrefix,
    void Function(bool richtig)? onErgebnis,
  }) {
    final autor = TeamMitgliedAutor.waehleFuerPr(
      tag: raetsel.id.hashCode,
      prTitel: raetsel.thema,
    );

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: RaetselSheet(
            key: ValueKey('akademie-uebung-${raetsel.id}'),
            raetsel: raetsel,
            bonusBetrag: 0,
            trainermodus: _fortschritt.trainermodusAktiv,
            autorName: autor.name,
            autorRolle: autor.rolle,
            autorAvatar: autor.avatar,
            prTitel: titelPrefix != null
                ? '$titelPrefix: ${raetsel.thema}'
                : 'Akademie-Training: ${raetsel.thema}',
            onAntwort: (antwort) {
              onErgebnis?.call(antwort.richtig);
            },
          ),
        ),
      ),
    );
  }

  void _starteFreiesTraining() {
    final pool = CodeRaetselKatalog.alle;
    if (pool.isEmpty) return;
    final raetsel = pool[_aktivesRaetselIndex % pool.length];
    _aktivesRaetselIndex++;
    _oeffneUebung(
      raetsel,
      onErgebnis: (richtig) {
        final vorher = _fortschritt;
        setState(() {
          if (richtig) {
            _fortschritt = _fortschritt.mitGeloesterAufgabe(
              raetsel.id,
              katalogModule: AkademieKatalog.module,
            );
          } else {
            _fortschritt = _fortschritt.mitFehlversuch(raetsel.id);
          }
        });
        widget.onFortschrittGeaendert?.call(_fortschritt);
        _pruefeNeueAbzeichen(vorher, _fortschritt);
      },
    );
  }

  void _zeigeGesperrtDialog(AkademieModul modul) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        key: const Key('akademie-modul-gesperrt-dialog'),
        backgroundColor: Farben.transparent,
        elevation: 0,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Container(
            padding: const EdgeInsets.all(Abstaende.l),
            decoration: BoxDecoration(
              color: Farben.flaeche1,
              borderRadius: BorderRadius.circular(KitRadien.karte),
              border: Border.all(color: Farben.rahmenHoch),
              boxShadow: Tiefe.overlay.schattenListe,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Row(
                  children: [
                    Icon(Icons.lock_outline, color: Farben.warnung),
                    SizedBox(width: Abstaende.s),
                    Expanded(
                      child: Text(
                        'Modul gesperrt',
                        style: TextStyle(
                          color: Farben.textPrimaer,
                          fontSize: typoText,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Abstaende.s),
                Text(
                  '„${modul.titel}“ wird freigeschaltet, sobald du Stufe '
                  '${modul.stufe} im Einstufungstest erreichst oder die '
                  'vorherigen Module abschließt.',
                  style: const TextStyle(
                    color: Farben.textSekundaer,
                    fontSize: typoTextKlein,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: Abstaende.l),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SpielKnopf.kompakt(
                      beschriftung: 'Einstufung starten',
                      rolle: KnopfRolle.primaer,
                      onDruck: () {
                        Navigator.of(ctx).pop();
                        _starteEinstufung();
                      },
                    ),
                    const SizedBox(height: Abstaende.s),
                    SpielKnopf.kompakt(
                      beschriftung: 'Verstanden',
                      rolle: KnopfRolle.sekundaer,
                      onDruck: () => Navigator.of(ctx).pop(),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _starteModulUebung(AkademieModul modul) {
    if (!_fortschritt.istModulFreigeschaltet(modul)) {
      _zeigeGesperrtDialog(modul);
      return;
    }

    final aufgaben = AkademieKatalog.aufgabenFuerModul(modul);
    if (aufgaben.isEmpty) {
      _starteFreiesTraining();
      return;
    }

    final ungeloest =
        aufgaben.where((a) => !_fortschritt.istAufgabeGeloest(a.id)).toList();
    final raetsel = ungeloest.isNotEmpty ? ungeloest.first : aufgaben.first;

    _oeffneUebung(
      raetsel,
      titelPrefix: modul.titel,
      onErgebnis: (richtig) {
        final vorher = _fortschritt;
        setState(() {
          if (richtig) {
            _fortschritt = _fortschritt.mitGeloesterAufgabe(
              raetsel.id,
              katalogModule: AkademieKatalog.module,
            );
          } else {
            _fortschritt = _fortschritt.mitFehlversuch(raetsel.id);
          }
        });
        widget.onFortschrittGeaendert?.call(_fortschritt);
        _pruefeNeueAbzeichen(vorher, _fortschritt);
      },
    );
  }

  /// TR-05: Startet gezielte Wiederholung der Aufgaben aus dem Fehlerstapel.
  void _starteWiederholung() {
    if (!_fortschritt.hatFehler) return;
    final fehlerAufgaben = _fortschritt.fehlerAufgaben;
    if (fehlerAufgaben.isEmpty) return;
    final raetsel = fehlerAufgaben.first;

    _oeffneUebung(
      raetsel,
      titelPrefix: 'Wiederholung',
      onErgebnis: (richtig) {
        final vorher = _fortschritt;
        setState(() {
          if (richtig) {
            _fortschritt = _fortschritt.mitGeloesterAufgabe(
              raetsel.id,
              katalogModule: AkademieKatalog.module,
            );
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                behavior: SnackBarBehavior.floating,
                backgroundColor: Farben.flaeche2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(KitRadien.klein),
                  side: const BorderSide(color: Farben.erfolg),
                ),
                content: const Text(
                  'Klasse! Fehler wiederholt und erfolgreich behoben.',
                  style: TextStyle(color: Farben.textPrimaer),
                ),
                duration: const Duration(seconds: 2),
              ),
            );
          } else {
            _fortschritt = _fortschritt.mitFehlversuch(raetsel.id);
          }
        });
        widget.onFortschrittGeaendert?.call(_fortschritt);
        _pruefeNeueAbzeichen(vorher, _fortschritt);
      },
    );
  }

  /// TR-07: Startet die deterministische Aufgabe des Tages.
  void _starteAufgabeDesTages() {
    final datum = _heute;
    final raetsel = AkademieTagesAufgabe.fuerDatum(datum);

    _oeffneUebung(
      raetsel,
      titelPrefix:
          'Tagesaufgabe (${AkademieTagesAufgabe.formatiertesDatum(datum)})',
      onErgebnis: (richtig) {
        final vorher = _fortschritt;
        setState(() {
          if (richtig) {
            _fortschritt = _fortschritt.mitGeloesterTagesAufgabe(
              datum,
              raetsel.id,
              katalogModule: AkademieKatalog.module,
            );
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                behavior: SnackBarBehavior.floating,
                backgroundColor: Farben.flaeche2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(KitRadien.klein),
                  side: const BorderSide(color: Farben.erfolg),
                ),
                content: const Text(
                  'Klasse! Aufgabe des Tages erfolgreich gelöst.',
                  style: TextStyle(color: Farben.textPrimaer),
                ),
                duration: const Duration(seconds: 2),
              ),
            );
          } else {
            _fortschritt = _fortschritt.mitFehlversuch(raetsel.id);
          }
        });
        widget.onFortschrittGeaendert?.call(_fortschritt);
        _pruefeNeueAbzeichen(vorher, _fortschritt);
      },
    );
  }

  void _oeffneLernkarte(AkademieModul modul) {
    final lernkarte = modul.lernkarte;
    if (lernkarte == null) {
      _starteModulUebung(modul);
      return;
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SafeArea(
        child: Container(
          key: Key('akademie-lernkarte-${modul.id}'),
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.9,
          ),
          margin: const EdgeInsets.only(top: Abstaende.m),
          padding: const EdgeInsets.all(Abstaende.l),
          decoration: const BoxDecoration(
            color: Farben.flaeche1,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(KitRadien.sheet),
              topRight: Radius.circular(KitRadien.sheet),
            ),
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Farben.flaeche3,
                        borderRadius: BorderRadius.circular(KitRadien.chip),
                      ),
                      child: Text(
                        'Stufe ${modul.stufe} · Thema: ${modul.thema}',
                        style: const TextStyle(
                          color: Farben.akzent,
                          fontSize: typoMikro,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      key: const Key('lernkarte-schliessen'),
                      icon:
                          const Icon(Icons.close, color: Farben.textGedaempft),
                      onPressed: () => Navigator.of(ctx).pop(),
                      tooltip: 'Schließen',
                    ),
                  ],
                ),
                const SizedBox(height: Abstaende.s),
                Text(
                  lernkarte.titel,
                  style: const TextStyle(
                    color: Farben.textPrimaer,
                    fontSize: typoTitel,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  lernkarte.zusammenfassung,
                  style: const TextStyle(
                    color: Farben.textSekundaer,
                    fontSize: typoTextKlein,
                  ),
                ),
                const SizedBox(height: Abstaende.l),
                const Text(
                  'Kernkonzepte:',
                  style: TextStyle(
                    color: Farben.textPrimaer,
                    fontSize: typoLabel,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: Abstaende.s),
                for (final punkt in lernkarte.kernpunkte)
                  Padding(
                    padding: const EdgeInsets.only(bottom: Abstaende.s),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.check_circle_outline,
                            size: 16, color: Farben.akzent),
                        const SizedBox(width: Abstaende.s),
                        Expanded(
                          child: Text(
                            punkt,
                            style: const TextStyle(
                              color: Farben.textPrimaer,
                              fontSize: typoTextKlein,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: Abstaende.m),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Syntax-Beispiel:',
                      style: TextStyle(
                        color: Farben.textPrimaer,
                        fontSize: typoLabel,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      lernkarte.beispielSprache.toUpperCase(),
                      style: const TextStyle(
                        color: Farben.textGedaempft,
                        fontSize: typoMikro,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Abstaende.xs),
                CodeBlock(code: lernkarte.codeBeispiel),
                const SizedBox(height: Abstaende.l),
                Container(
                  key: const Key('lernkarte-fallen'),
                  padding: const EdgeInsets.all(Abstaende.m),
                  decoration: BoxDecoration(
                    color: Farben.warnung.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(KitRadien.karte),
                    border: Border.all(
                      color: Farben.warnung.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.warning_amber_rounded,
                              color: Farben.warnung, size: 20),
                          SizedBox(width: Abstaende.s),
                          Text(
                            'Typische Fallen & Denkfehler',
                            style: TextStyle(
                              color: Farben.warnung,
                              fontSize: typoLabel,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: Abstaende.s),
                      for (final falle in lernkarte.typischeFallen)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('• ',
                                  style: TextStyle(color: Farben.warnung)),
                              Expanded(
                                child: Text(
                                  falle,
                                  style: const TextStyle(
                                    color: Farben.textPrimaer,
                                    fontSize: typoMetaFein,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: Abstaende.m),
                Container(
                  key: const Key('lernkarte-tipp'),
                  padding: const EdgeInsets.all(Abstaende.m),
                  decoration: BoxDecoration(
                    color: Farben.flaeche2,
                    borderRadius: BorderRadius.circular(KitRadien.karte),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.lightbulb_outline,
                          color: Farben.erfolg, size: 20),
                      const SizedBox(width: Abstaende.s),
                      Expanded(
                        child: Text(
                          lernkarte.praxistipp,
                          style: const TextStyle(
                            color: Farben.textSekundaer,
                            fontSize: typoMetaFein,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: Abstaende.l),
                SpielKnopf(
                  key: const Key('lernkarte-starten'),
                  rolle: KnopfRolle.primaer,
                  icon: Icons.play_arrow_rounded,
                  beschriftung: 'Jetzt üben (${modul.anzahlAufgaben} Aufgaben)',
                  onDruck: () {
                    Navigator.of(ctx).pop();
                    _starteModulUebung(modul);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _starteEinstufung() async {
    final aufgaben = AkademieEinstufung.standardAufgaben;
    final ergebnisse = <bool>[];
    final zwischenGeloest = <String>[];
    final zwischenFehler = <String>[];

    for (var i = 0; i < aufgaben.length; i++) {
      final raetsel = aufgaben[i];
      bool? frageRichtig;
      while (frageRichtig == null) {
        await showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          backgroundColor: Farben.transparent,
          builder: (ctx) => SafeArea(
            child: Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: RaetselSheet(
                key: ValueKey('einstufung-frage-$i-${raetsel.id}'),
                raetsel: raetsel,
                bonusBetrag: 0,
                prTitel:
                    'Einstufungstest (${i + 1}/${aufgaben.length}) · Schwierigkeit ${raetsel.stufe}',
                onAntwort: (antwort) {
                  frageRichtig = antwort.richtig;
                },
              ),
            ),
          ),
        );
        if (!mounted) return;
        if (frageRichtig == null) {
          final abbrechen = await showDialog<bool>(
            context: context,
            barrierDismissible: false,
            builder: (ctx) => AlertDialog(
              key: const Key('einstufung-abbrechen-dialog'),
              backgroundColor: Farben.flaeche2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(KitRadien.karte),
                side: const BorderSide(color: Farben.akzent),
              ),
              title: const Text(
                'Einstufung abbrechen?',
                style: TextStyle(
                  color: Farben.textPrimaer,
                  fontSize: typoTitel,
                  fontWeight: FontWeight.w700,
                ),
              ),
              content: const Text(
                'Wenn du den Einstufungstest jetzt abbrichst, wird er nicht gewertet und es werden keine Fehlversuche gezählt.',
                style: TextStyle(
                  color: Farben.textSekundaer,
                  fontSize: typoTextKlein,
                ),
              ),
              actions: [
                SpielKnopf.kompakt(
                  key: const Key('einstufung-abbrechen-knopf'),
                  rolle: KnopfRolle.sekundaer,
                  beschriftung: 'Abbrechen',
                  onDruck: () => Navigator.of(ctx).pop(true),
                ),
                SpielKnopf.kompakt(
                  key: const Key('einstufung-weiter-knopf'),
                  rolle: KnopfRolle.primaer,
                  beschriftung: 'Weiter',
                  onDruck: () => Navigator.of(ctx).pop(false),
                ),
              ],
            ),
          );
          if (!mounted) return;
          if (abbrechen == true) {
            return;
          }
        }
      }
      final korrekt = frageRichtig!;
      ergebnisse.add(korrekt);
      if (korrekt) {
        zwischenGeloest.add(raetsel.id);
      } else {
        zwischenFehler.add(raetsel.id);
      }
      if (!mounted) return;
    }

    for (final id in zwischenGeloest) {
      _fortschritt = _fortschritt.mitGeloesterAufgabe(id);
    }
    for (final id in zwischenFehler) {
      _fortschritt = _fortschritt.mitFehlversuch(id);
    }

    final punkte = ergebnisse.where((r) => r).length;
    final stufe = AkademieEinstufung.bestimmeStufe(richtigeAntworten: punkte);

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        key: const Key('einstufung-ergebnis'),
        backgroundColor: Farben.flaeche2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(KitRadien.karte),
          side: const BorderSide(color: Farben.akzent),
        ),
        title: const Row(
          children: [
            Icon(Icons.workspace_premium_rounded,
                color: Farben.akzent, size: 28),
            SizedBox(width: Abstaende.s),
            Expanded(
              child: Text(
                'Einstufungsergebnis',
                style: TextStyle(
                  color: Farben.textPrimaer,
                  fontSize: typoTitel,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$punkte von ${aufgaben.length} Aufgaben richtig gelöst.',
              style: const TextStyle(
                color: Farben.textSekundaer,
                fontSize: typoTextKlein,
              ),
            ),
            const SizedBox(height: Abstaende.m),
            Container(
              padding: const EdgeInsets.all(Abstaende.m),
              decoration: BoxDecoration(
                color: Farben.flaeche3,
                borderRadius: BorderRadius.circular(KitRadien.chip),
              ),
              child: Row(
                children: [
                  const Icon(Icons.stars_rounded,
                      color: Farben.akzent, size: 24),
                  const SizedBox(width: Abstaende.s),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Dein Einstiegs-Level:',
                          style: TextStyle(
                            color: Farben.textGedaempft,
                            fontSize: typoMikro,
                          ),
                        ),
                        Text(
                          'Stufe $stufe · ${AkademieEinstufung.stufenTitel(stufe)}',
                          style: const TextStyle(
                            color: Farben.akzent,
                            fontSize: typoLabel,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Abstaende.m),
            Text(
              stufe == 3
                  ? 'Hervorragend! Alle 7 Module im Lernpfad sind für dich freigeschaltet.'
                  : stufe == 2
                      ? 'Klasse! Module der Stufen 1 und 2 sind für dich freigeschaltet.'
                      : 'Module der Stufe 1 sind freigeschaltet. Arbeite dich Schritt für Schritt voran!',
              style: const TextStyle(
                color: Farben.textPrimaer,
                fontSize: typoTextKlein,
              ),
            ),
          ],
        ),
        actions: [
          SpielKnopf.kompakt(
            key: const Key('einstufung-abschliessen'),
            rolle: KnopfRolle.primaer,
            beschriftung: 'Lernpfad starten',
            onDruck: () => Navigator.of(ctx).pop(),
          ),
        ],
      ),
    );

    if (!mounted) return;
    setState(() {
      _fortschritt = _fortschritt.mitEinstufung(stufe: stufe, punkte: punkte);
    });
    widget.onFortschrittGeaendert?.call(_fortschritt);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Farben.flaeche0,
      appBar: AppBar(
        backgroundColor: Farben.flaeche1,
        elevation: 0,
        leading: IconButton(
          key: const Key('akademie-zurueck'),
          icon: const Icon(Icons.arrow_back, color: Farben.textPrimaer),
          onPressed: () => Navigator.of(context).pop(),
          tooltip: 'Zurück',
        ),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Akademie',
              style: TextStyle(
                color: Farben.textPrimaer,
                fontSize: typoTitel,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              'Lernpfad, Schulung & Freies Training',
              style: TextStyle(
                color: Farben.textGedaempft,
                fontSize: typoMetaFein,
              ),
            ),
          ],
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: Abstaende.m,
              vertical: Abstaende.s,
            ),
            child: Column(
              children: [
                if (_fortschritt.trainermodusAktiv) ...[
                  _baueTrainerBanner(),
                  const SizedBox(height: Abstaende.s),
                ],
                _baueWiederholungskarte(),
                const SizedBox(height: Abstaende.s),
                _baueAufgabeDesTagesKarte(),
                const SizedBox(height: Abstaende.s),
                _baueEinstufungskarte(),
                const SizedBox(height: Abstaende.s),
                _baueTrainingBanner(),
                const SizedBox(height: Abstaende.m),
                _baueUebersichtHeader(),
                const SizedBox(height: Abstaende.s),
                _baueModulListe(),
                const SizedBox(height: Abstaende.l),
                _baueFortschrittskarte(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _baueTrainerBanner() {
    return Container(
      key: const Key('akademie-trainer-banner'),
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: BoxDecoration(
        color: Farben.akzent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(KitRadien.karte),
        border: Border.all(color: Farben.akzent.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(Abstaende.s),
            decoration: BoxDecoration(
              color: Farben.akzent.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.co_present_rounded,
              color: Farben.akzent,
              size: 22,
            ),
          ),
          const SizedBox(width: Abstaende.m),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Trainermodus aktiv',
                  style: TextStyle(
                    color: Farben.akzent,
                    fontSize: typoLabel,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Alle 7 Module freigeschaltet · Didaktische Musterlösungen & Fehlschlüsse in Aufgaben einsehbar.',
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
    );
  }

  Widget _baueEinstufungskarte() {
    return Container(
      key: const Key('akademie-einstufungskarte'),
      padding: const EdgeInsets.symmetric(
        horizontal: Abstaende.m,
        vertical: Abstaende.s,
      ),
      decoration: BoxDecoration(
        color: Farben.flaeche2,
        borderRadius: BorderRadius.circular(KitRadien.karte),
        border: Border.all(
          color: _fortschritt.einstufungAbsolviert
              ? Farben.erfolg.withValues(alpha: 0.4)
              : Farben.akzent.withValues(alpha: 0.4),
        ),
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
                  color: _fortschritt.einstufungAbsolviert
                      ? Farben.erfolg.withValues(alpha: 0.15)
                      : Farben.akzent.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _fortschritt.einstufungAbsolviert
                      ? Icons.verified_rounded
                      : Icons.speed_rounded,
                  color: _fortschritt.einstufungAbsolviert
                      ? Farben.erfolg
                      : Farben.akzent,
                  size: 20,
                ),
              ),
              const SizedBox(width: Abstaende.s),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Lernpfad & Einstufung',
                      maxLines: 2,
                      style: TextStyle(
                        color: Farben.textPrimaer,
                        fontSize: typoLabel,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Container(
                      key: const Key('akademie-aktuelle-stufe'),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: Farben.flaeche4,
                        borderRadius: BorderRadius.circular(KitRadien.chip),
                      ),
                      child: Text(
                        'Stufe ${_fortschritt.aktuelleStufe} · ${_fortschritt.stufenName}',
                        style: const TextStyle(
                          color: Farben.akzent,
                          fontSize: typoMikro,
                          fontWeight: FontWeight.w700,
                        ),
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
              key: const Key('akademie-einstufung-knopf'),
              rolle: KnopfRolle.sekundaer,
              icon: Icons.quiz_outlined,
              beschriftung: _fortschritt.einstufungAbsolviert
                  ? 'Einstufung wiederholen'
                  : 'Einstufungstest starten (3 Fragen)',
              onDruck: _starteEinstufung,
            ),
          ),
        ],
      ),
    );
  }

  /// TR-07: Karte für die deterministische Aufgabe des Tages.
  Widget _baueAufgabeDesTagesKarte() {
    final datum = _heute;
    final raetsel = AkademieTagesAufgabe.fuerDatum(datum);
    final istGeloest = _fortschritt.istTagesAufgabeGeloest(datum);

    return Container(
      key: const Key('akademie-aufgabe-des-tages-karte'),
      padding: const EdgeInsets.symmetric(
        horizontal: Abstaende.m,
        vertical: Abstaende.s,
      ),
      decoration: BoxDecoration(
        color: Farben.flaeche2,
        borderRadius: BorderRadius.circular(KitRadien.karte),
        border: Border.all(
          color: istGeloest
              ? Farben.erfolg.withValues(alpha: 0.5)
              : Farben.akzent.withValues(alpha: 0.5),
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
                  color: istGeloest
                      ? Farben.erfolg.withValues(alpha: 0.15)
                      : Farben.akzent.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  istGeloest ? Icons.check_circle_rounded : Icons.today_rounded,
                  color: istGeloest ? Farben.erfolg : Farben.akzent,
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
                            'Aufgabe des Tages',
                            style: TextStyle(
                              color: Farben.textPrimaer,
                              fontSize: typoLabel,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: Abstaende.s),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: istGeloest
                                ? Farben.erfolg.withValues(alpha: 0.2)
                                : Farben.akzent.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(KitRadien.chip),
                          ),
                          child: Text(
                            istGeloest
                                ? 'Gelöst'
                                : 'Schwierigkeit ${raetsel.stufe}',
                            key: istGeloest
                                ? const Key('tagesaufgabe-geloest-badge')
                                : null,
                            style: TextStyle(
                              color: istGeloest ? Farben.erfolg : Farben.akzent,
                              fontSize: typoMikro,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      istGeloest
                          ? 'Heute bereits erfolgreich gelöst! Komme morgen wieder.'
                          : '${AkademieTagesAufgabe.formatiertesDatum(datum)} · ${raetsel.thema}',
                      style: TextStyle(
                        color: istGeloest
                            ? Farben.erfolgText
                            : Farben.textGedaempft,
                        fontSize: typoMetaFein,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Abstaende.s),
          SpielKnopf.kompakt(
            key: const Key('akademie-aufgabe-des-tages-knopf'),
            rolle: istGeloest ? KnopfRolle.sekundaer : KnopfRolle.primaer,
            icon: istGeloest ? Icons.refresh_rounded : Icons.play_arrow_rounded,
            beschriftung: istGeloest
                ? 'Nochmal ansehen'
                : 'Tages-Challenge starten (${raetsel.sprache.anzeigeName})',
            onDruck: _starteAufgabeDesTages,
          ),
        ],
      ),
    );
  }

  /// TR-06: Fortschrittskarte mit Gesamtmetriken und Abzeichen-Übersicht.
  Widget _baueFortschrittskarte() {
    final module = AkademieKatalog.module;
    final abgeschlossen = _fortschritt.anzahlAbgeschlosseneModule(module);
    final prozent = (_fortschritt.gesamtFortschritt(module) * 100).round();
    final alleAbzeichen = AkademieAbzeichenKatalog.alle;
    final freigeschaltet =
        alleAbzeichen.where((a) => a.istFreigeschaltet(_fortschritt)).length;

    return Container(
      key: const Key('akademie-fortschrittskarte'),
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
              Container(
                padding: const EdgeInsets.all(Abstaende.s),
                decoration: BoxDecoration(
                  color: Farben.akzent.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.insights_rounded,
                  color: Farben.akzent,
                  size: 22,
                ),
              ),
              const SizedBox(width: Abstaende.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Lernfortschritt & Meilensteine',
                      style: TextStyle(
                        color: Farben.textPrimaer,
                        fontSize: typoLabel,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$abgeschlossen von ${module.length} Modulen abgeschlossen · ${_fortschritt.anzahlGeloesteAufgaben} Aufgaben gelöst',
                      style: const TextStyle(
                        color: Farben.textGedaempft,
                        fontSize: typoMetaFein,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Farben.flaeche4,
                  borderRadius: BorderRadius.circular(KitRadien.chip),
                ),
                child: Text(
                  '$prozent %',
                  style: const TextStyle(
                    color: Farben.akzent,
                    fontSize: typoMikro,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: Abstaende.m),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: _fortschritt.gesamtFortschritt(module),
              minHeight: 6,
              backgroundColor: Farben.flaeche3,
              valueColor: const AlwaysStoppedAnimation<Color>(Farben.akzent),
            ),
          ),
          if (_fortschritt.weiterbildungsEntscheidungen > 0) ...[
            const SizedBox(height: Abstaende.m),
            Container(
              key: const Key('akademie-schulungen-anzahl'),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Farben.akzent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(KitRadien.chip),
                border:
                    Border.all(color: Farben.akzent.withValues(alpha: 0.35)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.psychology_rounded,
                      size: 16, color: Farben.akzent),
                  const SizedBox(width: 8),
                  Text(
                    '${_fortschritt.weiterbildungsEntscheidungen} Team-Weiterbildung${_fortschritt.weiterbildungsEntscheidungen == 1 ? '' : 'en'} im Projekt gefördert',
                    style: const TextStyle(
                      color: Farben.akzent,
                      fontSize: typoMikro,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: Abstaende.m),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Flexible(
                child: Text(
                  'Abzeichen & Erfolge:',
                  style: TextStyle(
                    color: Farben.textPrimaer,
                    fontSize: typoMetaFein,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: Abstaende.xs),
              Flexible(
                child: Text(
                  '$freigeschaltet von ${alleAbzeichen.length} freigeschaltet',
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                    color: Farben.textGedaempft,
                    fontSize: typoMikro,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: Abstaende.s),
          Wrap(
            key: const Key('akademie-abzeichen-bereich'),
            spacing: Abstaende.s,
            runSpacing: Abstaende.s,
            children: [
              for (final abzeichen in alleAbzeichen)
                _baueAbzeichenChip(abzeichen),
            ],
          ),
        ],
      ),
    );
  }

  void _pruefeNeueAbzeichen(
    LernpfadFortschritt vorher,
    LernpfadFortschritt nachher,
  ) {
    if (!mounted) return;
    for (final abzeichen in AkademieAbzeichenKatalog.alle) {
      if (!abzeichen.istFreigeschaltet(vorher) &&
          abzeichen.istFreigeschaltet(nachher)) {
        zeigeMedailleFreigeschaltetDialog(
          context: context,
          titel: abzeichen.titel,
          beschreibung: abzeichen.beschreibung,
          abzeichenId: abzeichen.id,
          iconKey: abzeichen.icon,
        );
        break;
      }
    }
  }

  void _zeigeAbzeichenInfoDialog(AkademieAbzeichen abzeichen) {
    final aktiv = abzeichen.istFreigeschaltet(_fortschritt);
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        key: const Key('abzeichen-info-dialog'),
        backgroundColor: Farben.flaeche1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(KitRadien.karte),
          side: BorderSide(
            color: aktiv ? Farben.akzent : Farben.flaeche4,
            width: 1.5,
          ),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Padding(
            padding: const EdgeInsets.all(Abstaende.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                MedailleGrafik.ausAbzeichen(
                  key: const Key('abzeichen-info-medaille'),
                  abzeichen: abzeichen,
                  aktiv: aktiv,
                  groesse: 72,
                ),
                const SizedBox(height: Abstaende.m),
                Text(
                  abzeichen.titel,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Farben.textPrimaer,
                    fontSize: typoTitel,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: Abstaende.s),
                Text(
                  abzeichen.beschreibung,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Farben.textSekundaer,
                    fontSize: typoTextKlein,
                    height: 1.4,
                  ),
                ),
                if (!aktiv) ...[
                  const SizedBox(height: Abstaende.m),
                  Container(
                    key: const Key('abzeichen-info-fortschritt'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: Abstaende.m,
                      vertical: Abstaende.s,
                    ),
                    decoration: BoxDecoration(
                      color: Farben.flaeche2,
                      borderRadius: BorderRadius.circular(KitRadien.chip),
                      border: Border.all(color: Farben.flaeche4),
                    ),
                    child: Text(
                      abzeichen.fortschrittText(_fortschritt),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Farben.textGedaempft,
                        fontSize: typoMikro,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: Abstaende.l),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    key: const Key('abzeichen-info-schliessen'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: aktiv ? Farben.akzent : Farben.flaeche3,
                      foregroundColor:
                          aktiv ? Farben.flaeche0 : Farben.textPrimaer,
                    ),
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text('Schließen'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _baueAbzeichenChip(AkademieAbzeichen abzeichen) {
    final aktiv = abzeichen.istFreigeschaltet(_fortschritt);
    return Tooltip(
      message:
          '${abzeichen.titel}: ${abzeichen.beschreibung}${aktiv ? "" : " (Gesperrt)"}',
      child: InkWell(
        borderRadius: BorderRadius.circular(KitRadien.chip),
        onTap: () => _zeigeAbzeichenInfoDialog(abzeichen),
        child: Container(
          key: Key('akademie-abzeichen-${abzeichen.id}'),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color:
                aktiv ? Farben.akzent.withValues(alpha: 0.15) : Farben.flaeche1,
            borderRadius: BorderRadius.circular(KitRadien.chip),
            border: Border.all(
              color: aktiv ? Farben.akzent : Farben.flaeche4,
              width: aktiv ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              MedailleGrafik.ausAbzeichen(
                abzeichen: abzeichen,
                aktiv: aktiv,
                groesse: 16,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  abzeichen.titel,
                  style: TextStyle(
                    color: aktiv ? Farben.textPrimaer : Farben.textGedaempft,
                    fontSize: typoMikro,
                    fontWeight: aktiv ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
