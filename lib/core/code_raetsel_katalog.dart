// CR-03/CR-08: Der Startkatalog der Code-Raetsel — 60 Raetsel, 20 je Stufe.
//
// REINE DATEN, kein Zufall. Die Auswahl (CR-08) erfolgt deterministisch aus
// Seed und Spieltag ueber [CodeRaetselKatalog.waehle]; beantwortete IDs stehen
// im Spielstand, damit ein Raetsel erst wiederkommt, wenn die Stufe erschoepft
// ist. Falsche Antworten sind typische Denkfehler (Off-by-one, Ganzzahl statt
// Kommazahl, Referenz statt Kopie), keine offensichtlichen Fueller.

import 'backlog.dart';
import 'code_raetsel.dart';
import 'git_flow.dart';

part 'code_raetsel_katalog_teil_formate_a.dart';
part 'code_raetsel_katalog_teil_formate_b.dart';

/// Ein kompakter Helfer: baut ein [CodeRaetsel] mit genau 4 Optionen und
/// Fehlschluessen fuer die drei falschen Antworten.
CodeRaetsel _r(
  String id,
  RaetselSprache sprache,
  int stufe,
  String thema,
  RaetselTyp typ,
  List<String> code,
  String frage,
  List<String> optionen,
  int richtig,
  String erklaerung,
  List<String> fehlschluesse, {
  String? glossar,
}) {
  final fs = <int, String>{};
  var idx = 0;
  for (var i = 0; i < 4; i++) {
    if (i != richtig) fs[i] = fehlschluesse[idx++];
  }
  return CodeRaetsel(
    id: id,
    sprache: sprache,
    stufe: stufe,
    thema: thema,
    typ: typ,
    code: code,
    frage: frage,
    optionen: optionen,
    richtig: richtig,
    erklaerung: erklaerung,
    fehlschluss: fs,
    glossar: glossar,
  );
}

/// CR-03: Die 60 Start-Raetsel, ausgewogen ueber fuenf Typen und vier Sprachen.
abstract final class CodeRaetselKatalog {
  static final List<CodeRaetsel> alle = [
    // ---- Stufe 1 (20) -----------------------------------------------------
    _r(
        'CR-001',
        RaetselSprache.python,
        1,
        'Variablen',
        RaetselTyp.ausgabe,
        [
          'x = 5',
          'y = 3',
          'print(x + y)',
        ],
        'Was gibt der Code aus?',
        ['8', '53', '15', '2'],
        0,
        'Plus addiert zwei Zahlen: 5 + 3 = 8.',
        [
          '53 ist die TEXT-Verkettung — die gibt es bei Zahlen nicht.',
          '15 wäre 5 * 3, nicht 5 + 3.',
          '2 wäre 5 - 3.',
        ]),
    _r(
        'CR-002',
        RaetselSprache.python,
        3,
        'Listen und Indizes',
        RaetselTyp.ausgabe,
        [
          'preise = [10, 20, 30]',
          'summe = 0',
          'for i in range(1, len(preise)):',
          '    summe += preise[i]',
          'print(summe)',
        ],
        'Was gibt der Code aus?',
        ['60', '50', '30', 'IndexError'],
        1,
        'range(1, …) beginnt bei Index 1 — der erste Preis (10) fällt weg.',
        [
          '60 wäre die Summe ab Index 0.',
          '30 wäre nur der letzte Wert; += addiert aber auf.',
          'IndexError entsteht nicht: range endet vor len(preise).',
        ]),
    _r(
        'CR-003',
        RaetselSprache.dart,
        1,
        'Bedingungen',
        RaetselTyp.ausgabe,
        [
          'var x = 10;',
          'if (x > 5) {',
          '  print("groß");',
          '} else {',
          '  print("klein");',
          '}',
        ],
        'Was gibt der Code aus?',
        ['groß', 'klein', 'nichts', 'Fehler'],
        0,
        '10 ist größer als 5, also greift der if-Zweig.',
        [
          'klein wäre der else-Zweig — der greift nur bei x <= 5.',
          'Etwas wird immer ausgegeben.',
          'Der Code ist syntaktisch korrekt.',
        ]),
    _r(
        'CR-004',
        RaetselSprache.javascript,
        1,
        'Strings',
        RaetselTyp.ausgabe,
        [
          'const a = "Hallo";',
          'const b = "Welt";',
          'console.log(a + " " + b);',
        ],
        'Was gibt der Code aus?',
        ['Hallo Welt', 'HalloWelt', '"Hallo" "Welt"', 'Hallo\nWelt'],
        0,
        'Plus verbindet Strings; der Zwischenraum ergibt "Hallo Welt".',
        [
          'HalloWelt fehlt das Leerzeichen.',
          'Die Anführungszeichen sind nur Begrenzer, keine Ausgabe.',
          'Ein Zeilenumbruch entsteht nur durch \\n.',
        ]),
    _r(
        'CR-005',
        RaetselSprache.python,
        1,
        'Schleifen',
        RaetselTyp.luecke,
        [
          'for i in ???:',
          '    print(i)',
        ],
        'Was gehört in Zeile 1, damit "0 1 2" ausgegeben wird?',
        ['range(3)', 'range(1, 4)', 'range(4)', 'range(3, 1)'],
        0,
        'range(3) liefert 0, 1, 2.',
        [
          'range(1, 4) liefert 1, 2, 3.',
          'range(4) liefert 0, 1, 2, 3.',
          'range(3, 1) ist leer (Start > Ende).',
        ]),
    _r(
        'CR-006',
        RaetselSprache.dart,
        1,
        'Ganzzahl-Division',
        RaetselTyp.wert,
        [
          'int a = 7;',
          'int b = 2;',
          'print(a ~/ b);',
        ],
        'Welchen Wert gibt a ~/ b?',
        ['3', '3.5', '4', '7'],
        0,
        '~/ ist die Ganzzahl-Division: 7 ~/ 2 = 3 (Rest fällt weg).',
        [
          '3.5 wäre / (normale Division).',
          '4 wäre Rundung auf; ~/ rundet aber ab.',
          '7 ist die Ausgangszahl, nicht das Ergebnis.',
        ]),
    _r(
        'CR-007',
        RaetselSprache.git,
        2,
        'Git Flow',
        RaetselTyp.git,
        [
          'git checkout develop',
          'git merge --no-ff feature/login',
        ],
        'Was bewirkt dieser Befehl?',
        [
          'Merge von feature/login nach develop mit Merge-Commit',
          'Merge von develop nach feature/login',
          'Löschen von feature/login',
          'Wechsel auf main',
        ],
        0,
        'git merge fügt den angegebenen Zweig in den aktuellen (develop) ein.',
        [
          'Die Richtung ist umgekehrt: develop bleibt aktuell.',
          'git merge löscht nichts.',
          'checkout develop wechselt auf develop, nicht main.',
        ],
        glossar: 'Merge'),
    _r(
        'CR-008',
        RaetselSprache.python,
        1,
        'Variablen',
        RaetselTyp.wert,
        [
          'a = 4',
          'b = 2',
          'print(a * b)',
        ],
        'Welchen Wert gibt a * b?',
        ['8', '6', '16', '2'],
        0,
        'Multiplikation: 4 * 2 = 8.',
        [
          '6 wäre 4 + 2.',
          '16 wäre 4 hoch 2.',
          '2 wäre 4 / 2.',
        ]),
    _r(
        'CR-009',
        RaetselSprache.javascript,
        1,
        'null/undefined',
        RaetselTyp.ausgabe,
        [
          'let x;',
          'console.log(x);',
        ],
        'Was wird ausgegeben?',
        ['undefined', 'null', '0', 'Fehler'],
        0,
        'Eine deklarierte, aber nicht zugewiesene Variable ist undefined.',
        [
          'null ist ein bewusster Wert, nicht der Default.',
          '0 ist eine Zahl, kein fehlender Wert.',
          'Der Code ist korrekt.',
        ]),
    _r(
        'CR-010',
        RaetselSprache.dart,
        1,
        'Funktionen',
        RaetselTyp.wert,
        [
          'int verdopple(int x) {',
          '  return x * 2;',
          '}',
          'print(verdopple(4));',
        ],
        'Welchen Wert gibt verdopple(4)?',
        ['8', '4', '16', '2'],
        0,
        'verdopple(4) rechnet 4 * 2 = 8.',
        [
          '4 ist der Eingabewert.',
          '16 wäre 4 * 4.',
          '2 wäre 4 / 2.',
        ]),
    _r(
        'CR-011',
        RaetselSprache.python,
        2,
        'Operator-Vorrang',
        RaetselTyp.wert,
        [
          'print(2 + 3 * 4)',
        ],
        'Welchen Wert gibt der Ausdruck?',
        ['14', '20', '10', '24'],
        0,
        'Punkt vor Strich: 3 * 4 = 12, dann 2 + 12 = 14.',
        [
          '20 wäre (2 + 3) * 4.',
          '10 wäre 2 * (3 + 2).',
          '24 wäre 2 * 3 * 4.',
        ]),
    _r(
        'CR-012',
        RaetselSprache.git,
        1,
        'Git Flow',
        RaetselTyp.git,
        [
          'git tag v1.0.0',
        ],
        'Was tut dieser Befehl?',
        [
          'Setzt eine Markierung v1.0.0 auf den aktuellen Commit',
          'Erstellt einen Branch v1.0.0',
          'Löscht den Commit v1.0.0',
          'Merge nach main',
        ],
        0,
        'Ein Tag benennt einen festen Stand, typisch auf main nach dem Release.',
        [
          'Ein Branch entsteht mit git branch.',
          'Ein Tag löscht nichts.',
          'Mergen macht git merge.',
        ],
        glossar: 'Release'),
    _r(
        'CR-013',
        RaetselSprache.dart,
        1,
        'Listen und Indizes',
        RaetselTyp.wert,
        [
          'var zahlen = [1, 2, 3];',
          'print(zahlen[1]);',
        ],
        'Welchen Wert liefert zahlen[1]?',
        ['2', '1', '3', '0'],
        0,
        'Indizes zählen ab 0: zahlen[1] ist das zweite Element (2).',
        [
          '1 ist zahlen[0].',
          '3 ist zahlen[2].',
          '0 ist kein Element dieser Liste.',
        ]),
    _r(
        'CR-014',
        RaetselSprache.javascript,
        2,
        'Schleifen',
        RaetselTyp.wert,
        [
          'let sum = 0;',
          'for (let i = 0; i < 4; i++) {',
          '  sum += i;',
          '}',
          'console.log(sum);',
        ],
        'Welchen Wert gibt der Code aus?',
        ['6', '10', '4', '0'],
        0,
        '0 + 1 + 2 + 3 = 6.',
        [
          '10 wäre 0+1+2+3+4 (Off-by-one).',
          '4 ist die Anzahl der Durchläufe.',
          '0 wäre, wenn sum nie erhöht würde.',
        ]),
    _r(
        'CR-015',
        RaetselSprache.python,
        2,
        'Bedingungen',
        RaetselTyp.luecke,
        [
          'x = 5',
          'if x ??? 5:',
          '    print("ja")',
          'else:',
          '    print("nein")',
        ],
        'Was gehört in Zeile 2, damit "ja" ausgegeben wird?',
        ['==', '=', '!=', '>'],
        0,
        '== vergleicht zwei Werte; = ist eine Zuweisung.',
        [
          '= weist zu und ist hier ein Syntaxfehler.',
          '!= wäre "ungleich" — x ist aber 5.',
          '> wäre "größer" — 5 ist nicht größer als 5.',
        ]),
    _r(
        'CR-016',
        RaetselSprache.git,
        1,
        'Git Flow',
        RaetselTyp.git,
        [
          'git checkout -b feature/login',
        ],
        'Was tut dieser Befehl?',
        [
          'Erstellt und wechselt auf den Zweig feature/login',
          'Wechselt nur auf feature/login',
          'Löscht feature/login',
          'Mergt feature/login nach main',
        ],
        0,
        '-b legt den Zweig an und checkout wechselt sofort darauf.',
        [
          'Ohne -b würde nur gewechselt.',
          'checkout löscht nicht.',
          'Mergen macht git merge.',
        ]),
    _r(
        'CR-017',
        RaetselSprache.dart,
        1,
        'Strings',
        RaetselTyp.fehlerzeile,
        [
          'var s = "abc";',
          'print(s.length);',
        ],
        'In welcher Zeile steckt der Fehler?',
        ['kein Fehler', 'Zeile 1', 'Zeile 2', 'beide'],
        0,
        'Der Code ist korrekt: length liefert 3.',
        [
          'Zeile 1 deklariert sauber.',
          'Zeile 2 ist ein gültiger Zugriff.',
          'Nichts ist falsch.',
        ]),
    _r(
        'CR-018',
        RaetselSprache.python,
        2,
        'Variablen',
        RaetselTyp.fehlerzeile,
        [
          'x = 5',
          'y = "3"',
          'print(x + y)',
        ],
        'In welcher Zeile steckt der Fehler?',
        ['Zeile 3', 'Zeile 1', 'Zeile 2', 'kein Fehler'],
        0,
        'int + str ist in Python ein TypeError.',
        [
          'Zeile 1 ist korrekt.',
          'Zeile 2 ist eine gültige String-Zuweisung.',
          'Doch: Zahl und Text lassen sich nicht addieren.',
        ]),
    _r(
        'CR-019',
        RaetselSprache.javascript,
        2,
        'Operator-Vorrang',
        RaetselTyp.wert,
        [
          'console.log(10 % 3);',
        ],
        'Welchen Wert gibt der Modulo-Operator?',
        ['1', '3', '3.33', '0'],
        0,
        '10 geteilt durch 3 ist 3 Rest 1.',
        [
          '3 ist der Ganzzahl-Quotient, nicht der Rest.',
          '3.33 ist das Ergebnis der normalen Division.',
          '0 wäre ohne Rest.',
        ]),
    _r(
        'CR-020',
        RaetselSprache.git,
        1,
        'Git Flow',
        RaetselTyp.git,
        [
          'git clone https://example.com/repo.git',
        ],
        'Was tut dieser Befehl?',
        [
          'Kopiert das Repo auf den lokalen Rechner',
          'Hochladen der lokalen Änderungen',
          'Erstellt ein neues Repo',
          'Löscht das Remote-Repo',
        ],
        0,
        'clone holt eine vollständige Kopie des Repositories.',
        [
          'Hochladen macht git push.',
          'Neu anlegen macht git init.',
          'clone löscht nichts.',
        ]),

    // ---- Stufe 2 (20) -----------------------------------------------------
    _r(
        'CR-021',
        RaetselSprache.python,
        3,
        'Schleifen',
        RaetselTyp.luecke,
        [
          'summe = 0',
          'for i in range(1, ???):',
          '    summe += i',
          'print(summe)',
        ],
        'Was gehört in Zeile 2, damit der Code 15 ausgibt?',
        ['6', '5', '7', '4'],
        0,
        'range(1, 6) liefert 1 bis 5, Summe 15.',
        [
          '5 ergibt 1..4 = 10.',
          '7 ergibt 1..6 = 21.',
          '4 ergibt 1..3 = 6.',
        ]),
    _r(
        'CR-022',
        RaetselSprache.dart,
        3,
        'Referenz und Kopie',
        RaetselTyp.ausgabe,
        [
          'var a = [1, 2, 3];',
          'var b = a;',
          'b.add(4);',
          'print(a);',
        ],
        'Was gibt der Code aus?',
        ['[1, 2, 3, 4]', '[1, 2, 3]', '[4]', '[1, 2, 3, 4, 4]'],
        0,
        'b zeigt auf dieselbe Liste wie a — b.add(4) ändert auch a.',
        [
          '[1, 2, 3] wäre bei einer echten Kopie.',
          '[4] wäre eine neue Liste.',
          'Nur EIN Element (4) wird angehängt.',
        ]),
    _r(
        'CR-023',
        RaetselSprache.javascript,
        3,
        'Funktionen',
        RaetselTyp.fehlerzeile,
        [
          'function add(a, b) {',
          '  a + b',
          '}',
          'console.log(add(2, 3));',
        ],
        'In welcher Zeile steckt der Fehler?',
        ['Zeile 2', 'Zeile 1', 'Zeile 3', 'Zeile 4'],
        0,
        'Ohne return gibt die Funktion undefined zurück.',
        [
          'Zeile 1 deklariert sauber.',
          'Zeile 3 schließt die Funktion korrekt.',
          'Zeile 4 ruft add korrekt auf.',
        ]),
    _r(
        'CR-024',
        RaetselSprache.python,
        1,
        'Strings',
        RaetselTyp.wert,
        [
          's = "hallo"',
          'print(s.upper())',
        ],
        'Welchen Wert liefert s.upper()?',
        ['HALLO', 'hallo', 'Hallo', 'HALLO!'],
        0,
        'upper() wandelt alle Buchstaben in Großbuchstaben.',
        [
          'hallo wäre die Eingabe.',
          'Hallo kapitalisiert nur den ersten.',
          'Ein Ausrufezeichen wird nicht angehängt.',
        ]),
    _r(
        'CR-025',
        RaetselSprache.git,
        3,
        'Git Flow',
        RaetselTyp.luecke,
        [
          'git checkout main',
          '# ???',
          'git tag v1.0.1',
        ],
        'Welcher Befehl gehört in Zeile 2, damit der Hotfix nach Git Flow auf main landet?',
        [
          'git merge --no-ff hotfix/1.0.1',
          'git merge --no-ff develop',
          'git checkout -b hotfix/1.0.1',
          'git push --force',
        ],
        0,
        'Der Hotfix wird mit Merge-Commit auf main gebracht, danach getaggt.',
        [
          'develop enthält unfertige Features; nach main kommen nur release/* und hotfix/*.',
          'checkout -b legt den Zweig neu an, statt zu mergen.',
          'push --force überschreibt main auf dem Server, der Hotfix ist nicht gemergt.',
        ],
        glossar: 'Hotfix'),
    _r(
        'CR-026',
        RaetselSprache.dart,
        3,
        'Listen und Indizes',
        RaetselTyp.fehlerzeile,
        [
          'var a = [1, 2, 3];',
          'for (int i = 0; i <= a.length; i++) {',
          '  print(a[i]);',
          '}',
        ],
        'In welcher Zeile steckt der Fehler?',
        ['Zeile 2', 'Zeile 1', 'Zeile 3', 'kein Fehler'],
        0,
        'i <= a.length läuft bis Index 3 — bei einer 3er-Liste ein IndexError.',
        [
          'Zeile 1 ist korrekt deklariert.',
          'Zeile 3 greift nur zu; der Fehler ist die Schleifenbedingung.',
          'Doch: der letzte Durchlauf geht über das Ende hinaus.',
        ]),
    _r(
        'CR-027',
        RaetselSprache.python,
        2,
        'Bedingungen',
        RaetselTyp.ausgabe,
        [
          'x = 7',
          'if x % 2 == 0:',
          '    print("gerade")',
          'else:',
          '    print("ungerade")',
        ],
        'Was wird ausgegeben?',
        ['ungerade', 'gerade', 'nichts', '7'],
        0,
        '7 % 2 = 1, also ungerade.',
        [
          'gerade wäre bei x % 2 == 0.',
          'Immer ein Zweig wird ausgegeben.',
          '7 ist der Wert, nicht die Ausgabe.',
        ]),
    _r(
        'CR-028',
        RaetselSprache.javascript,
        2,
        'Ganzzahl-Division',
        RaetselTyp.wert,
        [
          'console.log(5 / 2);',
        ],
        'Welchen Wert gibt der Code aus?',
        ['2.5', '2', '3', '2.0'],
        0,
        'In JavaScript ist / die echte Division: 5 / 2 = 2.5.',
        [
          '2 wäre eine Ganzzahl-Division.',
          '3 wäre Rundung auf.',
          '2.0 ist derselbe Wert wie 2, aber nicht das Ergebnis.',
        ]),
    _r(
        'CR-029',
        RaetselSprache.git,
        2,
        'Git Flow',
        RaetselTyp.git,
        [
          'git flow release start 1.0',
        ],
        'Was passiert bei Git Flow damit?',
        [
          'Feature-Freeze: der release/1.0-Zweig zweigt von develop ab',
          'Merge nach main',
          'Löschen von develop',
          'Hotfix starten',
        ],
        0,
        'Ein Release-Branch friert Features ein und stabilisiert das Release.',
        [
          'Mergen nach main macht release finish.',
          'develop bleibt bestehen.',
          'Ein Hotfix setzt auf main auf, nicht auf develop.',
        ],
        glossar: 'Release'),
    _r(
        'CR-030',
        RaetselSprache.dart,
        3,
        'null/None',
        RaetselTyp.fehlerzeile,
        [
          'String? name;',
          'print(name.length);',
        ],
        'In welcher Zeile steckt der Fehler?',
        ['Zeile 2', 'Zeile 1', 'beide', 'kein Fehler'],
        0,
        'name ist null — name.length wirft eine Null-Exception.',
        [
          'Die Deklaration ist korrekt.',
          'Nur der Zugriff ist das Problem.',
          'Doch: null hat keine length.',
        ]),
    _r(
        'CR-031',
        RaetselSprache.python,
        2,
        'Listen und Indizes',
        RaetselTyp.wert,
        [
          'a = [1, 2, 3, 4]',
          'print(a[-1])',
        ],
        'Welchen Wert liefert a[-1]?',
        ['4', '1', '0', 'Fehler'],
        0,
        'Negative Indizes zählen vom Ende: -1 ist das letzte Element.',
        [
          '1 ist a[0].',
          '0 ist kein Element.',
          'Der Code ist korrekt.',
        ]),
    _r(
        'CR-032',
        RaetselSprache.javascript,
        2,
        'Bedingungen',
        RaetselTyp.luecke,
        [
          'let x = 0;',
          'if (???) {',
          '  console.log("wahr");',
          '} else {',
          '  console.log("falsch");',
          '}',
        ],
        'Was gehört in Zeile 2, damit "falsch" ausgegeben wird?',
        ['x', '!x', 'x === 0', 'x = 0'],
        0,
        '0 ist in JavaScript falsy — if (x) ist unwahr und führt in den else-Zweig ("falsch").',
        [
          '!x negiert 0 zu true, führt also in den if-Zweig ("wahr").',
          'x === 0 ist wahr, führt also in den if-Zweig ("wahr").',
          'x = 0 weist 0 zu; eine Zuweisung ist kein gewünschter Vergleich.',
        ]),
    _r(
        'CR-033',
        RaetselSprache.git,
        2,
        'Git Flow',
        RaetselTyp.git,
        [
          'git flow hotfix start 1.0.1',
        ],
        'Wovon zweigt der Hotfix ab?',
        ['main (letzter Tag)', 'develop', 'release/1.0', 'feature/login'],
        0,
        'Ein Hotfix setzt auf den letzten Stand von main auf.',
        [
          'develop enthält unfertige Features.',
          'Ein Hotfix auf release/* ist die Ausnahme, nicht der Start.',
          'feature/* mündet nie direkt in main.',
        ],
        glossar: 'Hotfix'),
    _r(
        'CR-034',
        RaetselSprache.dart,
        2,
        'Strings',
        RaetselTyp.luecke,
        [
          'var s = "a,b,c";',
          'print(s.split(???).length);',
        ],
        'Was gehört in Zeile 2, damit der Code 3 ausgibt?',
        ['","', '" "', '""', '";"'],
        0,
        'split(",") trennt an jedem Komma: drei Teile.',
        [
          '" " findet kein Leerzeichen -> 1 Teil.',
          '"" teilt in Einzelzeichen -> 5 Teile.',
          'falsches Zeichen -> 1 Teil.',
        ]),
    _r(
        'CR-035',
        RaetselSprache.python,
        2,
        'Funktionen',
        RaetselTyp.ausgabe,
        [
          'def f(x):',
          '    return x + 1',
          'print(f(f(1)))',
        ],
        'Was gibt der Code aus?',
        ['3', '2', '1', '4'],
        0,
        'f(1) = 2, dann f(2) = 3.',
        [
          '2 wäre nur f(1).',
          '1 ist die Eingabe.',
          '4 wäre f(f(f(1))).',
        ]),
    _r(
        'CR-036',
        RaetselSprache.javascript,
        3,
        'Referenz und Kopie',
        RaetselTyp.ausgabe,
        [
          'let a = [1, 2];',
          'let b = [...a];',
          'b.push(3);',
          'console.log(a.length);',
        ],
        'Was gibt der Code aus?',
        ['2', '3', '1', '4'],
        0,
        '[...a] erstellt eine Kopie — b.push(3) ändert a nicht.',
        [
          '3 wäre, wenn b dieselbe Referenz wäre.',
          '1 wäre eine leere Kopie.',
          '4 ist kein Wert hier.',
        ]),
    _r(
        'CR-037',
        RaetselSprache.git,
        2,
        'Git Flow',
        RaetselTyp.git,
        [
          'git merge --no-ff feature/export',
        ],
        'Wann entsteht ein eigener Merge-Commit?',
        [
          'Immer, weil --no-ff den Merge-Commit erzwingt',
          'Nur wenn es Konflikte gibt',
          'Nie',
          'Nur auf main',
        ],
        0,
        '--no-ff (no fast-forward) erzeugt immer einen sichtbaren Merge-Commit.',
        [
          'Konflikte sind unabhängig davon.',
          'Ohne --no-ff kann Git fast-forwarden.',
          'Die Option wirkt auf jedem Zweig.',
        ],
        glossar: 'Merge'),
    _r(
        'CR-038',
        RaetselSprache.python,
        1,
        'Ganzzahl-Division',
        RaetselTyp.wert,
        [
          'print(7 // 2)',
        ],
        'Welchen Wert liefert 7 // 2?',
        ['3', '3.5', '4', '3.0'],
        0,
        '// ist die Ganzzahl-Division: 7 // 2 = 3.',
        [
          '3.5 wäre / (normale Division).',
          '4 wäre Rundung auf.',
          '3.0 wäre float, aber // liefert int.',
        ]),
    _r(
        'CR-039',
        RaetselSprache.dart,
        2,
        'Schleifen',
        RaetselTyp.wert,
        [
          'int sum = 0;',
          'for (var i = 0; i < 5; i += 2) {',
          '  sum += i;',
          '}',
          'print(sum);',
        ],
        'Welchen Wert gibt der Code aus?',
        ['6', '10', '4', '8'],
        0,
        '0 + 2 + 4 = 6.',
        [
          '10 wäre 0+1+2+3+4.',
          '4 wäre nur 0+4.',
          '8 wäre 2+6.',
        ]),
    _r(
        'CR-040',
        RaetselSprache.javascript,
        3,
        'Strings',
        RaetselTyp.fehlerzeile,
        [
          'let s = "hallo";',
          'console.log(s.charAt(5));',
        ],
        'In welcher Zeile steckt der Fehler?',
        ['Zeile 2', 'Zeile 1', 'kein Fehler', 'beide'],
        0,
        'Index 5 ist außerhalb von "hallo" (Indizes 0..4).',
        [
          'Zeile 1 deklariert sauber.',
          'Doch: der Index ist außerhalb des Strings.',
          'Nur eine Zeile ist falsch.',
        ]),

    // ---- Stufe 3 (20) -----------------------------------------------------
    _r(
        'CR-041',
        RaetselSprache.python,
        3,
        'Referenz und Kopie',
        RaetselTyp.ausgabe,
        [
          'a = [1, 2]',
          'b = a',
          'b.append(3)',
          'print(a)',
        ],
        'Was gibt der Code aus?',
        ['[1, 2, 3]', '[1, 2]', '[3]', '[1, 2, 3, 3]'],
        0,
        'b ist dieselbe Liste wie a — append ändert beide.',
        [
          '[1, 2] wäre eine Kopie.',
          '[3] wäre eine neue Liste.',
          'Nur EIN Element (3) wird angehängt.',
        ]),
    _r(
        'CR-042',
        RaetselSprache.dart,
        3,
        'Operator-Vorrang',
        RaetselTyp.wert,
        [
          'print(2 + 3 * 4 - 6 ~/ 2);',
        ],
        'Welchen Wert gibt der Ausdruck?',
        ['11', '8', '14', '10'],
        0,
        '3*4=12, 6~/2=3: 2+12-3 = 11.',
        [
          '8 wäre bei falscher Klammerung.',
          '14 wäre ohne die Division.',
          '10 wäre ohne das +2.',
        ]),
    _r(
        'CR-043',
        RaetselSprache.javascript,
        3,
        'Schleifen',
        RaetselTyp.ausgabe,
        [
          'for (let i = 0; i < 3; i++) {',
          '  if (i == 1) continue;',
          '  console.log(i);',
          '}',
        ],
        'Was wird ausgegeben?',
        ['0 2', '0 1 2', '1', '0 2 3'],
        0,
        'continue überspringt den Durchlauf i == 1.',
        [
          '0 1 2 wäre ohne continue.',
          '1 würde genau übersprungen.',
          '3 ist nie im Bereich.',
        ]),
    _r(
        'CR-044',
        RaetselSprache.python,
        3,
        'Listen und Indizes',
        RaetselTyp.fehlerzeile,
        [
          'a = [1, 2, 3]',
          'for i in range(len(a) + 1):',
          '    print(a[i])',
        ],
        'In welcher Zeile steckt der Fehler?',
        ['Zeile 2', 'Zeile 1', 'Zeile 3', 'kein Fehler'],
        0,
        'range(len(a) + 1) läuft bis Index 3 — IndexError bei a[3].',
        [
          'Zeile 1 ist korrekt.',
          'Zeile 3 greift nur zu; die Bedingung ist falsch.',
          'Doch: der letzte Durchlauf geht über das Ende.',
        ]),
    _r(
        'CR-045',
        RaetselSprache.git,
        3,
        'Git Flow',
        RaetselTyp.git,
        [
          'git flow release finish 1.0',
          'git push origin --tags',
        ],
        'Was bewirkt release finish?',
        [
          'Merge nach main mit Tag, Rück-Merge nach develop',
          'Löschen von main',
          'Merge nach develop ohne Tag',
          'Hotfix auf main',
        ],
        0,
        'release finish schließt ab: main bekommt den Tag, develop den Rück-Merge.',
        [
          'main bleibt erhalten.',
          'Der Tag gehört zum Abschluss.',
          'Ein Hotfix ist ein anderer Ablauf.',
        ],
        glossar: 'Release'),
    _r(
        'CR-046',
        RaetselSprache.dart,
        2,
        'Bedingungen',
        RaetselTyp.ausgabe,
        [
          'int x = 5;',
          'print(x > 3 ? "hoch" : "tief");',
        ],
        'Was gibt der Code aus?',
        ['hoch', 'tief', 'nichts', 'Fehler'],
        0,
        'Der Ternär-Operator wertet die Bedingung aus: 5 > 3 ist wahr.',
        [
          'tief wäre bei x <= 3.',
          'Immer ein Zweig wird ausgegeben.',
          'Der Code ist korrekt.',
        ]),
    _r(
        'CR-047',
        RaetselSprache.python,
        1,
        'Strings',
        RaetselTyp.wert,
        [
          's = "abcde"',
          'print(len(s))',
        ],
        'Welchen Wert liefert len(s)?',
        ['5', '4', '6', 'abcde'],
        0,
        'Der String hat fünf Zeichen.',
        [
          '4 wäre die Länge von "abcd".',
          '6 wäre ein Zeichen mehr.',
          'abcde ist der Inhalt, nicht die Länge.',
        ]),
    _r(
        'CR-048',
        RaetselSprache.javascript,
        1,
        'Funktionen',
        RaetselTyp.ausgabe,
        [
          'const f = (x) => x * 2;',
          'console.log(f(3));',
        ],
        'Was gibt der Code aus?',
        ['6', '3', '32', 'undefined'],
        0,
        'Die Pfeilfunktion verdoppelt: 3 * 2 = 6.',
        [
          '3 ist die Eingabe.',
          '32 wäre String-Verkettung.',
          'undefined entsteht, wenn nichts zurückgegeben wird.',
        ]),
    _r(
        'CR-049',
        RaetselSprache.git,
        3,
        'Git Flow',
        RaetselTyp.luecke,
        [
          'git flow hotfix start 1.0.1',
          '# ...',
          'git flow hotfix ??? 1.0.1',
        ],
        'Welches Wort gehört in Zeile 3, um den Hotfix abzuschließen?',
        ['finish', 'start', 'merge', 'delete'],
        0,
        'hotfix finish schließt den Hotfix ab und mergt nach main + develop.',
        [
          'start legt einen neuen Hotfix an.',
          'merge ist kein git-flow-Unterbefehl.',
          'delete löscht den Zweig, schließt aber nicht ab.',
        ],
        glossar: 'Hotfix'),
    _r(
        'CR-050',
        RaetselSprache.dart,
        3,
        'null/None',
        RaetselTyp.wert,
        [
          'String? s = null;',
          'print(s ?? "leer");',
        ],
        'Welchen Wert gibt der Code aus?',
        ['leer', 'null', 's', 'Fehler'],
        0,
        '?? liefert den Ersatzwert, wenn s null ist.',
        [
          'null ist der Wert, aber ?? ersetzt ihn.',
          's ist die Variable, nicht der Wert.',
          'Der Code ist korrekt.',
        ]),
    ..._basisAufgabenRest,
  ];

  /// Die Raetsel einer Stufe (1..3).
  static List<CodeRaetsel> jeStufe(int stufe) =>
      alle.where((r) => r.stufe == stufe).toList();

  /// FIX-03: Prueft, ob in der gegebenen [stufe] bereits alle vorhandenen
  /// Themen mindestens einmal beantwortet wurden.
  static bool alleThemenGesehen({
    required int stufe,
    required Set<String> beantwortet,
  }) {
    final stufenRaetsel = jeStufe(stufe);
    if (stufenRaetsel.isEmpty) return true;
    final alleThemen = stufenRaetsel.map((r) => r.thema).toSet();
    final geseheneThemen = stufenRaetsel
        .where((r) => beantwortet.contains(r.id))
        .map((r) => r.thema)
        .toSet();
    return geseheneThemen.containsAll(alleThemen);
  }

  /// CR-08 / FIX-02 / FIX-03: Waehlt deterministisch ein Raetsel der Stufe aus
  /// Seed, Spieltag und bereits beantworteten IDs. Beantwortete Raetsel werden
  /// uebersprungen; innerhalb einer Stufe werden zuerst alle Themen gezeigt,
  /// bevor sich Themen wiederholen. Ist die Stufe erschoepft, weicht die
  /// Auswahl auf andere Stufen aus. Sind alle Raetsel beantwortet, liefert
  /// sie null (SIM-01).
  static CodeRaetsel? waehle({
    required int stufe,
    required String seed,
    required int tag,
    Set<String> beantwortet = const {},
  }) {
    var kandidaten =
        jeStufe(stufe).where((r) => !beantwortet.contains(r.id)).toList();
    if (kandidaten.isEmpty) {
      kandidaten = alle.where((r) => !beantwortet.contains(r.id)).toList();
    }
    if (kandidaten.isEmpty) return null;

    // FIX-03: Bevorzuge Themen der Stufe, die bisher noch nicht gesehen wurden
    final stufeDerKandidaten = kandidaten.first.stufe;
    final geseheneThemen = jeStufe(stufeDerKandidaten)
        .where((r) => beantwortet.contains(r.id))
        .map((r) => r.thema)
        .toSet();
    final ungesehene =
        kandidaten.where((r) => !geseheneThemen.contains(r.thema)).toList();

    final pool = ungesehene.isNotEmpty ? ungesehene : kandidaten;
    final h = _fnv('$seed#$tag#$stufe');
    return pool[h % pool.length];
  }

  /// AUF-08: Wählt eine Git-Aufgabe basierend auf der aktuellen Git-Flow-Lage.
  static CodeRaetsel? waehleFuerGitLage(GitFlowGraph graph) =>
      GitFlow.aufgabeAusLage(graph);

  /// SP-01: Wählt deterministisch eine Aufgabe passend zur Story.
  ///
  /// - Aufgaben und Stories tragen Themen-Tags (z. B. Listen, Bedingungen, Git Flow).
  /// - Ein Bug-Ereignis bringt bevorzugt eine „Wo steckt der Fehler?“-Aufgabe (fehlerzeile).
  /// - Ein Hotfix bringt bevorzugt eine Git-Hotfix-Aufgabe.
  /// - Titel und Frage nennen die Story ([CodeRaetsel.mitStory]).
  static CodeRaetsel? waehleFuerStory({
    required String storyTitel,
    String? themenTag,
    bool istBug = false,
    bool istHotfix = false,
    int stufe = 1,
    String seed = 'review',
    int tag = 0,
    Set<String> beantwortet = const {},
  }) {
    // 1. Verfügbare Kandidaten aus dem Gesamtkatalog (INH-02)
    var verfuegbar =
        gesamterKatalog.where((r) => !beantwortet.contains(r.id)).toList();
    if (verfuegbar.isEmpty) {
      verfuegbar = List.of(gesamterKatalog);
    }
    if (verfuegbar.isEmpty) return null;

    final thema = themenTag ?? Anforderung.ermittleThemaTag(storyTitel);

    // 2. Spezialfall Bug-Ereignis -> Bevorzuge fehlerzeile
    List<CodeRaetsel> pool = [];
    if (istBug ||
        storyTitel.toLowerCase().contains('bug') ||
        storyTitel.toLowerCase().contains('fehler')) {
      final fehlerPool = verfuegbar
          .where((r) =>
              r.typ == RaetselTyp.fehlerzeile ||
              r.format == AufgabenFormat.fehlerzeile)
          .toList();
      if (fehlerPool.isNotEmpty) {
        pool = fehlerPool;
      }
    }

    // 3. Spezialfall Hotfix -> Bevorzuge Git-Hotfix-Aufgabe
    if (pool.isEmpty &&
        (istHotfix || storyTitel.toLowerCase().contains('hotfix'))) {
      final hotfixPool = verfuegbar
          .where((r) =>
              (r.sprache == RaetselSprache.git || r.thema == 'Git Flow') &&
              (r.code.any((c) => c.toLowerCase().contains('hotfix')) ||
                  r.frage.toLowerCase().contains('hotfix') ||
                  r.erklaerung.toLowerCase().contains('hotfix') ||
                  (r.glossar?.toLowerCase().contains('hotfix') ?? false)))
          .toList();
      if (hotfixPool.isNotEmpty) {
        pool = hotfixPool;
      } else {
        final gitPool = verfuegbar
            .where(
                (r) => r.sprache == RaetselSprache.git || r.thema == 'Git Flow')
            .toList();
        if (gitPool.isNotEmpty) {
          pool = gitPool;
        }
      }
    }

    // 4. Nach Story-Thema filtern
    if (pool.isEmpty) {
      final themaPool = verfuegbar.where((r) => r.passtZuThema(thema)).toList();
      if (themaPool.isNotEmpty) {
        pool = themaPool;
      }
    }

    // Fallback: Falls nichts passt, ganzer verfügbarer Vorrat
    if (pool.isEmpty) {
      pool = verfuegbar;
    }

    // 5. Stufe berücksichtigen: bevorzuge Kandidaten mit gleicher Stufe
    final stufenTreffer = pool.where((r) => r.stufe == stufe).toList();
    final stufenPool = stufenTreffer.isNotEmpty ? stufenTreffer : pool;

    // FIX-03 / BAL-08: Innerhalb des Pools noch nicht gesehene Themen bevorzugen
    final geseheneThemen = gesamterKatalog
        .where((r) => beantwortet.contains(r.id))
        .map((r) => r.thema)
        .toSet();
    final ungeseheneThemenPool =
        stufenPool.where((r) => !geseheneThemen.contains(r.thema)).toList();
    final auswahlPool =
        ungeseheneThemenPool.isNotEmpty ? ungeseheneThemenPool : stufenPool;

    final h = _fnv('$seed#$tag#$storyTitel#$stufe');
    final gewaehlt = auswahlPool[h % auswahlPool.length];

    // 6. Story-Kontext einbinden (Titel, Frage, Herkunft)
    return gewaehlt.mitStory(
      storyTitel: storyTitel,
      storyThema: thema,
    );
  }

  /// FNV-1a (32 Bit) — derselbe stabile Hash wie der Rest des Kerns.
  static int _fnv(String s) {
    var h = 0x811c9dc5;
    for (final c in s.codeUnits) {
      h = (h ^ c) * 0x01000193 & 0xffffffff;
    }
    return h;
  }

  /// AUF-07: Katalog von mindestens 5 Aufgaben des Formats testAuswahl
  /// ("Welcher Test findet den Fehler?").
  static final List<CodeRaetsel> testAuswahlAufgaben = _testAuswahlAufgaben;

  /// TR-08 / AUF-03: Katalog von Aufgaben des Formats ordnen
  /// ("Zeilen in die richtige Reihenfolge bringen").
  static final List<CodeRaetsel> ordnenAufgaben = _ordnenAufgaben;

  /// TR-08 / AUF-04: Katalog von Aufgaben des Formats luecke
  /// ("Lücke mit Bausteinen füllen").
  static final List<CodeRaetsel> lueckenAufgaben = _lueckenAufgaben;

  /// TR-08 / AUF-05: Katalog von Aufgaben des Formats wertVerfolgen
  /// ("Werte Schritt für Schritt verfolgen").
  static final List<CodeRaetsel> wertVerfolgenAufgaben = _wertVerfolgenAufgaben;

  /// TR-08 / AUF-06: Katalog von Aufgaben des Formats versionVergleich
  /// ("Welche Version würdest du mergen?").
  static final List<CodeRaetsel> versionVergleichAufgaben =
      _versionVergleichAufgaben;

  /// TR-08: Alle erweiterten Aufgaben der neuen interaktiven Formate (75 Aufgaben).
  static final List<CodeRaetsel> alleErweitertenAufgaben = [
    ...testAuswahlAufgaben,
    ...ordnenAufgaben,
    ...lueckenAufgaben,
    ...wertVerfolgenAufgaben,
    ...versionVergleichAufgaben,
  ];

  /// TR-08: Der Gesamtkatalog aus den 60 Core-Rätseln und allen erweiterten Formaten.
  static final List<CodeRaetsel> gesamterKatalog = [
    ...alle,
    ...alleErweitertenAufgaben,
  ];

  /// Findet eine Aufgabe anhand ihrer ID im Gesamtkatalog.
  static CodeRaetsel? findeAufgabe(String id) {
    for (final r in gesamterKatalog) {
      if (r.id == id) return r;
    }
    return null;
  }

  /// Liefert alle einzigartigen Themen aller Aufgaben im Katalog.
  static List<String> get alleThemen =>
      gesamterKatalog.map((r) => r.thema).toSet().toList();
}
