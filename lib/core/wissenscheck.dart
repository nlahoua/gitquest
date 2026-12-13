// LRN-05 — Wissenscheck aus dem Spielverlauf.
//
// WOZU
//
// Ein Lernspiel prueft sein Publikum bisher gar nicht: Am Ende steht ein
// Bericht, den man lesen kann — oder auch nicht. Wer sein Wissen aber
// ABRUFEN muss, behaelt mehr als wer nur zusieht. LRN-05 verlangt deshalb
// einen Wissenscheck, und zwar keinen generischen: die Fragen kommen aus
// dem SPIELVERLAUF der gerade beendeten Partie.
//
// WAS HIER STEHT
//
// Die Fragen entstehen aus den ZAHLEN DES ABSCHLUSS-REPORTS ([AbschlussReport])
// — also aus demselben Hauptbuch, das der Bericht ohnehin zeigt. Es gibt
// KEINE zweite Wahrheit: die richtige Antwort IST die Rechnung des Spiels,
// nicht Geschmack. [WissenscheckKatalog.aus] nimmt die Zahlen, nie eine
// Meinung.
//
// Jede Frage nennt ausserdem die LEITFRAGE des Lernziels, das sie prueft
// ([LernzielKatalog], LRN-01) — ein Quiz ohne Lehre waere kein
// Wissenscheck. Die vier Fragen decken die vier Ecken des Modells ab:
//   * Ergebnis (Umsatz − Aufwand)        -> LZ-14 (GuV)
//   * Deckung des Aufwands (Break-even)  -> LZ-09 (Kostenrechnung)
//   * Verlorene Tage durch Huerden       -> LZ-13 (Huerden)
//   * Eigen- gegen Fremdkapital          -> LZ-06 (Bilanz)
//
// Der Check behauptet NICHTS, was die Zahlen nicht hergeben: laesst sich
// eine Frage nicht eindeutig stellen (zwei gleiche Antwortmoeglichkeiten,
// fehlende Firmenakte), faellt sie WEG statt zu raten. Eine erfundene
// Antwort waere schlimmer als keine Frage.
//
// [WissenscheckErgebnis] sammelt die Antworten (jede Frage zaehlt EINMAL)
// und nennt die Lernziele, bei denen etwas daneben ging — das ist die
// Anknuepfung fuer LRN-06 (Fehlvorstellungen gezielt aufloesen).
//
// SIM-01: reine Werte, kein Random, kein DateTime. Derselbe Spielverlauf
// ergibt dieselben Fragen und dieselben richtigen Antworten.

import 'format.dart';
import 'lernziele.dart';

/// Eine Prueffrage aus dem Spielverlauf.
class WissensFrage {
  /// Stabile Kennung, aus der Lage gebaut: dieselbe Partie ergibt dieselbe
  /// Frage, und eine Antwort zaehlt nur EINMAL.
  final String id;

  /// Das Lernziel, das diese Frage prueft (Kennung aus [LernzielKatalog]).
  final String lernziel;

  /// Die Kennzahl des Lernziels — das, was der Spieler hier ablesen soll.
  final Kennzahl kennzahl;

  /// Die Prueffrage des Lernziels (LRN-01): die Frage hinter der Frage.
  final String leitfrage;

  /// Die konkrete Frage aus DIESEM Spielverlauf (Spieler-Text).
  final String frage;

  /// Die waehlbaren Antworten (Spieler-Text, echte Umlaute).
  final List<String> optionen;

  /// Der Index der richtigen Antwort in [optionen].
  final int richtig;

  /// Was wirklich geschah — die Aufloesung aus den Zahlen des Spiels.
  final String aufloesung;

  /// Woraus die richtige Antwort folgt (Modellbezug, kein Bauchgefuehl).
  final String beleg;

  /// LRN-06: je Ablenkung (Options-Index) die Kennung der FEHLVORSTELLUNG,
  /// die hinter genau dieser falschen Antwort steckt. Die richtige Option
  /// traegt KEINEN Eintrag — sie ist kein Denkfehler. Wer das Falsche tippt,
  /// verraet damit SEINE Verwechslung; `lib/core/fehlvorstellung.dart` loest
  /// sie gezielt auf. Leer, wenn eine Frage (noch) keine benannten
  /// Ablenkungen hat.
  final Map<int, String> fehlschluss;

  const WissensFrage({
    required this.id,
    required this.lernziel,
    required this.kennzahl,
    required this.leitfrage,
    required this.frage,
    required this.optionen,
    required this.richtig,
    required this.aufloesung,
    required this.beleg,
    this.fehlschluss = const {},
  });

  /// Ist diese Wahl die richtige?
  bool istRichtig(int gewaehlt) => gewaehlt == richtig;

  /// Die richtige Antwort als Text.
  String get richtigeOption => optionen[richtig];

  /// Ist die Frage ueberhaupt eindeutig? Mindestens zwei Antworten und genau
  /// eine richtige darunter. Sonst waere der Check Raten.
  bool get istGueltig =>
      optionen.length >= 2 && richtig >= 0 && richtig < optionen.length;
}

/// Die fertigen Optionen einer Frage: die Texte und der Index der richtigen.
class _Wahl {
  final List<String> optionen;
  final int richtig;

  /// Je Option die Kennung der dahinterstehenden Groesse — die Grundlage
  /// fuer die Fehlvorstellungen (LRN-06). Die richtige Option traegt ihre
  /// eigene Kennung, wird dort aber nicht ausgewertet.
  final List<String> labels;
  const _Wahl(this.optionen, this.richtig, this.labels);
}

/// Baut die Optionen aus Kandidaten-Zahlen.
///
/// Zwei Regeln halten den Check ehrlich:
///   * gleiche Werte fallen zusammen — sonst gaebe es zwei richtige,
///   * die Reihenfolge ist AUFSTEIGEND (deterministisch), damit die richtige
///     Antwort nicht immer an erster Stelle steht.
/// Bleiben weniger als zwei Werte uebrig, ist die Frage nicht stellbar:
/// dann liefert die Funktion `null`, und der Aufrufer laesst sie weg.
///
/// [labels] laeuft PARALLEL zu [kandidaten] und wandert mit dem Sortieren:
/// so bleibt zu jeder Option bekannt, WELCHE Groesse sie ist (LRN-06).
_Wahl? _wahlAus(
  List<double> kandidaten,
  double korrekt,
  String Function(double) alsText, {
  required List<String> labels,
}) {
  assert(kandidaten.length == labels.length,
      'Zu jeder Kandidaten-Zahl gehoert genau ein Label.');
  final paare = <(double, String)>[];
  final gesehen = <String>{};
  for (var i = 0; i < kandidaten.length; i++) {
    if (gesehen.add(kandidaten[i].toStringAsFixed(2))) {
      paare.add((kandidaten[i], labels[i]));
    }
  }
  if (paare.length < 2) return null;
  paare.sort((a, b) => a.$1.compareTo(b.$1));
  final richtig = paare.indexWhere((p) => (p.$1 - korrekt).abs() < 0.005);
  if (richtig < 0) return null;
  return _Wahl(
    [for (final p in paare) alsText(p.$1)],
    richtig,
    [for (final p in paare) p.$2],
  );
}

/// LRN-06: aus den Labels einer Wahl die Fehlvorstellungen bauen.
///
/// Nur die ABLENKUNGEN zaehlen — eine richtige Antwort ist kein Denkfehler.
/// Ein Label ohne bekannte Kennung bleibt draussen (kein erfundener Befund).
Map<int, String> _fehlschluesse(_Wahl wahl, Map<String, String> nachLabel) {
  final m = <int, String>{};
  for (var i = 0; i < wahl.labels.length; i++) {
    if (i == wahl.richtig) continue;
    final id = nachLabel[wahl.labels[i]];
    if (id != null) m[i] = id;
  }
  return m;
}

/// Die Groessen-Namen der Ergebnis-Frage (LZ-14).
const List<String> _ergebnisLabels = [
  'ergebnis',
  'umsatz',
  'aufwand',
  'firmenwert'
];

/// LRN-06: die Verwechslungen hinter den Ablenkungen der Ergebnis-Frage.
const Map<String, String> _ergebnisFehlschluss = {
  'umsatz': 'umsatz-fuer-ergebnis',
  'aufwand': 'aufwand-fuer-ergebnis',
  'firmenwert': 'firmenwert-fuer-ergebnis',
};

/// Die Groessen-Namen der Huerden-Frage (LZ-13).
const List<String> _huerdenLabels = ['tage', 'huerden', 'verzug', 'dauer'];

/// LRN-06: die Verwechslungen hinter den Ablenkungen der Huerden-Frage.
const Map<String, String> _huerdenFehlschluss = {
  'huerden': 'huerdenzahl-fuer-tage',
  'verzug': 'verzug-fuer-huerdentage',
  'dauer': 'dauer-fuer-huerdentage',
};

/// Die Groessen-Namen der Eigenkapital-Frage (LZ-06).
const List<String> _eigenkapitalLabels = [
  'eigenkapital',
  'schulden',
  'rueckstellungen',
  'kasse',
];

/// LRN-06: die Verwechslungen hinter den Ablenkungen der Bilanz-Frage.
const Map<String, String> _eigenkapitalFehlschluss = {
  'schulden': 'schulden-fuer-eigenkapital',
  'rueckstellungen': 'rueckstellungen-fuer-eigenkapital',
  'kasse': 'kasse-fuer-eigenkapital',
};

/// Ganze Euro mit Tausenderpunkt — wie im Abschluss-Report.
String _eur(double v) => formatGeld(v);

/// Tage in Ein- oder Mehrzahl.
String _tage(double v) => formatTage(v.round());

/// Ganze Prozent.
String _prozent(double v) => formatProzent(v);

/// Die Leitfrage eines Lernziels (leer, wenn es das Ziel nicht gibt).
String _leitfrage(String id) => LernzielKatalog.nachId(id)?.prueffrage ?? '';

/// Die Kennzahl eines Lernziels (Rueckfall: Ergebnis, damit nie geraten wird).
Kennzahl _kennzahl(String id) =>
    LernzielKatalog.nachId(id)?.kennzahl ?? Kennzahl.ergebnis;

/// Der Wissenscheck-Katalog (LRN-05).
///
/// Alle Fragen stammen aus Rechnungen, die das Spiel ohnehin macht. Keine
/// Frage erfindet eine Zahl — sie liest den Verlauf.
class WissenscheckKatalog {
  /// Der Wissenscheck zu einem Spielverlauf.
  ///
  /// [umsatz], [aufwand], [ergebnis], [firmenwert], [geplanteTage],
  /// [tatsaechlicheTage], [huerden] und [verloreneTage] stehen im
  /// Abschluss-Report. Die Bilanzwerte ([eigenkapital], [schulden],
  /// [rueckstellungen], [kasse]) kommen aus der Firmenakte und sind `null`,
  /// solange keine vorliegt — dann faellt die Bilanz-Frage weg.
  static List<WissensFrage> aus({
    required double umsatz,
    required double aufwand,
    required double ergebnis,
    required double firmenwert,
    required int geplanteTage,
    required int tatsaechlicheTage,
    required int huerden,
    required int verloreneTage,
    double? eigenkapital,
    double? schulden,
    double? rueckstellungen,
    double? kasse,
  }) {
    final fragen = <WissensFrage>[];
    void dazu(WissensFrage? f) {
      if (f != null) fragen.add(f);
    }

    dazu(fuerErgebnis(
      umsatz: umsatz,
      aufwand: aufwand,
      ergebnis: ergebnis,
      firmenwert: firmenwert,
    ));
    dazu(fuerDeckung(umsatz: umsatz, aufwand: aufwand));
    dazu(fuerHuerdenVerlust(
      geplanteTage: geplanteTage,
      tatsaechlicheTage: tatsaechlicheTage,
      huerden: huerden,
      verloreneTage: verloreneTage,
    ));
    if (eigenkapital != null &&
        schulden != null &&
        rueckstellungen != null &&
        kasse != null) {
      dazu(fuerEigenkapital(
        eigenkapital: eigenkapital,
        schulden: schulden,
        rueckstellungen: rueckstellungen,
        kasse: kasse,
      ));
    }
    return fragen;
  }

  /// LZ-14: Was unter dem Strich steht — Umsatz MINUS Aufwand.
  ///
  /// Die Ablenkungen sind die echten Zahlen der Partie (Umsatz, Aufwand,
  /// Firmenwert). Wer Umsatz fuer Ergebnis haelt, tippt auf den Umsatz —
  /// genau diese Verwechslung soll auffallen.
  static WissensFrage? fuerErgebnis({
    required double umsatz,
    required double aufwand,
    required double ergebnis,
    required double firmenwert,
  }) {
    const lz = 'LZ-14';
    final wahl = _wahlAus(
      [ergebnis, umsatz, aufwand, firmenwert],
      ergebnis,
      _eur,
      labels: _ergebnisLabels,
    );
    if (wahl == null) return null;
    return WissensFrage(
      id: 'wissen-ergebnis-${umsatz.toStringAsFixed(2)}-'
          '${aufwand.toStringAsFixed(2)}',
      lernziel: lz,
      kennzahl: _kennzahl(lz),
      leitfrage: _leitfrage(lz),
      frage: 'Dein Unternehmen hat ${_eur(umsatz)} Umsatz gebucht und '
          '${_eur(aufwand)} Aufwand. Was stand am Ende unter dem Strich?',
      optionen: wahl.optionen,
      richtig: wahl.richtig,
      fehlschluss: _fehlschluesse(wahl, _ergebnisFehlschluss),
      aufloesung: 'Das Ergebnis war ${_eur(ergebnis)} — '
          'Umsatz ${_eur(umsatz)} minus Aufwand ${_eur(aufwand)}.',
      beleg: 'Ergebnis = Umsatz − Aufwand (beide aus dem Hauptbuch). '
          'Der Firmenwert ist etwas anderes: er bewertet die Firma, er ist '
          'kein Kontostand.',
    );
  }

  /// LZ-09: Deckt der Umsatz den Aufwand (Break-even)?
  ///
  /// Die Antwort ist die Regel des Modells: gedeckt ist gedeckt, sobald der
  /// Deckungsgrad 100 % erreicht (Umsatz >= Aufwand).
  static WissensFrage? fuerDeckung({
    required double umsatz,
    required double aufwand,
  }) {
    const lz = 'LZ-09';
    final gedeckt = umsatz >= aufwand;
    final deckung = aufwand <= 0 ? 100.0 : umsatz / aufwand * 100;
    // LRN-06: es gibt hier nur eine Verwechslung — die Break-even-Marke.
    // Wer bei 100 % Deckung "Nein" tippt, verneint sie; wer darunter "Ja"
    // tippt, behauptet sie.
    final fehlschluss = gedeckt
        ? <int, String>{1: 'deckung-verneint'}
        : <int, String>{0: 'deckung-behauptet'};
    return WissensFrage(
      id: 'wissen-deckung-${umsatz.toStringAsFixed(2)}-'
          '${aufwand.toStringAsFixed(2)}',
      lernziel: lz,
      kennzahl: _kennzahl(lz),
      leitfrage: _leitfrage(lz),
      frage: 'Hat dein Umsatz (${_eur(umsatz)}) den Aufwand '
          '(${_eur(aufwand)}) gedeckt — also Gewinn gemacht?',
      optionen: const ['Ja', 'Nein'],
      richtig: gedeckt ? 0 : 1,
      fehlschluss: fehlschluss,
      aufloesung: '${gedeckt ? 'Ja' : 'Nein'} — der Deckungsgrad war '
          '${_prozent(deckung)} '
          '${gedeckt ? '(mindestens 100 %)' : '(unter 100 %)'}.',
      beleg: 'Gedeckt ist gedeckt, sobald Umsatz >= Aufwand. Der '
          'Deckungsgrad ist Umsatz / Aufwand — die 100 % sind die '
          'Break-even-Marke.',
    );
  }

  /// LZ-13: Was die Huerden WIRKLICH gekostet haben — in Arbeitstagen.
  ///
  /// Die Ablenkungen sind die nahen Verwechslungen: die ZAHL der Huerden
  /// (ein Ereignis, kein Tag), der Verzug gegenueber dem Plan und die
  /// Gesamtdauer des Projekts.
  static WissensFrage? fuerHuerdenVerlust({
    required int geplanteTage,
    required int tatsaechlicheTage,
    required int huerden,
    required int verloreneTage,
  }) {
    const lz = 'LZ-13';
    final verzug = tatsaechlicheTage - geplanteTage;
    final wahl = _wahlAus(
      [
        verloreneTage.toDouble(),
        huerden.toDouble(),
        verzug.toDouble(),
        tatsaechlicheTage.toDouble(),
      ],
      verloreneTage.toDouble(),
      _tage,
      labels: _huerdenLabels,
    );
    if (wahl == null) return null;
    return WissensFrage(
      id: 'wissen-huerden-$huerden-${verloreneTage.toDouble().toStringAsFixed(0)}',
      lernziel: lz,
      kennzahl: _kennzahl(lz),
      leitfrage: _leitfrage(lz),
      frage: 'Wie viele Arbeitstage hat dich die Hürden gekostet?',
      optionen: wahl.optionen,
      richtig: wahl.richtig,
      fehlschluss: _fehlschluesse(wahl, _huerdenFehlschluss),
      aufloesung: 'Verloren gingen ${_tage(verloreneTage.toDouble())} '
          'bei $huerden Hürden — der Verzug gegenüber dem Plan war '
          '${_tage(verzug.toDouble())}.',
      beleg: 'Die verlorenen Tage stehen als Kennzahl im Spielstand '
          '(Firma.verloreneTage). Die Zahl der Hürden ist eine ANDERE '
          'Größe: ein Ereignis ist kein Tag.',
    );
  }

  /// LZ-06: Eigen- gegen Fremdkapital.
  ///
  /// Die Ablenkungen sind Schulden und Rueckstellungen — beides
  /// FREMDKAPITAL, das nur geliehen ist. Wer das verwechselt, tippt auf die
  /// Schulden; genau darum geht es in dieser Frage.
  static WissensFrage? fuerEigenkapital({
    required double eigenkapital,
    required double schulden,
    required double rueckstellungen,
    required double kasse,
  }) {
    const lz = 'LZ-06';
    final wahl = _wahlAus(
      [eigenkapital, schulden, rueckstellungen, kasse],
      eigenkapital,
      _eur,
      labels: _eigenkapitalLabels,
    );
    if (wahl == null) return null;
    return WissensFrage(
      id: 'wissen-eigenkapital-${eigenkapital.toStringAsFixed(2)}',
      lernziel: lz,
      kennzahl: _kennzahl(lz),
      leitfrage: _leitfrage(lz),
      frage: 'Wie hoch war dein Eigenkapital am Ende?',
      optionen: wahl.optionen,
      richtig: wahl.richtig,
      fehlschluss: _fehlschluesse(wahl, _eigenkapitalFehlschluss),
      aufloesung: 'Das Eigenkapital war ${_eur(eigenkapital)} — die '
          'Schulden (${_eur(schulden)}) und Rückstellungen '
          '(${_eur(rueckstellungen)}) sind FREMDKAPITAL und gehören nicht '
          'dem Eigentümer.',
      beleg: 'Eigenkapital = Aktiva − Verbindlichkeiten (Firmenakte, '
          'Bilanz). Die Kasse steht auf der Aktivseite — sie ist das, '
          'was da ist, nicht das, was gehört.',
    );
  }
}

/// LRN-12: Die Treffer-Bilanz EINES Lernziels.
///
/// Der Wissenscheck prueft Lernziele, nicht nur Fragen — fuer den Lerneffekt
/// muss man je Lernziel vergleichen koennen. Diese Bilanz ist die kleinste
/// Einheit dieser Messung: wie viele Fragen zu diesem Ziel gestellt und wie
/// viele davon richtig beantwortet wurden.
///
/// Ohne Antworten ist die Quote 0, nicht 1 (wie in LRN-05/07): "nichts
/// geantwortet" ist kein Wissen.
class LernzielBilanz {
  /// Die Kennung des Lernziels (siehe [LernzielKatalog]).
  final String lernziel;

  /// Zahl der gestellten (beantworteten) Fragen zu diesem Ziel.
  final int gestellt;

  /// Zahl der richtigen Antworten darunter.
  final int richtig;

  const LernzielBilanz({
    required this.lernziel,
    this.gestellt = 0,
    this.richtig = 0,
  })  : assert(gestellt >= 0, 'negative Fragen gibt es nicht'),
        assert(richtig >= 0, 'negative Treffer gibt es nicht'),
        assert(richtig <= gestellt, 'mehr Treffer als Fragen');

  /// Zahl der falschen Antworten.
  int get falsch => gestellt - richtig;

  /// Trefferquote 0..1. Ohne Antworten 0.
  double get quote => gestellt == 0 ? 0 : richtig / gestellt;

  /// Wurde zu diesem Ziel ueberhaupt gefragt?
  bool get istLeer => gestellt == 0;
}

/// Das Ergebnis eines Wissenschecks (LRN-05).
///
/// Zaehlt jede Frage genau EINMAL: eine erneut beantwortete Frage darf die
/// Quote nicht schoenrechnen. Ohne Antworten ist die Quote 0, nicht 1 —
/// "nichts geantwortet" ist keine perfekte Leistung.
class WissenscheckErgebnis {
  final Map<String, bool> _treffer = <String, bool>{};
  final Map<String, String> _lernziel = <String, String>{};
  final Map<String, int> _gewaehlt = <String, int>{};

  /// Verbucht eine Antwort. Dieselbe Frage ([WissensFrage.id]) zaehlt nur
  /// einmal — die erste Antwort bleibt stehen.
  void beantworte(WissensFrage frage, int gewaehlt) {
    _treffer.putIfAbsent(frage.id, () => frage.istRichtig(gewaehlt));
    _lernziel.putIfAbsent(frage.id, () => frage.lernziel);
    // LRN-06: die getippte Option bleibt erhalten — sie verraet die
    // Fehlvorstellung hinter einer falschen Antwort.
    _gewaehlt.putIfAbsent(frage.id, () => gewaehlt);
  }

  /// Die getippte Option einer Frage (Index), oder `null` ohne Antwort.
  /// LRN-06 loest daraus die Fehlvorstellung auf.
  int? gewaehlteAntwort(String id) => _gewaehlt[id];

  /// Wurde diese Frage schon beantwortet?
  bool hat(String id) => _treffer.containsKey(id);

  /// Zahl der beantworteten Fragen.
  int get gestellt => _treffer.length;

  /// Zahl der richtigen Antworten.
  int get richtig => _treffer.values.where((t) => t).length;

  /// Zahl der falschen Antworten.
  int get falsch => gestellt - richtig;

  /// Trefferquote 0..1. Ohne Antworten 0.
  double get quote => gestellt == 0 ? 0 : richtig / gestellt;

  /// Die Lernziele, bei denen mindestens eine Frage daneben ging — sortiert
  /// und ohne Doppelte. Sie sind die Anknuepfungspunkte fuer LRN-06
  /// (Fehlvorstellungen gezielt aufloesen).
  List<String> get offeneLernziele {
    final ids = <String>{};
    for (final e in _treffer.entries) {
      if (!e.value) {
        final lz = _lernziel[e.key];
        if (lz != null && lz.isNotEmpty) ids.add(lz);
      }
    }
    return ids.toList()..sort();
  }

  /// LRN-12: die Bilanz je geprueftem Lernziel (Antworten und Treffer).
  ///
  /// Die Grundlage der Lerneffekt-Messung: Vor- und Nachtest werden je
  /// Lernziel verglichen, nicht als eine Gesamtquote. Fragen ohne bekanntes
  /// Lernziel zaehlen nicht mit — es wird nichts dazuerfunden.
  Map<String, LernzielBilanz> get bilanzJeLernziel {
    final m = <String, LernzielBilanz>{};
    for (final e in _treffer.entries) {
      final lz = _lernziel[e.key];
      if (lz == null || lz.isEmpty) continue;
      final alt = m[lz];
      m[lz] = LernzielBilanz(
        lernziel: lz,
        gestellt: (alt?.gestellt ?? 0) + 1,
        richtig: (alt?.richtig ?? 0) + (e.value ? 1 : 0),
      );
    }
    return m;
  }

  /// Die Rueckmeldung nach dem Check (Spieler-Text, echte Umlaute).
  String get rueckmeldung {
    if (gestellt == 0) return 'Noch keine Frage beantwortet.';
    final prozent = (quote * 100).round();
    final hinweis = offeneLernziele.isEmpty
        ? ' Alles richtig — die Modelle sitzen.'
        : ' Sieh dir die Belege zu ${offeneLernziele.join(', ')} noch einmal '
            'an.';
    return 'Du hast $richtig von $gestellt Fragen richtig beantwortet '
        '($prozent %).$hinweis';
  }
}
