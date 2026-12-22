// ARC-07: Teil 1 der erweiterten Aufgabenformate (testAuswahl, ordnen, luecke).
part of 'code_raetsel_katalog.dart';

final List<CodeRaetsel> _testAuswahlAufgaben = [
  CodeRaetsel.testAuswahl(
    id: 'TST-01',
    sprache: RaetselSprache.python,
    stufe: 1,
    thema: 'Bedingungen & Randwerte',
    code: [
      'def ist_volljaehrig(alter):',
      '    # Volljährig ab 18 Jahren',
      '    return alter > 18',
    ],
    frage: 'Welcher Testfall findet den Randwert-Fehler?',
    testFaelle: [
      'ist_volljaehrig(17) == False',
      'ist_volljaehrig(18) == True',
      'ist_volljaehrig(19) == True',
      'ist_volljaehrig(21) == True',
    ],
    fehlschlagenderTest: 1,
    erklaerung:
        'Bei alter = 18 liefert alter > 18 den Wert False. Richtig wäre alter >= 18.',
    fehlschluss: const {
      0: 'Für 17 liefert die Funktion False, der Test besteht.',
      2: 'Für 19 liefert die Funktion True, der Test besteht.',
      3: 'Für 21 liefert die Funktion True, der Test besteht.',
    },
  ),
  CodeRaetsel.testAuswahl(
    id: 'TST-02',
    sprache: RaetselSprache.python,
    stufe: 2,
    thema: 'Listen & Null-Werte',
    code: [
      'def mittelwert(zahlen):',
      '    if zahlen is None:',
      '        return 0.0',
      '    return sum(zahlen) / len(zahlen)',
    ],
    frage: 'Welcher Testfall bringt die Funktion zum Absturz?',
    testFaelle: [
      'mittelwert([2, 4]) == 3.0',
      'mittelwert([10]) == 10.0',
      'mittelwert([]) == 0.0',
      'mittelwert(None) == 0.0',
    ],
    fehlschlagenderTest: 2,
    erklaerung:
        'Eine leere Liste [] ist nicht None, hat aber len = 0. Das führt zur Division durch 0.',
    fehlschluss: const {
      0: 'Mit [2, 4] ergibt 6 / 2 = 3.0, der Test besteht.',
      1: 'Mit [10] ergibt 10 / 1 = 10.0, der Test besteht.',
      3: 'None wird explizit abgefangen, der Test besteht.',
    },
  ),
  CodeRaetsel.testAuswahl(
    id: 'TST-03',
    sprache: RaetselSprache.python,
    stufe: 2,
    thema: 'Logik & Schaltjahre',
    code: [
      'def ist_schaltjahr(jahr):',
      '    # Alle durch 4 teilbare Jahre',
      '    if jahr % 4 == 0:',
      '        return True',
      '    return False',
    ],
    frage: 'Welcher Testfall deckt die fehlende Jahrhundert-Regel auf?',
    testFaelle: [
      'ist_schaltjahr(2024) == True',
      'ist_schaltjahr(2023) == False',
      'ist_schaltjahr(1900) == False',
      'ist_schaltjahr(2000) == True',
    ],
    fehlschlagenderTest: 2,
    erklaerung:
        'Das Jahr 1900 ist durch 100 teilbar, aber nicht durch 400, daher kein Schaltjahr.',
    fehlschluss: const {
      0: '2024 ist ein Schaltjahr, der Test besteht.',
      1: '2023 ist kein Schaltjahr, der Test besteht.',
      3: '2000 ist durch 400 teilbar und ein Schaltjahr, der Test besteht.',
    },
  ),
  CodeRaetsel.testAuswahl(
    id: 'TST-04',
    sprache: RaetselSprache.dart,
    stufe: 2,
    thema: 'Rabatte & Grenzwerte',
    code: [
      'int rabatt(int betrag) {',
      '  // Ab 100 EUR: 20, ab 50: 10',
      '  if (betrag > 100) return 20;',
      '  if (betrag > 50) return 10;',
      '  return 0;',
      '}',
    ],
    frage: 'Welcher Testfall deckt den Randwert-Fehler bei 100 EUR auf?',
    testFaelle: [
      'rabatt(30) == 0',
      'rabatt(75) == 10',
      'rabatt(100) == 20',
      'rabatt(150) == 20',
    ],
    fehlschlagenderTest: 2,
    erklaerung:
        'Bei genau 100 EUR ist betrag > 100 falsch; es greift fälschlicherweise erst die 10%-Stufe.',
    fehlschluss: const {
      0: 'Bei 30 EUR gibt es 0 Rabatt, der Test besteht.',
      1: 'Bei 75 EUR gibt es 10 Rabatt, der Test besteht.',
      3: 'Bei 150 EUR gibt es 20 Rabatt, der Test besteht.',
    },
  ),
  CodeRaetsel.testAuswahl(
    id: 'TST-05',
    sprache: RaetselSprache.python,
    stufe: 1,
    thema: 'Strings & Klammern',
    code: [
      'def klammern_ok(s):',
      '    # Prüft Klammer-Paare',
      '    c1 = s.count("(")',
      '    c2 = s.count(")")',
      '    return c1 == c2',
    ],
    frage: 'Welcher Testfall deckt auf, dass die Reihenfolge ignoriert wird?',
    testFaelle: [
      'klammern_ok("()") == True',
      'klammern_ok("(())") == True',
      'klammern_ok("(") == False',
      'klammern_ok(")(") == False',
    ],
    fehlschlagenderTest: 3,
    erklaerung:
        'Bei ")(" ist die Anzahl öffnender und schließender Klammern gleich (1 == 1), die Reihenfolge ist aber ungültig.',
    fehlschluss: const {
      0: 'Für "()" sind die Anzahlen gleich und gültig, der Test besteht.',
      1: 'Für "(())" sind die Anzahlen gleich und gültig, der Test besteht.',
      2: 'Für "(" ist 1 != 0, der Test liefert False und besteht.',
    },
  ),
  CodeRaetsel.testAuswahl(
    id: 'TST-06',
    sprache: RaetselSprache.dart,
    stufe: 1,
    thema: 'Bedingungen & Randwerte',
    code: [
      'bool istPositiv(int wert) {',
      '  // Positiv wenn grösser als 0',
      '  return wert >= 0;',
      '}',
    ],
    frage: 'Welcher Testfall findet den Randwert-Fehler bei 0?',
    testFaelle: [
      'istPositiv(1) == true',
      'istPositiv(0) == false',
      'istPositiv(-1) == false',
      'istPositiv(100) == true',
    ],
    fehlschlagenderTest: 1,
    erklaerung:
        '0 ist weder positiv noch negativ. wert >= 0 liefert für 0 fälschlicherweise true.',
    fehlschluss: const {
      0: '1 ist positiv, der Test besteht.',
      2: '-1 ist negativ, der Test besteht.',
      3: '100 ist positiv, der Test besteht.',
    },
  ),
  CodeRaetsel.testAuswahl(
    id: 'TST-07',
    sprache: RaetselSprache.python,
    stufe: 1,
    thema: 'Listen und Indizes',
    code: [
      'def erster_eintrag(liste):',
      '    # Liefert das erste Element',
      '    return liste[1]',
    ],
    frage: 'Welcher Testfall deckt den Off-by-one Indexfehler auf?',
    testFaelle: [
      'erster_eintrag(["A", "B"]) == "A"',
      'erster_eintrag([1, 2]) == 2',
      'erster_eintrag(["x", "y"]) == "y"',
      'erster_eintrag([10, 20]) == 20',
    ],
    fehlschlagenderTest: 0,
    erklaerung:
        'Das erste Element liegt bei Index 0, nicht bei Index 1. ["A", "B"][1] liefert "B".',
    fehlschluss: const {
      1: 'Liefert 2 und passt zur fehlerhaften Funktion.',
      2: 'Liefert "y" und passt zur fehlerhaften Funktion.',
      3: 'Liefert 20 und passt zur fehlerhaften Funktion.',
    },
  ),
  CodeRaetsel.testAuswahl(
    id: 'TST-08',
    sprache: RaetselSprache.javascript,
    stufe: 1,
    thema: 'Strings',
    code: [
      'function istLeer(text) {',
      '  return text.length === 1;',
      '}',
    ],
    frage: 'Welcher Testfall deckt den Längen-Vergleichsfehler auf?',
    testFaelle: [
      'istLeer("ab") === false',
      'istLeer("") === true',
      'istLeer("abc") === false',
      'istLeer("hallo") === false',
    ],
    fehlschlagenderTest: 1,
    erklaerung:
        'Ein leerer String "" hat length 0. Die Funktion prüft fälschlicherweise auf length === 1.',
    fehlschluss: const {
      0: '"ab" hat Länge 2, der Test besteht.',
      2: '"abc" hat Länge 3, der Test besteht.',
      3: '"hallo" hat Länge 5, der Test besteht.',
    },
  ),
  CodeRaetsel.testAuswahl(
    id: 'TST-09',
    sprache: RaetselSprache.dart,
    stufe: 2,
    thema: 'Listen & Null-Werte',
    code: [
      'int summe(List<int>? werte) {',
      '  if (werte == null) return 0;',
      '  return werte.reduce((a, b) => a+b);',
      '}',
    ],
    frage:
        'Welcher Testfall bringt die Funktion durch leere Liste zum Absturz?',
    testFaelle: [
      'summe([1, 2]) == 3',
      'summe([]) == 0',
      'summe(null) == 0',
      'summe([5]) == 5',
    ],
    fehlschlagenderTest: 1,
    erklaerung:
        'reduce() auf einer leeren Iterable wirft einen StateError ("No element").',
    fehlschluss: const {
      0: '[1, 2] summiert sauber zu 3.',
      2: 'null wird durch die Guard-Clause abgefangen.',
      3: 'Ein einzelnes Element liefert 5 ohne Fehler.',
    },
  ),
  CodeRaetsel.testAuswahl(
    id: 'TST-10',
    sprache: RaetselSprache.python,
    stufe: 2,
    thema: 'Bedingungen & Randwerte',
    code: [
      'def ticketpreis(alter):',
      '    # Kinder unter 6 kostenlos',
      '    if alter <= 6:',
      '        return 0',
      '    return 10',
    ],
    frage: 'Welcher Testfall findet den Fehler bei genau 6 Jahren?',
    testFaelle: [
      'ticketpreis(4) == 0',
      'ticketpreis(6) == 10',
      'ticketpreis(7) == 10',
      'ticketpreis(12) == 10',
    ],
    fehlschlagenderTest: 1,
    erklaerung:
        'Kinder unter 6 bedeutet alter < 6. Bei alter == 6 wird fälschlicherweise 0 zurückgegeben.',
    fehlschluss: const {
      0: 'Alter 4 ist unter 6 und zahlt 0, der Test besteht.',
      2: 'Alter 7 zahlt 10, der Test besteht.',
      3: 'Alter 12 zahlt 10, der Test besteht.',
    },
  ),
  CodeRaetsel.testAuswahl(
    id: 'TST-11',
    sprache: RaetselSprache.python,
    stufe: 3,
    thema: 'Schleifen & Rekursion',
    code: [
      'def fakultaet(n):',
      '    # n! rekursiv berechnen',
      '    if n == 1:',
      '        return 1',
      '    return n * fakultaet(n - 1)',
    ],
    frage:
        'Welcher Testfall führt zu einem RecursionError durch fehlenden Basisfall?',
    testFaelle: [
      'fakultaet(3) == 6',
      'fakultaet(1) == 1',
      'fakultaet(0) == 1',
      'fakultaet(4) == 24',
    ],
    fehlschlagenderTest: 2,
    erklaerung:
        '0! ist mathematisch 1. Da n == 1 nie erreicht wird, läuft fakultaet(0) in eine Endlosrekursion.',
    fehlschluss: const {
      0: 'fakultaet(3) terminiert bei 1 und liefert 6.',
      1: 'fakultaet(1) trifft den Basisfall und liefert 1.',
      3: 'fakultaet(4) terminiert bei 1 und liefert 24.',
    },
  ),
  CodeRaetsel.testAuswahl(
    id: 'TST-12',
    sprache: RaetselSprache.dart,
    stufe: 3,
    thema: 'Fehlersuche & Randwerte',
    code: [
      'int findeIndex(List<int> a, int x) {',
      '  int l = 0, r = a.length - 1;',
      '  while (l < r) {',
      '    int m = (l + r) ~/ 2;',
      '    if (a[m] == x) return m;',
      '    if (a[m] < x) l = m+1; else r = m;',
      '  } return -1;',
      '}',
    ],
    frage: 'Welcher Testfall findet das Element am rechten Rand nicht?',
    testFaelle: [
      'findeIndex([1, 3, 5], 1) == 0',
      'findeIndex([1, 3, 5], 3) == 1',
      'findeIndex([1, 3, 5], 5) == 2',
      'findeIndex([1, 3, 5], 2) == -1',
    ],
    fehlschlagenderTest: 2,
    erklaerung:
        'Weil while (l < r) statt while (l <= r) genutzt wird, wird das letzte verbleibende Element bei l == r nicht geprüft.',
    fehlschluss: const {
      0: 'Element 1 wird im ersten Durchlauf gefunden.',
      1: 'Element 3 ist die Mitte und wird direkt gefunden.',
      3: 'Element 2 ist nicht in der Liste, -1 wird zurückgegeben.',
    },
  ),
  CodeRaetsel.testAuswahl(
    id: 'TST-13',
    sprache: RaetselSprache.javascript,
    stufe: 3,
    thema: 'Typumwandlung & Logik',
    code: [
      'function summiere(a, b) {',
      '  return a + b;',
      '}',
    ],
    frage: 'Welcher Testfall deckt die implizite String-Konkatenation auf?',
    testFaelle: [
      'summiere(2, 3) === 5',
      'summiere(10, -2) === 8',
      'summiere("10", 20) === 30',
      'summiere(0, 0) === 0',
    ],
    fehlschlagenderTest: 2,
    erklaerung:
        'Wenn ein Summand ein String ist, konkateniert der +-Operator in JavaScript zu "1020" statt 30.',
    fehlschluss: const {
      0: 'Zwei Zahlen addieren zu 5, der Test besteht.',
      1: 'Zwei Zahlen addieren zu 8, der Test besteht.',
      3: '0 + 0 ergibt 0, der Test besteht.',
    },
  ),
  CodeRaetsel.testAuswahl(
    id: 'TST-14',
    sprache: RaetselSprache.python,
    stufe: 3,
    thema: 'Listen und Indizes',
    code: [
      'def entferne_alle(liste, wert):',
      '    for x in liste:',
      '        if x == wert:',
      '            liste.remove(x)',
      '    return liste',
    ],
    frage: 'Welcher Testfall deckt das Überspringen benachbarter Elemente auf?',
    testFaelle: [
      'entferne_alle([1, 2, 3], 2) == [1, 3]',
      'entferne_alle([2, 2, 3], 2) == [3]',
      'entferne_alle([1, 3], 2) == [1, 3]',
      'entferne_alle([], 2) == []',
    ],
    fehlschlagenderTest: 1,
    erklaerung:
        'Das Modifizieren einer Liste während der Iteration verschiebt Indizes. Bei [2, 2, 3] wird die zweite 2 übersprungen -> [2, 3].',
    fehlschluss: const {
      0: 'Bei isolierten Elementen wird 2 korrekt gelöscht.',
      2: 'Wenn der Wert nicht vorkommt, bleibt die Liste unverändert.',
      3: 'Bei leerer Liste passiert nichts.',
    },
  ),
  CodeRaetsel.testAuswahl(
    id: 'TST-15',
    sprache: RaetselSprache.dart,
    stufe: 3,
    thema: 'Asynchronität & Null-Safety',
    code: [
      'int parser(String input) {',
      '  return int.parse(input);',
      '}',
    ],
    frage:
        'Welcher Testfall führt zu einem unkontrollierten Absturz (FormatException)?',
    testFaelle: [
      'parser("42") == 42',
      'parser("-7") == -7',
      'parser("0") == 0',
      'parser("42x") == 42',
    ],
    fehlschlagenderTest: 3,
    erklaerung:
        'int.parse("42x") wirft eine FormatException. Richtig wäre int.tryParse() mit Fallback.',
    fehlschluss: const {
      0: '"42" parst sauber zu 42.',
      1: '"-7" parst sauber zu -7.',
      2: '"0" parst sauber zu 0.',
    },
  ),
];

final List<CodeRaetsel> _ordnenAufgaben = [
  CodeRaetsel.ordnen(
    id: 'ORD-01',
    sprache: RaetselSprache.python,
    stufe: 1,
    thema: 'Schleifen',
    frage:
        'Bringe die Zeilen in die richtige Reihenfolge für die Summe 1 bis 3:',
    ungeordneteZeilen: [
      'print(summe)',
      'summe = 0',
      '    summe += i',
      'for i in range(1, 4):',
    ],
    richtigeReihenfolge: [1, 3, 2, 0],
    erklaerung:
        'Zuerst die Summe initialisieren (summe = 0), dann die Schleife beginnen, darin akkumulieren und am Ende ausgeben.',
  ),
  CodeRaetsel.ordnen(
    id: 'ORD-02',
    sprache: RaetselSprache.dart,
    stufe: 1,
    thema: 'Funktionen',
    frage: 'Bringe die Funktionsdefinition in die richtige Reihenfolge:',
    ungeordneteZeilen: [
      '  return erg;',
      'int quadrat(int n) {',
      '}',
      '  final erg = n * n;',
    ],
    richtigeReihenfolge: [1, 3, 0, 2],
    erklaerung:
        'Funktionskopf zuerst, dann die Berechnung des Quadrats, die Rückgabe per return und zuletzt die schließende Klammer.',
  ),
  CodeRaetsel.ordnen(
    id: 'ORD-03',
    sprache: RaetselSprache.git,
    stufe: 2,
    thema: 'Git Flow',
    frage:
        'Bringe den Feature-Branch-Workflow (Start auf develop) in die richtige Reihenfolge:',
    ungeordneteZeilen: [
      'git merge --no-ff feature/auth',
      'git checkout develop',
      'git commit -m "Auth fertig"',
      'git checkout -b feature/auth',
    ],
    richtigeReihenfolge: [3, 2, 1, 0],
    erklaerung:
        'Feature-Branch anlegen, dort committen, zurück zu develop wechseln und erst dann mit --no-ff mergen.',
    glossar: 'Merge',
  ),
  CodeRaetsel.ordnen(
    id: 'ORD-04',
    sprache: RaetselSprache.javascript,
    stufe: 2,
    thema: 'Listen und Indizes',
    frage: 'Bringe die Array-Transformation in die richtige Reihenfolge:',
    ungeordneteZeilen: [
      'console.log(doppelt);',
      'const doppelt = arr.map(',
      '  (x) => x * 2);',
      'const arr = [1, 2];',
    ],
    richtigeReihenfolge: [3, 1, 2, 0],
    erklaerung:
        'Zuerst das Array deklarieren, dann per .map transformieren und das Resultat in der Konsole ausgeben.',
  ),
  CodeRaetsel.ordnen(
    id: 'ORD-05',
    sprache: RaetselSprache.python,
    stufe: 2,
    thema: 'Fehlersuche',
    frage: 'Ordne die Guard-Clause zur Vermeidung von Division durch Null:',
    ungeordneteZeilen: [
      '    return a / b',
      '    if b == 0:',
      'def teile(a, b):',
      '        return None',
    ],
    richtigeReihenfolge: [2, 1, 3, 0],
    erklaerung:
        'Die Guard-Clause if b == 0 fängt den ungültigen Teiler früh ab, bevor a / b zu einem ZeroDivisionError führen kann.',
  ),
  CodeRaetsel.ordnen(
    id: 'ORD-06',
    sprache: RaetselSprache.python,
    stufe: 1,
    thema: 'Variablen & Strings',
    frage: 'Bringe die Zeilen in die logische Reihenfolge:',
    ungeordneteZeilen: [
      'print(gruss)',
      'name = "Welt"',
      'gruss = f"Hallo {name}"',
      'print("Start")',
    ],
    richtigeReihenfolge: [3, 1, 2, 0],
    erklaerung:
        'Zuerst "Start" ausgeben, dann name belegen, gruss zusammenbauen und ausgeben.',
  ),
  CodeRaetsel.ordnen(
    id: 'ORD-07',
    sprache: RaetselSprache.dart,
    stufe: 1,
    thema: 'Bedingungen',
    frage: 'Bringe die bedingte Verzweigung in die richtige Reihenfolge:',
    ungeordneteZeilen: [
      '  print("Zutritt");',
      'int alter = 20;',
      'if (alter >= 18) {',
      '}',
    ],
    richtigeReihenfolge: [1, 2, 0, 3],
    erklaerung:
        'Variable deklarieren, if-Bedingung öffnen, print-Befehl im Rumpf und Block mit geschweifter Klammer schließen.',
  ),
  CodeRaetsel.ordnen(
    id: 'ORD-08',
    sprache: RaetselSprache.git,
    stufe: 1,
    thema: 'Git Flow',
    frage:
        'Bringe die Befehle zur Initialisierung eines Repositories in Reihe:',
    ungeordneteZeilen: [
      'git commit -m "Init"',
      'git init',
      'git add .',
      'git status',
    ],
    richtigeReihenfolge: [1, 2, 3, 0],
    erklaerung:
        'Erst git init, dann Dateien stagen (git add .), Status prüfen und committen.',
    glossar: 'Commit',
  ),
  CodeRaetsel.ordnen(
    id: 'ORD-09',
    sprache: RaetselSprache.python,
    stufe: 2,
    thema: 'Listen und Indizes',
    frage: 'Bringe die Listenoperationen in die richtige Reihenfolge:',
    ungeordneteZeilen: [
      'print(quadrate)',
      'zahlen = [1, 2, 3]',
      'quadrate = [x * x for x in zahlen]',
      'quadrate.append(16)',
    ],
    richtigeReihenfolge: [1, 2, 3, 0],
    erklaerung:
        'Erst zahlen definieren, quadrate per Comprehension erzeugen, 16 anhängen und ausgeben.',
  ),
  CodeRaetsel.ordnen(
    id: 'ORD-10',
    sprache: RaetselSprache.javascript,
    stufe: 2,
    thema: 'Funktionen',
    frage: 'Bringe Definition und Aufruf der Berechnungsfunktion in Reihe:',
    ungeordneteZeilen: [
      'console.log(flaeche);',
      'const flaeche = berechne(5, 4);',
      'function berechne(b, h) {',
      '  return b * h; }',
    ],
    richtigeReihenfolge: [2, 3, 1, 0],
    erklaerung:
        'Zuerst die Funktion berechne definieren, dann aufrufen und das Ergebnis in flaeche loggen.',
  ),
  CodeRaetsel.ordnen(
    id: 'ORD-11',
    sprache: RaetselSprache.python,
    stufe: 3,
    thema: 'Fehlersuche & Exceptions',
    frage:
        'Bringe den try-except-Block in die syntaktisch richtige Reihenfolge:',
    ungeordneteZeilen: [
      '    print("Fehler abgefangen")',
      'try:',
      'except ValueError:',
      '    x = int("ungueltig")',
    ],
    richtigeReihenfolge: [1, 3, 2, 0],
    erklaerung:
        'try leitet den geschützten Block ein, darin steht die fehlerwerfende Zeile, gefolgt von except ValueError und dem Handler.',
  ),
  CodeRaetsel.ordnen(
    id: 'ORD-12',
    sprache: RaetselSprache.dart,
    stufe: 3,
    thema: 'Asynchronität',
    frage: 'Bringe den asynchronen Programmablauf in die richtige Reihenfolge:',
    ungeordneteZeilen: [
      '  print(daten);',
      '  final daten = await ladeDaten();',
      'Future<void> main() async {',
      '}',
    ],
    richtigeReihenfolge: [2, 1, 0, 3],
    erklaerung:
        'Signatur mit async, dann der await-Aufruf, Ausgabe der geladenen Daten und schließende Klammer.',
  ),
  CodeRaetsel.ordnen(
    id: 'ORD-13',
    sprache: RaetselSprache.git,
    stufe: 3,
    thema: 'Git Flow & Rebase',
    frage: 'Bringe den typischen Rebase-Ablauf vor einem Push in Reihe:',
    ungeordneteZeilen: [
      'git push --force-with-lease',
      'git checkout feature/login',
      'git rebase main',
      'git fetch origin',
    ],
    richtigeReihenfolge: [3, 1, 2, 0],
    erklaerung:
        'Erst remote Updates holen (fetch), auf den Feature-Branch wechseln, auf main rebasen und sicher mit lease pushen.',
    glossar: 'Rebase',
  ),
  CodeRaetsel.ordnen(
    id: 'ORD-14',
    sprache: RaetselSprache.javascript,
    stufe: 3,
    thema: 'Promises & Chains',
    frage: 'Bringe die Promise-Kette in die logische Reihenfolge:',
    ungeordneteZeilen: [
      '  .catch(err => console.error(err));',
      'fetch("/api/user")',
      '  .then(res => res.json())',
      '  .then(data => console.log(data))',
    ],
    richtigeReihenfolge: [1, 2, 3, 0],
    erklaerung:
        'fetch startet den Request, erster then parst JSON, zweiter then verarbeitet die Daten, catch fängt Fehler ab.',
  ),
  CodeRaetsel.ordnen(
    id: 'ORD-15',
    sprache: RaetselSprache.python,
    stufe: 3,
    thema: 'Kontextmanager & Ressourcen',
    frage: 'Bringe das sichere Lesen einer Datei in die richtige Reihenfolge:',
    ungeordneteZeilen: [
      '    print(inhalt)',
      'with open("config.json") as f:',
      '    inhalt = f.read()',
      'print("Fertig")',
    ],
    richtigeReihenfolge: [1, 2, 0, 3],
    erklaerung:
        'with open öffnet die Ressource sicher, darin wird gelesen und ausgegeben, danach schließt der Kontext automatisch.',
  ),
];

final List<CodeRaetsel> _lueckenAufgaben = [
  CodeRaetsel.luecke(
    id: 'LUE-01',
    sprache: RaetselSprache.python,
    stufe: 1,
    thema: 'Schleifen',
    code: [
      'for i in ___:',
      '    print(i)',
    ],
    frage: 'Fülle die Lücke für 3 Durchläufe (0, 1, 2):',
    bausteine: ['range(3)', '[0, 1, 2]', 'range(4)', '[1, 2, 3]'],
    gueltigeLoesungen: [
      ['range(3)'],
      ['[0, 1, 2]'],
    ],
    erklaerung:
        'Sowohl range(3) als auch die Liste [0, 1, 2] liefern die Sequenz 0, 1, 2.',
  ),
  CodeRaetsel.luecke(
    id: 'LUE-02',
    sprache: RaetselSprache.dart,
    stufe: 1,
    thema: 'Bedingungen',
    code: [
      'if (alter ___ 18) {',
      '  print("erwachsen");',
      '}',
    ],
    frage:
        'Welcher Vergleichsoperator prüft Volljährigkeit ab genau 18 Jahren?',
    bausteine: ['>=', '>', '<=', '=='],
    gueltigeLoesungen: [
      ['>='],
    ],
    erklaerung:
        '>= schließt die Grenze von 18 Jahren mit ein. > würde erst ab 19 Jahren greifen.',
  ),
  CodeRaetsel.luecke(
    id: 'LUE-03',
    sprache: RaetselSprache.javascript,
    stufe: 2,
    thema: 'Variablen',
    code: [
      'const gast = name ___ "Gast";',
      'console.log(gast);',
    ],
    frage:
        'Welcher Operator setzt den Fallback "Gast", falls name null oder undefined ist?',
    bausteine: ['??', '||', '&&', '?:'],
    gueltigeLoesungen: [
      ['??'],
    ],
    erklaerung:
        'Der Null-Coalescing-Operator ?? greift gezielt bei null und undefined, ohne leere Strings zu überschreiben.',
  ),
  CodeRaetsel.luecke(
    id: 'LUE-04',
    sprache: RaetselSprache.git,
    stufe: 1,
    thema: 'Git Flow',
    code: [
      'git checkout ___ feature/login',
    ],
    frage: 'Welches Flag erstellt den Branch und wechselt sofort darauf?',
    bausteine: ['-b', '-B', '--branch', '-d'],
    gueltigeLoesungen: [
      ['-b'],
    ],
    erklaerung:
        '-b ist die Standard-Option in Git, um einen Branch neu anzulegen und direkt auszuchecken.',
  ),
  CodeRaetsel.luecke(
    id: 'LUE-05',
    sprache: RaetselSprache.python,
    stufe: 1,
    thema: 'Listen und Indizes',
    code: [
      'farben = ["rot", "blau"]',
      'farben.___("gruen")',
    ],
    frage: 'Welche Methode hängt ein neues Element an das Ende der Liste an?',
    bausteine: ['append', 'add', 'push', 'insert'],
    gueltigeLoesungen: [
      ['append'],
    ],
    erklaerung:
        'In Python hängt append() Elemente an eine Liste an; add() ist für Sets und push() für JavaScript.',
  ),
  CodeRaetsel.luecke(
    id: 'LUE-06',
    sprache: RaetselSprache.python,
    stufe: 1,
    thema: 'Bedingungen',
    code: [
      'x = 10',
      'if x ___ 0:',
      '    print("positiv")',
    ],
    frage: 'Welcher Operator prüft, ob x echt größer als 0 ist?',
    bausteine: ['>', '>=', '==', '<'],
    gueltigeLoesungen: [
      ['>'],
    ],
    erklaerung: '> prüft auf echt größer. >= würde auch 0 einschließen.',
  ),
  CodeRaetsel.luecke(
    id: 'LUE-07',
    sprache: RaetselSprache.dart,
    stufe: 2,
    thema: 'Listen und Indizes',
    code: [
      'final zahlen = [1, 2, 3];',
      'final res = zahlen.___((x) => x * 2);',
    ],
    frage: 'Welche Methode transformiert jedes Element einer Liste?',
    bausteine: ['map', 'where', 'forEach', 'expand'],
    gueltigeLoesungen: [
      ['map'],
    ],
    erklaerung:
        'map wendet eine Funktion auf alle Elemente an. where filtert die Liste.',
  ),
  CodeRaetsel.luecke(
    id: 'LUE-08',
    sprache: RaetselSprache.git,
    stufe: 2,
    thema: 'Git Flow',
    code: [
      'git merge ___ feature/auth',
    ],
    frage: 'Welches Flag erzwingt einen expliziten Merge-Commit in Git Flow?',
    bausteine: ['--no-ff', '--ff-only', '--squash', '-m'],
    gueltigeLoesungen: [
      ['--no-ff'],
    ],
    erklaerung:
        '--no-ff (No Fast-Forward) erstellt immer einen expliziten Merge-Commit für die Historie.',
    glossar: 'Merge',
  ),
  CodeRaetsel.luecke(
    id: 'LUE-09',
    sprache: RaetselSprache.javascript,
    stufe: 2,
    thema: 'Objekte & Destructuring',
    code: [
      'const u = { name: "Ada", alter: 36 };',
      'const { name, ___ } = u;',
    ],
    frage:
        'Welche Eigenschaft muss destrukturiert werden, um das Alter zu erhalten?',
    bausteine: ['alter', 'age', 'jahre', 'wert'],
    gueltigeLoesungen: [
      ['alter'],
    ],
    erklaerung:
        'Objekt-Destrukturierung nutzt denselben Eigenschaftsnamen wie im Quellobjekt definiert.',
  ),
  CodeRaetsel.luecke(
    id: 'LUE-10',
    sprache: RaetselSprache.python,
    stufe: 2,
    thema: 'Dictionaries',
    code: [
      'cfg = {"timeout": 30}',
      't = cfg.___("port", 8080)',
    ],
    frage: 'Welche Methode liefert einen Fallback, falls der Schlüssel fehlt?',
    bausteine: ['get', 'pop', 'setdefault', 'fetch'],
    gueltigeLoesungen: [
      ['get'],
    ],
    erklaerung:
        'dict.get(key, default) liefert den Standardwert, wenn der Schlüssel nicht existiert, ohne KeyError.',
  ),
  CodeRaetsel.luecke(
    id: 'LUE-11',
    sprache: RaetselSprache.dart,
    stufe: 3,
    thema: 'Asynchronität',
    code: [
      'Future<String> lade() ___ {',
      '  return "fertig";',
      '}',
    ],
    frage: 'Welches Schlüsselwort markiert eine Funktion als asynchron?',
    bausteine: ['async', 'await', 'sync*', 'yield'],
    gueltigeLoesungen: [
      ['async'],
    ],
    erklaerung:
        'async kennzeichnet eine Funktion, die ein Future zurückgibt und await nutzen darf.',
  ),
  CodeRaetsel.luecke(
    id: 'LUE-12',
    sprache: RaetselSprache.python,
    stufe: 3,
    thema: 'Fehlersuche & Exceptions',
    code: [
      'try:',
      '    x = int("text")',
      '___ ValueError as e:',
      '    print("ungültig")',
    ],
    frage: 'Welches Schlüsselwort fängt spezifische Fehler in Python ab?',
    bausteine: ['except', 'catch', 'finally', 'rescue'],
    gueltigeLoesungen: [
      ['except'],
    ],
    erklaerung:
        'In Python leitet except den Fehlerbehandlungszweig ein (nicht catch wie in JS/Java).',
  ),
  CodeRaetsel.luecke(
    id: 'LUE-13',
    sprache: RaetselSprache.javascript,
    stufe: 3,
    thema: 'Promises & Async',
    code: [
      'async function holeDaten(url) {',
      '  const res = ___ fetch(url);',
      '  return res.json();',
      '}',
    ],
    frage: 'Welches Schlüsselwort wartet auf das Auflösen des Promises?',
    bausteine: ['await', 'yield', 'wait', 'defer'],
    gueltigeLoesungen: [
      ['await'],
    ],
    erklaerung:
        'await pausiert die Ausführung der async-Funktion, bis das Promise aufgelöst ist.',
  ),
  CodeRaetsel.luecke(
    id: 'LUE-14',
    sprache: RaetselSprache.git,
    stufe: 3,
    thema: 'Git Flow & Stash',
    frage:
        'Welcher Unterbefehl wendet den neuesten Stash an und entfernt ihn aus dem Stack?',
    code: [
      'git stash ___',
    ],
    bausteine: ['pop', 'apply', 'drop', 'clear'],
    gueltigeLoesungen: [
      ['pop'],
    ],
    erklaerung:
        'git stash pop wendet die Änderungen an und löscht den Eintrag vom Stash-Stack.',
    glossar: 'Stash',
  ),
  CodeRaetsel.luecke(
    id: 'LUE-15',
    sprache: RaetselSprache.dart,
    stufe: 3,
    thema: 'Null-Safety & Initialisierung',
    code: [
      'class Config {',
      '  late ___ String serverUrl;',
      '}',
    ],
    frage:
        'Welcher Modifikator garantiert eine unveränderliche Zuweisung nach der Initialisierung?',
    bausteine: ['final', 'const', 'var', 'static'],
    gueltigeLoesungen: [
      ['final'],
    ],
    erklaerung:
        'late final erlaubt eine verzögerte Initialisierung, verhindert aber spätere Neuzuweisungen.',
  ),
];
