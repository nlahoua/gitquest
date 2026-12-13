// CR-01: Das Code-Raetsel — Datenmodell mit harten Grenzen, kein Flutter.
//
// WARUM ES DIESE DATEI GIBT
//   Das Spiel lehrt Git Flow und Agiles Arbeiten; ein Lernspiel prueft aber
//   nur, was es lehrt. Diese Raetsel kommen als Review-Anfragen ins Spiel:
//   kurze Code-Haeppchen, genau vier Antworten, eine richtig. Sie sind reine
//   Daten nach dem Muster von [WissensFrage] — deterministisch, testbar,
//   ohne Zufall (SIM-01).
//
// HARTE GRENZEN (CR-01/CR-11, im Test erzwungen):
//   * 1 bis 8 Code-Zeilen, jede hoechstens 38 Zeichen,
//   * genau 4 Optionen, `richtig` in 0..3,
//   * Erklaerung nicht leer, Fehlschluss je falscher Option,
//   * ID eindeutig.

import 'dart:math' as math;

/// Die Sprache eines Raetsels (CR-01).
enum RaetselSprache {
  python,
  javascript,
  dart,
  git;

  /// TXT-01: Menschlich lesbarer Name fuer die Oberflaeche (kein toString/Enum-Literal).
  String get anzeigeName {
    switch (this) {
      case RaetselSprache.python:
        return 'Python';
      case RaetselSprache.javascript:
        return 'JavaScript';
      case RaetselSprache.dart:
        return 'Dart';
      case RaetselSprache.git:
        return 'Git';
    }
  }
}

/// Das Interaktions- und Aufgabenformat (AUF-01).
enum AufgabenFormat {
  multipleChoice,
  fehlerzeile,
  ordnen,
  luecke,
  wertVerfolgen,
  versionVergleich,
  testAuswahl,
}

/// Der Fragetyp (CR-02).
enum RaetselTyp { ausgabe, fehlerzeile, luecke, wert, git }

/// Ein einzelnes Code-Raetsel / eine Programmieraufgabe.
class CodeRaetsel {
  /// Stabile Kennung (z. B. `CR-001`).
  final String id;

  final RaetselSprache sprache;

  /// 1 (leicht) bis 3 (schwer).
  final int stufe;

  final String thema;
  final RaetselTyp typ;
  final AufgabenFormat format;

  /// Die Code-Zeilen, 1 bis 8, je hoechstens 38 Zeichen.
  final List<String> code;

  /// Die Frage auf Deutsch.
  final String frage;

  /// Antwort-Optionen (A bis D bei multipleChoice, sonst formatspezifisch).
  final List<String> optionen;

  /// Index der richtigen Antwort.
  final int richtig;

  /// Die Erklaerung der richtigen Antwort.
  final String erklaerung;

  /// Je falscher Option der Fehlschluss (Options-Index -> Text).
  final Map<int, String> fehlschluss;

  /// Optionaler Glossar-Verweis (Begriff aus `glossar.dart`).
  final String? glossar;

  /// Herkunft der Aufgabe (z. B. Story-Titel, PR-Name).
  final String? herkunft;

  /// Wirkung der Aufgabe im Projekt (z. B. "Bug verhindert").
  final String? wirkung;

  /// AUF-02: 1-basierte Zeilennummer des Fehlers (0 = kein Fehler).
  final int? fehlerZeile;

  /// AUF-03: Zeilen zum Ordnen und ihre korrekte Reihenfolge.
  final List<String>? ungeordneteZeilen;
  final List<int>? richtigeReihenfolge;

  /// AUF-04: Bausteine und gültige Lösungen für Lücken.
  final List<String>? bausteine;
  final List<List<String>>? gueltigeLoesungen;
  final bool Function(List<String>)? loesungsRegel;

  /// AUF-05: Variablen-Tracing (Zielvariable, Zielzeile, Schritt-Historie).
  final String? zielVariable;
  final int? zielZeile;
  final List<Map<String, dynamic>>? spuren;

  /// AUF-06: Code-Version B, bessere Version (0=A, 1=B), Kriterien.
  final List<String>? codeB;
  final int? bessereVersion;
  final List<String>? kriterien;
  final int? richtigesKriterium;

  /// AUF-07: Testfälle und Index des fehlschlagenden Tests.
  final List<String>? testFaelle;
  final int? fehlschlagenderTest;

  /// TR-04: Subtiler konzeptioneller Hinweis (Stufe 1).
  final String? hinweis1;

  /// TR-04: Konkreter Code-Hinweis (Stufe 2).
  final String? hinweis2;

  const CodeRaetsel({
    required this.id,
    required this.sprache,
    required this.stufe,
    required this.thema,
    required this.typ,
    required this.code,
    required this.frage,
    this.optionen = const [],
    this.richtig = 0,
    required this.erklaerung,
    this.fehlschluss = const {},
    this.glossar,
    this.format = AufgabenFormat.multipleChoice,
    this.herkunft,
    this.wirkung,
    this.fehlerZeile,
    this.ungeordneteZeilen,
    this.richtigeReihenfolge,
    this.bausteine,
    this.gueltigeLoesungen,
    this.loesungsRegel,
    this.zielVariable,
    this.zielZeile,
    this.spuren,
    this.codeB,
    this.bessereVersion,
    this.kriterien,
    this.richtigesKriterium,
    this.testFaelle,
    this.fehlschlagenderTest,
    this.hinweis1,
    this.hinweis2,
  });

  /// TR-04: Liefert den Stufe-1-Hinweis (subtiler Denkanstoß).
  String get hinweisStufe1 {
    if (hinweis1 != null && hinweis1!.trim().isNotEmpty) {
      return hinweis1!;
    }
    final normThema = thema.toLowerCase();
    if (normThema.contains('schleife') || normThema.contains('loop')) {
      return 'Achte auf die Start- und Endgrenzen der Schleife sowie die Zählvariable.';
    }
    if (normThema.contains('bedingung') || normThema.contains('if')) {
      return 'Prüfe sorgfältig, welcher Vergleich zutrifft und welcher Zweig ausgeführt wird.';
    }
    if (normThema.contains('listen') ||
        normThema.contains('indiz') ||
        normThema.contains('array')) {
      return 'Denke an die nullbasierte Indizierung: Der erste Eintrag liegt bei Index 0.';
    }
    if (normThema.contains('funktion')) {
      return 'Achte darauf, welche Parameter übergeben und was per return zurückgegeben wird.';
    }
    if (normThema.contains('git')) {
      return 'Überlege, von welchem Branch die Aktion startet und wie der Git-Flow-Standard lautet.';
    }
    if (normThema.contains('fehler') || typ == RaetselTyp.fehlerzeile) {
      return 'Suche nach Syntaxfehlern, falschen Zuweisungen oder ungültigen Typoperationen.';
    }
    if (normThema.contains('variabl') || normThema.contains('string')) {
      return 'Beachte den Datentyp der Variablen und wie Operatoren auf diesen Typ wirken.';
    }
    return 'Lies den Code Zeile für Zeile und prüfe die Auswertungsreihenfolge.';
  }

  /// TR-04: Liefert den Stufe-2-Hinweis (konkreter Code-Tipp).
  String get hinweisStufe2 {
    if (hinweis2 != null && hinweis2!.trim().isNotEmpty) {
      return hinweis2!;
    }
    if (format == AufgabenFormat.fehlerzeile || typ == RaetselTyp.fehlerzeile) {
      final z = effektiveFehlerZeile;
      if (z > 0 && z <= code.length) {
        return 'Schau dir Zeile $z genauer an: "${code[z - 1].trim()}".';
      }
      return 'Prüfe, ob der Code tatsächlich fehlerfrei ist oder eine Zeile eine Ausnahme wirft.';
    }
    if (format == AufgabenFormat.testAuswahl && fehlschlagenderTest != null) {
      return 'Achte auf Randfälle und Grenzwerte bei der Funktionslogik.';
    }
    if (format == AufgabenFormat.ordnen) {
      return 'Beginne mit der Definition oder Zuweisung und beende mit der Ausgabe.';
    }
    if (format == AufgabenFormat.luecke) {
      return 'Überlege, welcher Baustein syntaktisch und logisch exakt in die Lücke passt.';
    }
    if (format == AufgabenFormat.wertVerfolgen && zielVariable != null) {
      return 'Konzentriere dich auf die Zuweisungen an "$zielVariable" bis zur Zielzeile.';
    }
    if (format == AufgabenFormat.versionVergleich) {
      return 'Achte auf Best Practices wie Guard Clauses, Null-Safety oder idiomatische Syntax.';
    }
    if (erklaerung.isNotEmpty) {
      final parts = erklaerung.split('.');
      if (parts.isNotEmpty && parts.first.trim().isNotEmpty) {
        return '${parts.first.trim()}.';
      }
    }
    return 'Vergleiche die Optionen genau mit dem Rückgabewert des Codebeispiels.';
  }

  bool istRichtig(int gewaehlt) => gewaehlt == richtig;

  String get richtigeOption =>
      richtig >= 0 && richtig < optionen.length ? optionen[richtig] : '';

  /// AUF-02: 1-basierte Fehlerzeile (0 = kein Fehler).
  int get effektiveFehlerZeile {
    if (fehlerZeile != null) return fehlerZeile!;
    if (richtig >= 0 && richtig < optionen.length) {
      final opt = optionen[richtig];
      if (opt.toLowerCase().contains('kein')) return 0;
      final match = RegExp(r'\d+').firstMatch(opt);
      if (match != null) return int.parse(match.group(0)!);
    }
    return richtig == 0 ? 0 : richtig + 1;
  }

  /// AUF-01: Liefert das effektive Aufgaben-Format für die Anzeige.
  AufgabenFormat get effektivesFormat {
    if (format != AufgabenFormat.multipleChoice) return format;
    if (typ == RaetselTyp.fehlerzeile) return AufgabenFormat.fehlerzeile;
    if (ungeordneteZeilen != null) return AufgabenFormat.ordnen;
    if (typ == RaetselTyp.luecke && bausteine != null) {
      return AufgabenFormat.luecke;
    }
    if (typ == RaetselTyp.wert && (zielVariable != null || spuren != null)) {
      return AufgabenFormat.wertVerfolgen;
    }
    if (codeB != null) return AufgabenFormat.versionVergleich;
    if (testFaelle != null) return AufgabenFormat.testAuswahl;
    return format;
  }

  /// VER-02: Liefert eine Kopie mit deterministisch gemischten Antworten.
  CodeRaetsel gemischt({required String seed, required int zielPosition}) {
    if (format != AufgabenFormat.multipleChoice || optionen.length != 4) {
      return this;
    }
    final rnd = math.Random(_fnv('$seed#$id'));
    final idx = [0, 1, 2, 3];
    for (var i = idx.length - 1; i > 0; i--) {
      final j = rnd.nextInt(i + 1);
      final t = idx[i];
      idx[i] = idx[j];
      idx[j] = t;
    }
    final ziel = ((zielPosition % 4) + 4) % 4;
    final von = idx.indexOf(richtig);
    final t = idx[ziel];
    idx[ziel] = idx[von];
    idx[von] = t;
    final neueOptionen = [for (final i in idx) optionen[i]];
    final neuerFehlschluss = <int, String>{};
    fehlschluss.forEach((alt, text) {
      neuerFehlschluss[idx.indexOf(alt)] = text;
    });
    return CodeRaetsel(
      id: id,
      sprache: sprache,
      stufe: stufe,
      thema: thema,
      typ: typ,
      format: format,
      code: code,
      frage: frage,
      optionen: neueOptionen,
      richtig: idx.indexOf(richtig),
      erklaerung: erklaerung,
      fehlschluss: neuerFehlschluss,
      glossar: glossar,
      herkunft: herkunft,
      wirkung: wirkung,
      fehlerZeile: fehlerZeile,
      ungeordneteZeilen: ungeordneteZeilen,
      richtigeReihenfolge: richtigeReihenfolge,
      bausteine: bausteine,
      gueltigeLoesungen: gueltigeLoesungen,
      loesungsRegel: loesungsRegel,
      zielVariable: zielVariable,
      zielZeile: zielZeile,
      spuren: spuren,
      codeB: codeB,
      bessereVersion: bessereVersion,
      kriterien: kriterien,
      richtigesKriterium: richtigesKriterium,
      testFaelle: testFaelle,
      fehlschlagenderTest: fehlschlagenderTest,
      hinweis1: hinweis1,
      hinweis2: hinweis2,
    );
  }

  static int _fnv(String s) {
    var h = 0x811c9dc5;
    for (final c in s.codeUnits) {
      h = (h ^ c) * 0x01000193 & 0xffffffff;
    }
    return h;
  }

  /// SP-01: Prüft, ob dieses Rätsel zum Thema einer Story passt.
  bool passtZuThema(String gesuchtesThema) {
    final normGesucht = gesuchtesThema.trim().toLowerCase();
    final normThema = thema.trim().toLowerCase();

    if (normThema == normGesucht) return true;
    if (normThema.contains(normGesucht) || normGesucht.contains(normThema)) {
      return true;
    }

    if ((normGesucht == 'listen' || normGesucht == 'listen und indizes') &&
        (normThema.contains('listen') ||
            normThema.contains('array') ||
            normThema.contains('index') ||
            normThema.contains('indizes') ||
            normThema.contains('dictionar') ||
            normThema.contains('objekt'))) {
      return true;
    }
    if (normGesucht == 'bedingungen' &&
        (normThema.contains('bedingung') ||
            normThema.contains('if') ||
            normThema.contains('vergleich') ||
            normThema.contains('logik') ||
            normThema.contains('rabatt') ||
            normThema.contains('grenzwert') ||
            normThema.contains('equality'))) {
      return true;
    }
    if (normGesucht == 'schleifen' &&
        (normThema.contains('schleife') ||
            normThema.contains('loop') ||
            normThema.contains('for') ||
            normThema.contains('while') ||
            normThema.contains('rekursion'))) {
      return true;
    }
    if (normGesucht == 'funktionen' &&
        (normThema.contains('funktion') ||
            normThema.contains('method') ||
            normThema.contains('aufruf') ||
            normThema.contains('return') ||
            normThema.contains('scope') ||
            normThema.contains('closure') ||
            normThema.contains('async') ||
            normThema.contains('promise') ||
            normThema.contains('kontextmanager'))) {
      return true;
    }
    if (normGesucht == 'git flow' &&
        (normThema.contains('git') || sprache == RaetselSprache.git)) {
      return true;
    }
    if (normGesucht == 'variablen' &&
        (normThema.contains('variabl') ||
            normThema.contains('wert') ||
            normThema.contains('string') ||
            normThema.contains('referenz') ||
            normThema.contains('division') ||
            normThema.contains('typumwandlung') ||
            normThema.contains('immutability') ||
            normThema.contains('const') ||
            normThema.contains('null-safety'))) {
      return true;
    }
    if (normGesucht == 'fehler und tests' ||
        normGesucht == 'fehler' ||
        normGesucht == 'tests' ||
        normGesucht == 'fehlersuche') {
      if (typ == RaetselTyp.fehlerzeile ||
          format == AufgabenFormat.fehlerzeile ||
          format == AufgabenFormat.testAuswahl ||
          normThema.contains('fehler') ||
          normThema.contains('test') ||
          normThema.contains('exception') ||
          normThema.contains('null-safety')) {
        return true;
      }
    }
    return false;
  }

  /// SP-01: Erzeugt eine Kopie des Rätsels, die an die Story gebunden ist.
  /// Titel und Frage nennen die Story; Herkunft wird gesetzt.
  CodeRaetsel mitStory({
    required String storyTitel,
    String? storyThema,
  }) {
    final neueFrage =
        frage.startsWith('Story „') ? frage : 'Story „$storyTitel“: $frage';
    return CodeRaetsel(
      id: id,
      sprache: sprache,
      stufe: stufe,
      thema: storyThema ?? thema,
      typ: typ,
      format: format,
      code: code,
      frage: neueFrage,
      optionen: optionen,
      richtig: richtig,
      erklaerung: erklaerung,
      fehlschluss: fehlschluss,
      glossar: glossar,
      herkunft: storyTitel,
      wirkung: wirkung ?? 'Qualität + · Verhindert Bug',
      fehlerZeile: fehlerZeile,
      ungeordneteZeilen: ungeordneteZeilen,
      richtigeReihenfolge: richtigeReihenfolge,
      bausteine: bausteine,
      gueltigeLoesungen: gueltigeLoesungen,
      loesungsRegel: loesungsRegel,
      zielVariable: zielVariable,
      zielZeile: zielZeile,
      spuren: spuren,
      codeB: codeB,
      bessereVersion: bessereVersion,
      kriterien: kriterien,
      richtigesKriterium: richtigesKriterium,
      testFaelle: testFaelle,
      fehlschlagenderTest: fehlschlagenderTest,
      hinweis1: hinweis1,
      hinweis2: hinweis2,
    );
  }

  /// AUF-04: Liefert die Anzahl der Lücken (1 bis 2).
  int get anzahlLuecken {
    if (gueltigeLoesungen != null && gueltigeLoesungen!.isNotEmpty) {
      return gueltigeLoesungen!.first.length;
    }
    var count = 0;
    for (final zeile in code) {
      count += RegExp(r'___+').allMatches(zeile).length;
    }
    return count > 0 ? (count > 2 ? 2 : count) : 1;
  }

  /// AUF-04: Prüft, ob die Liste der gesetzten Bausteine eine gültige Lösung ist.
  bool istGueltigeLueckenLoesung(List<String> gesetzte) {
    if (loesungsRegel != null) {
      return loesungsRegel!(gesetzte);
    }
    if (gueltigeLoesungen != null && gueltigeLoesungen!.isNotEmpty) {
      for (final variante in gueltigeLoesungen!) {
        if (variante.length == gesetzte.length) {
          var match = true;
          for (var i = 0; i < variante.length; i++) {
            if (variante[i].trim() != gesetzte[i].trim()) {
              match = false;
              break;
            }
          }
          if (match) return true;
        }
      }
      return false;
    }
    if (optionen.isNotEmpty && richtig >= 0 && richtig < optionen.length) {
      return gesetzte.length == 1 &&
          gesetzte.first.trim() == optionen[richtig].trim();
    }
    return false;
  }

  /// AUF-03: Factory für eine Ordnen-Aufgabe (gemischte Zeilen ordnen).
  factory CodeRaetsel.ordnen({
    required String id,
    required RaetselSprache sprache,
    required int stufe,
    required String thema,
    required String frage,
    required List<String> ungeordneteZeilen,
    required List<int> richtigeReihenfolge,
    required String erklaerung,
    String? glossar,
    String? herkunft,
    String? wirkung,
    String? hinweis1,
    String? hinweis2,
  }) {
    final zielZeilen = [
      for (final idx in richtigeReihenfolge) ungeordneteZeilen[idx]
    ];
    return CodeRaetsel(
      id: id,
      sprache: sprache,
      stufe: stufe,
      thema: thema,
      typ: RaetselTyp.ausgabe,
      format: AufgabenFormat.ordnen,
      code: zielZeilen,
      frage: frage,
      optionen: const [],
      richtig: 1,
      erklaerung: erklaerung,
      fehlschluss: const {},
      glossar: glossar,
      herkunft: herkunft,
      wirkung: wirkung,
      ungeordneteZeilen: ungeordneteZeilen,
      richtigeReihenfolge: richtigeReihenfolge,
      hinweis1: hinweis1,
      hinweis2: hinweis2,
    );
  }

  /// AUF-04: Factory für ein Lücken-Rätsel mit Bausteinen.
  factory CodeRaetsel.luecke({
    required String id,
    required RaetselSprache sprache,
    required int stufe,
    required String thema,
    required List<String> code,
    required String frage,
    required List<String> bausteine,
    List<List<String>>? gueltigeLoesungen,
    bool Function(List<String>)? loesungsRegel,
    required String erklaerung,
    String? glossar,
    String? herkunft,
    String? wirkung,
    String? hinweis1,
    String? hinweis2,
  }) {
    return CodeRaetsel(
      id: id,
      sprache: sprache,
      stufe: stufe,
      thema: thema,
      typ: RaetselTyp.luecke,
      format: AufgabenFormat.luecke,
      code: code,
      frage: frage,
      optionen: bausteine,
      richtig: 0,
      erklaerung: erklaerung,
      fehlschluss: const {},
      glossar: glossar,
      herkunft: herkunft,
      wirkung: wirkung,
      bausteine: bausteine,
      gueltigeLoesungen: gueltigeLoesungen,
      loesungsRegel: loesungsRegel,
      hinweis1: hinweis1,
      hinweis2: hinweis2,
    );
  }

  /// AUF-05: Factory für Variablen-Tracing (Werte Schritt für Schritt verfolgen).
  factory CodeRaetsel.wertVerfolgen({
    required String id,
    required RaetselSprache sprache,
    required int stufe,
    required String thema,
    required List<String> code,
    required String frage,
    required String zielVariable,
    required int zielZeile,
    required List<String> optionen,
    required int richtig,
    required List<Map<String, dynamic>> spuren,
    required String erklaerung,
    Map<int, String> fehlschluss = const {},
    String? glossar,
    String? herkunft,
    String? wirkung,
    String? hinweis1,
    String? hinweis2,
  }) {
    return CodeRaetsel(
      id: id,
      sprache: sprache,
      stufe: stufe,
      thema: thema,
      typ: RaetselTyp.wert,
      format: AufgabenFormat.wertVerfolgen,
      code: code,
      frage: frage,
      optionen: optionen,
      richtig: richtig,
      erklaerung: erklaerung,
      fehlschluss: fehlschluss,
      glossar: glossar,
      herkunft: herkunft,
      wirkung: wirkung,
      zielVariable: zielVariable,
      zielZeile: zielZeile,
      spuren: spuren,
      hinweis1: hinweis1,
      hinweis2: hinweis2,
    );
  }

  /// AUF-06: Factory für Versionen-Vergleich (Welche Version würdest du mergen?).
  factory CodeRaetsel.versionVergleich({
    required String id,
    required RaetselSprache sprache,
    required int stufe,
    required String thema,
    required List<String> codeA,
    required List<String> codeB,
    required String frage,
    required int bessereVersion,
    required List<String> kriterien,
    required int richtigesKriterium,
    required String erklaerung,
    String? glossar,
    String? herkunft,
    String? wirkung,
    String? hinweis1,
    String? hinweis2,
  }) {
    return CodeRaetsel(
      id: id,
      sprache: sprache,
      stufe: stufe,
      thema: thema,
      typ: RaetselTyp.ausgabe,
      format: AufgabenFormat.versionVergleich,
      code: codeA,
      codeB: codeB,
      frage: frage,
      optionen: kriterien,
      richtig: richtigesKriterium,
      bessereVersion: bessereVersion,
      kriterien: kriterien,
      richtigesKriterium: richtigesKriterium,
      erklaerung: erklaerung,
      fehlschluss: const {},
      glossar: glossar,
      herkunft: herkunft,
      wirkung: wirkung,
      hinweis1: hinweis1,
      hinweis2: hinweis2,
    );
  }

  /// AUF-07: Factory für Test-Auswahl (Welcher Test findet den Fehler?).
  factory CodeRaetsel.testAuswahl({
    required String id,
    required RaetselSprache sprache,
    required int stufe,
    required String thema,
    required List<String> code,
    required String frage,
    required List<String> testFaelle,
    required int fehlschlagenderTest,
    required String erklaerung,
    Map<int, String> fehlschluss = const {},
    String? glossar,
    String? herkunft,
    String? wirkung,
    String? hinweis1,
    String? hinweis2,
  }) {
    return CodeRaetsel(
      id: id,
      sprache: sprache,
      stufe: stufe,
      thema: thema,
      typ: RaetselTyp.ausgabe,
      format: AufgabenFormat.testAuswahl,
      code: code,
      frage: frage,
      optionen: testFaelle,
      richtig: fehlschlagenderTest,
      testFaelle: testFaelle,
      fehlschlagenderTest: fehlschlagenderTest,
      erklaerung: erklaerung,
      fehlschluss: fehlschluss,
      glossar: glossar,
      herkunft: herkunft,
      wirkung: wirkung,
      hinweis1: hinweis1,
      hinweis2: hinweis2,
    );
  }

  /// CR-01: Die harten Grenzen — eine Verletzung macht das Raetsel ungueltig.
  bool get istGueltig {
    if (code.isEmpty || code.length > 8) return false;
    if (code.any((z) => z.length > 38)) return false;
    if (erklaerung.trim().isEmpty) return false;
    if (format == AufgabenFormat.multipleChoice) {
      if (optionen.length != 4) return false;
      if (richtig < 0 || richtig >= 4) return false;
      for (var i = 0; i < 4; i++) {
        if (i == richtig) continue;
        if ((fehlschluss[i] ?? '').trim().isEmpty) return false;
      }
    }
    if (format == AufgabenFormat.ordnen) {
      if (ungeordneteZeilen == null ||
          ungeordneteZeilen!.length < 3 ||
          ungeordneteZeilen!.length > 6) {
        return false;
      }
      if (richtigeReihenfolge == null ||
          richtigeReihenfolge!.length != ungeordneteZeilen!.length) {
        return false;
      }
    }
    if (format == AufgabenFormat.luecke) {
      if (bausteine == null || bausteine!.isEmpty) return false;
      if (anzahlLuecken < 1 || anzahlLuecken > 2) return false;
      if (gueltigeLoesungen == null && loesungsRegel == null) return false;
    }
    if (format == AufgabenFormat.wertVerfolgen) {
      if (zielVariable == null || zielVariable!.trim().isEmpty) return false;
      if (zielZeile == null || zielZeile! < 1 || zielZeile! > code.length) {
        return false;
      }
      if (optionen.length < 2) return false;
      if (richtig < 0 || richtig >= optionen.length) return false;
    }
    if (format == AufgabenFormat.versionVergleich) {
      if (codeB == null || codeB!.isEmpty || codeB!.length > 8) return false;
      if (codeB!.any((z) => z.length > 38)) return false;
      if (bessereVersion == null ||
          (bessereVersion != 0 && bessereVersion != 1)) {
        return false;
      }
      if (kriterien == null || kriterien!.length < 2) return false;
      if (richtigesKriterium == null ||
          richtigesKriterium! < 0 ||
          richtigesKriterium! >= kriterien!.length) {
        return false;
      }
    }
    if (format == AufgabenFormat.testAuswahl) {
      if (testFaelle == null ||
          testFaelle!.length < 3 ||
          testFaelle!.length > 4) {
        return false;
      }
      if (fehlschlagenderTest == null ||
          fehlschlagenderTest! < 0 ||
          fehlschlagenderTest! >= testFaelle!.length) {
        return false;
      }
    }
    return true;
  }
}
