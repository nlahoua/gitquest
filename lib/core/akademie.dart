// TR-01 / TR-02 / TR-03: Akademie als eigener Ort, Lernpfad und Lernkarten.
//
// REINE DATEN, kein Flutter-Import, kein Random ohne Seed (SIM-01).
// Die Akademie ist sowohl ohne laufende Partie (aus dem Hauptmenü)
// als auch im Spiel (über Entwicklung > Code-Review) nutzbar.

import 'code_raetsel.dart';
import 'code_raetsel_katalog.dart';

/// Eine kompakte Lernkarte vor dem Üben (TR-03).
///
/// Fasst Schlüsselkonzepte, Syntax-Beispiele und typische Fallen
/// für ein Modul prägnant zusammen.
class ModulLernkarte {
  final String titel;
  final String zusammenfassung;
  final List<String> kernpunkte;
  final List<String> codeBeispiel;
  final String beispielSprache;
  final List<String> typischeFallen;
  final String praxistipp;

  const ModulLernkarte({
    required this.titel,
    required this.zusammenfassung,
    required this.kernpunkte,
    required this.codeBeispiel,
    this.beispielSprache = 'python',
    required this.typischeFallen,
    required this.praxistipp,
  });
}

/// Ein Lernpfad-Modul in der Akademie.
class AkademieModul {
  final String id;
  final String titel;
  final String beschreibung;
  final int stufe;
  final String thema;
  final List<String> aufgabenIds;
  final ModulLernkarte? lernkarte;

  const AkademieModul({
    required this.id,
    required this.titel,
    required this.beschreibung,
    required this.stufe,
    required this.thema,
    required this.aufgabenIds,
    this.lernkarte,
  });

  int get anzahlAufgaben => aufgabenIds.length;
}

/// Standard-Katalog der Akademie-Module (TR-01 / TR-02 / TR-03).
abstract final class AkademieKatalog {
  static final List<AkademieModul> module = [
    const AkademieModul(
      id: 'MOD-01',
      titel: 'Variablen & Datentypen',
      beschreibung:
          'Grundlagen: Zuweisung, Typen, Rechenoperationen und Scopes.',
      stufe: 1,
      thema: 'Variablen',
      aufgabenIds: ['CR-001', 'CR-008', 'CR-018', 'TRC-01'],
      lernkarte: ModulLernkarte(
        titel: 'Variablen & Datentypen verstehen',
        zusammenfassung:
            'Variablen sind benannte Speicherplätze für Werte. Ihr Typ entscheidet über erlaubte Operationen.',
        kernpunkte: [
          'Grundtypen: int (Ganzzahl), float (Kommazahl), str/String (Text) und bool (Wahrheitswert).',
          'Plus (+) addiert Zahlen, verkettet jedoch Zeichenketten (Strings).',
          'Variablen müssen vor dem ersten lesenden Zugriff initialisiert oder deklariert sein.',
        ],
        codeBeispiel: [
          '# Variablen zuweisen und verwenden',
          'x = 10',
          'y = 5',
          'summe = x + y  # 15',
          'text = "Ergebnis: " + str(summe)',
        ],
        beispielSprache: 'python',
        typischeFallen: [
          'Typenkonflikt: "Text" + 5 wirft einen TypeError — Zahlen vorher mit str() umwandeln.',
          'Verwechslung von Zuweisung (=) und Gleichheitsprüfung (==).',
        ],
        praxistipp:
            'Verwende immer sprechende Bezeichner statt einzelner Buchstaben (z. B. artikelPreis statt p).',
      ),
    ),
    const AkademieModul(
      id: 'MOD-02',
      titel: 'Bedingungen & Verzweigungen',
      beschreibung:
          'Logik verstehen: if/else, Vergleichsoperatoren und boolesche Ausdrücke.',
      stufe: 1,
      thema: 'Bedingungen',
      aufgabenIds: [
        'CR-003',
        'CR-015',
        'CR-027',
        'CR-046',
        'CR-055',
        'LUE-02',
        'TRC-03',
      ],
      lernkarte: ModulLernkarte(
        titel: 'Logik mit Bedingungen steuern',
        zusammenfassung:
            'Mit if, else if / elif und else steuerst du, welcher Code abhängig von Wahrheitswerten ausgeführt wird.',
        kernpunkte: [
          'Vergleichsoperatoren: ==, !=, <, <=, >, >= liefern true oder false.',
          'Logische Verknüpfungen: AND verlangt beides wahr, OR mindestens eines, NOT invertiert.',
          'Nur der erste zutreffende Zweig wird betreten — alle weiteren werden übersprungen.',
        ],
        codeBeispiel: [
          'var punkte = 80;',
          'if (punkte >= 90) {',
          '  print("Sehr gut");',
          '} else if (punkte >= 75) {',
          '  print("Gut");',
          '} else {',
          '  print("Noch üben");',
          '}',
        ],
        beispielSprache: 'dart',
        typischeFallen: [
          'Falsche Reihenfolge: Wird >= 50 vor >= 90 geprüft, blockiert der 50er-Zweig alle höheren Noten.',
          'Fehlende Klammern bei kombinierten Bedingungen mit AND und OR.',
        ],
        praxistipp:
            'Nutze Guard Clauses (frühe Returns), um tief verschachtelte if-Strukturen flach zu halten.',
      ),
    ),
    const AkademieModul(
      id: 'MOD-03',
      titel: 'Schleifen & Ablaufsteuerung',
      beschreibung:
          'for- und while-Schleifen, Iteration und Off-by-One-Fallen.',
      stufe: 2,
      thema: 'Schleifen',
      aufgabenIds: [
        'CR-005',
        'CR-014',
        'CR-021',
        'CR-039',
        'CR-043',
        'ORD-01',
        'LUE-01',
        'TRC-02',
      ],
      lernkarte: ModulLernkarte(
        titel: 'Schleifen & Iteration beherrschen',
        zusammenfassung:
            'Schleifen wiederholen Code entweder eine feste Anzahl oft (for) oder bis eine Abbruchbedingung eintritt (while).',
        kernpunkte: [
          'for-Schleifen eignen sich ideal, wenn die Anzahl der Durchläufe im Voraus bekannt ist.',
          'while-Schleifen laufen, solange die Bedingung wahr bleibt — Abbruchbedingung nie vergessen!',
          'break beendet die Schleife sofort, continue springt direkt zur nächsten Iteration.',
        ],
        codeBeispiel: [
          '# range(start, stop) zählt bis stop - 1',
          'for i in range(1, 4):',
          '    print(f"Runde {i}")',
          '# Ausgabe: Runde 1, Runde 2, Runde 3',
        ],
        beispielSprache: 'python',
        typischeFallen: [
          'Off-by-One-Fehler: range(3) erzeugt 0, 1, 2 — die 3 selbst ist nie im Bereich.',
          'Endlosschleife in while, wenn die Zählvariable nicht innerhalb des Schleifenkörpers verändert wird.',
        ],
        praxistipp:
            'Bevorzuge for-in über Sammlungen statt manueller Indexverwaltung in while-Schleifen.',
      ),
    ),
    const AkademieModul(
      id: 'MOD-04',
      titel: 'Listen & Sammlungen',
      beschreibung:
          'Indizierung, Slicing, Modifikation und Index-Fehler vermeiden.',
      stufe: 2,
      thema: 'Listen und Indizes',
      aufgabenIds: [
        'CR-002',
        'CR-013',
        'CR-026',
        'CR-031',
        'CR-044',
        'CR-054',
        'ORD-04',
        'LUE-05',
        'TRC-04',
        'VER-01',
      ],
      lernkarte: ModulLernkarte(
        titel: 'Listen & Sammlungen sicher nutzen',
        zusammenfassung:
            'Listen speichern geordnete Sequenzen von Elementen, die über nullbasierte Indizes angesprochen werden.',
        kernpunkte: [
          'Nullbasierte Indizierung: Erstes Element bei Index 0, letztes bei Länge minus 1.',
          'Negative Indizes (Python): -1 greift auf das letzte Element zu, -2 auf das vorletzte.',
          'Slicing [start:end] kopiert einen Teilbereich; end ist dabei exklusiv (wird nicht mitkopiert).',
        ],
        codeBeispiel: [
          'farben = ["rot", "gruen", "blau"]',
          'erste = farben[0]    # "rot"',
          'letzte = farben[-1]  # "blau"',
          'teil = farben[0:2]   # ["rot", "gruen"]',
        ],
        beispielSprache: 'python',
        typischeFallen: [
          'IndexError: Zugriff auf liste[len(liste)] liegt um genau 1 hinter dem letzten gültigen Index.',
          'Veränderung einer Liste während der Iteration mit for über dieselbe Liste.',
        ],
        praxistipp:
            'Prüfe vor Indexzugriffen immer, ob die Liste nicht leer ist (z. B. liste.isNotEmpty).',
      ),
    ),
    const AkademieModul(
      id: 'MOD-05',
      titel: 'Funktionen & Modularisierung',
      beschreibung:
          'Parameter, Rückgabewerte, Nebenwirkungen und saubere Schnittstellen.',
      stufe: 2,
      thema: 'Funktionen',
      aufgabenIds: [
        'CR-010',
        'CR-023',
        'CR-035',
        'CR-048',
        'CR-059',
        'ORD-02',
        'VER-05',
      ],
      lernkarte: ModulLernkarte(
        titel: 'Funktionen & Modularisierung',
        zusammenfassung:
            'Funktionen gliedern Programme in wiederverwendbare, eigenständige und gut testbare Einheiten.',
        kernpunkte: [
          'Parameter nehmen Eingaben entgegen, return übergibt das berechnete Ergebnis zurück.',
          'Variablen innerhalb einer Funktion sind lokal (Scope) und von außen nicht erreichbar.',
          'Reine Funktionen (Pure Functions) haben keine Nebeneffekte und liefern bei gleichen Eingaben immer dasselbe Ergebnis.',
        ],
        codeBeispiel: [
          'function berechneRabatt(preis, prozent) {',
          '  const rabatt = preis * (prozent / 100);',
          '  return preis - rabatt;',
          '}',
          'const endpreis = berechneRabatt(100, 20); // 80',
        ],
        beispielSprache: 'javascript',
        typischeFallen: [
          'Fehlendes return führt dazu, dass die Funktion implizit undefined oder None zurückgibt.',
          'Ungewollte Mutation von übergebenen Objekten oder Arrays (Seiteneffekte).',
        ],
        praxistipp:
            'Eine Funktion sollte genau eine klar definierte Aufgabe lösen (Single Responsibility).',
      ),
    ),
    const AkademieModul(
      id: 'MOD-06',
      titel: 'Git-Flow & Branches',
      beschreibung:
          'Versionskontrolle im Team: Branches, Commits, Merges und Releases.',
      stufe: 2,
      thema: 'Git Flow',
      aufgabenIds: [
        'CR-007',
        'CR-012',
        'CR-016',
        'CR-020',
        'CR-025',
        'CR-029',
        'CR-033',
        'CR-037',
        'CR-045',
        'CR-049',
        'CR-053',
        'CR-057',
        'CR-060',
        'ORD-03',
        'LUE-04',
        'VER-04',
      ],
      lernkarte: ModulLernkarte(
        titel: 'Git-Flow & Branching im Team',
        zusammenfassung:
            'Ein strukturierter Branching-Workflow verhindert Merge-Konflikte und sichert jederzeit auslieferbare Stände.',
        kernpunkte: [
          'main: Enthält ausschließlich produktionsreifen, getesteten Code.',
          'develop: Sammelt fertige Features für das nächste geplante Release.',
          'feature/*: Isoliertes Arbeiten an einer Story; wird nach Fertigstellung in develop gemergt.',
          'hotfix/*: Schnelle Reparaturen direkt von main bei kritischen Fehlern in Produktion.',
        ],
        codeBeispiel: [
          'git checkout develop',
          'git checkout -b feature/warenkorb',
          '# Arbeiten und committen ...',
          'git checkout develop',
          'git merge --no-ff feature/warenkorb',
        ],
        beispielSprache: 'git',
        typischeFallen: [
          'Direktes Committen auf main ohne Feature-Branch oder Pull-Request.',
          'Nach einem Hotfix-Merge in main vergessen, den Hotfix auch in develop nachzupflegen.',
        ],
        praxistipp:
            'Halte Feature-Branches kurzlebig und merge täglich den aktuellen Stand aus develop hinein.',
      ),
    ),
    const AkademieModul(
      id: 'MOD-07',
      titel: 'Fehlersuche & Testing',
      beschreibung:
          'Code-Reviews, Fehlerzeilen lokalisieren und Tests schreiben.',
      stufe: 3,
      thema: 'Fehlersuche',
      aufgabenIds: [
        'CR-017',
        'CR-018',
        'CR-026',
        'CR-030',
        'CR-040',
        'CR-044',
        'CR-055',
        'TST-01',
        'TST-02',
        'TST-03',
        'TST-04',
        'TST-05',
        'ORD-05',
        'TRC-05',
        'VER-02',
      ],
      lernkarte: ModulLernkarte(
        titel: 'Fehlersuche, Null-Safety & Tests',
        zusammenfassung:
            'Systematische Fehlersuche, Null-Prüfungen und automatisierte Tests sichern Codequalität und verhindern Regressionen.',
        kernpunkte: [
          'Null-Safety: Variablen dürfen nur dann null sein, wenn sie explizit optional (Typ?) deklariert sind.',
          'Operatoren wie ?. (sicherer Aufruf) und ?? (Ersatzwert) verhindern unerwartete Abstürze.',
          'Unit-Tests prüfen Funktionen isoliert auf erwartetes Verhalten bei Normal- und Grenzfällen.',
        ],
        codeBeispiel: [
          'String? benutzer = null;',
          'print(benutzer?.length); // null statt Exception',
          'String anzeige = benutzer ?? "Gast";',
          r'print("Willkommen, $anzeige!"); // Willkommen, Gast!',
        ],
        beispielSprache: 'dart',
        typischeFallen: [
          'Vorschneller Einsatz des Bang-Operators (!), obwohl ein Wert zur Laufzeit null sein kann.',
          'Tests testen nur den Standardfall (Happy Path) statt Randfälle wie 0, negative Zahlen oder leere Listen.',
        ],
        praxistipp:
            'Schreibe bei einem gemeldeten Bug immer zuerst den fehlschlagenden Test, bevor du den Code anfasst.',
      ),
    ),
  ];

  /// Findet ein Modul anhand seiner ID.
  static AkademieModul? modulNachId(String id) {
    for (final m in module) {
      if (m.id == id) return m;
    }
    return null;
  }

  /// Liefert alle passenden Aufgaben für ein Modul aus dem Hauptkatalog und den erweiterten Formaten.
  static List<CodeRaetsel> aufgabenFuerModul(AkademieModul modul) {
    final result = <CodeRaetsel>[];
    final seen = <String>{};

    // 1. Zuerst direkt zugeordnete Aufgaben-IDs
    for (final id in modul.aufgabenIds) {
      final r = CodeRaetselKatalog.findeAufgabe(id);
      if (r != null && seen.add(r.id)) {
        result.add(r);
      }
    }

    // 2. Dann alle passenden Aufgaben aus dem Gesamtkatalog
    for (final r in CodeRaetselKatalog.gesamterKatalog) {
      if (r.passtZuThema(modul.thema) && seen.add(r.id)) {
        result.add(r);
      }
    }

    return result;
  }

  /// Liefert Aufgaben eines Moduls gefiltert nach einer bestimmten Stufe (1..3).
  static List<CodeRaetsel> aufgabenFuerModulNachStufe(
    AkademieModul modul,
    int stufe,
  ) {
    return aufgabenFuerModul(modul).where((r) => r.stufe == stufe).toList();
  }
}

/// Einstufungstest für die Akademie (TR-02).
///
/// 3 Fragen aus Stufe 1, 2 und 3 ermitteln die Einstufung und schalten
/// Module bis zur entsprechenden Stufe frei.
abstract final class AkademieEinstufung {
  static const int anzahlFragen = 3;

  /// Ermittelt die Einstufung (1..3) anhand der Anzahl richtiger Antworten.
  /// 0-1 richtig: Stufe 1 (Einsteiger)
  /// 2 richtig: Stufe 2 (Fortgeschritten)
  /// 3 richtig: Stufe 3 (Profi)
  static int bestimmeStufe({required int richtigeAntworten}) {
    if (richtigeAntworten >= 3) return 3;
    if (richtigeAntworten == 2) return 2;
    return 1;
  }

  /// Deutscher Titel für die Stufe.
  static String stufenTitel(int stufe) {
    switch (stufe) {
      case 1:
        return 'Einsteiger';
      case 2:
        return 'Fortgeschritten';
      case 3:
        return 'Profi';
      default:
        return 'Stufe $stufe';
    }
  }

  /// Die drei Standard-Einstufungsaufgaben aus dem Katalog (je eine für Stufe 1, 2 und 3).
  static List<CodeRaetsel> get standardAufgaben {
    final s1 = CodeRaetselKatalog.alle.firstWhere(
      (r) => r.id == 'CR-001',
      orElse: () => CodeRaetselKatalog.alle.firstWhere((r) => r.stufe == 1),
    );
    final s2 = CodeRaetselKatalog.alle.firstWhere(
      (r) => r.id == 'CR-027',
      orElse: () => CodeRaetselKatalog.alle.firstWhere((r) => r.stufe == 2),
    );
    final s3 = CodeRaetselKatalog.alle.firstWhere(
      (r) => r.id == 'CR-052',
      orElse: () => CodeRaetselKatalog.alle.firstWhere((r) => r.stufe == 3),
    );
    return [s1, s2, s3];
  }
}

/// Fortschritt auf dem Akademie-Lernpfad (TR-02 / TR-05 / TR-06 / TR-07).
class LernpfadFortschritt {
  final int aktuelleStufe;
  final bool einstufungAbsolviert;
  final int einstufungPunkte;
  final Set<String> geloesteAufgaben;
  final Set<String> freigeschalteteModule;

  /// TR-05: Falsch beantwortete Aufgaben für gezielte Wiederholung („Wiederholen, was schiefging“).
  final Set<String> fehlerStapel;

  /// TR-06: Anzahl erfolgreich gemeisterter Wiederholungen aus dem Fehlerstapel.
  final int wiederholteFehlerAnzahl;

  /// TR-07: Gelöste Aufgaben des Tages nach Datumsschlüssel (z. B. '2026-10-21').
  final Set<String> geloesteTagesAufgaben;

  /// SP-04: Anzahl getroffener Weiterbildungsentscheidungen im Projekt (z.B. Schulungstag oder Investition).
  final int weiterbildungsEntscheidungen;

  /// TR-09: Trainermodus für Schulungen und Workshops (schaltet alle Module frei und bietet Musterlösungen).
  final bool trainermodusAktiv;

  const LernpfadFortschritt({
    this.aktuelleStufe = 1,
    this.einstufungAbsolviert = false,
    this.einstufungPunkte = 0,
    this.geloesteAufgaben = const {},
    this.freigeschalteteModule = const {},
    this.fehlerStapel = const {},
    this.wiederholteFehlerAnzahl = 0,
    this.geloesteTagesAufgaben = const {},
    this.weiterbildungsEntscheidungen = 0,
    this.trainermodusAktiv = false,
  });

  String get stufenName => AkademieEinstufung.stufenTitel(aktuelleStufe);

  bool istModulFreigeschaltet(AkademieModul modul) {
    if (trainermodusAktiv) return true;
    if (modul.stufe <= aktuelleStufe) return true;
    if (freigeschalteteModule.contains(modul.id)) return true;
    return false;
  }

  bool istAufgabeGeloest(String aufgabeId) =>
      geloesteAufgaben.contains(aufgabeId);

  /// TR-06: Gesamtzahl gelöster Aufgaben.
  int get anzahlGeloesteAufgaben => geloesteAufgaben.length;

  /// TR-07: Gesamtzahl gelöster Tages-Aufgaben.
  int get anzahlGeloesteTagesAufgaben => geloesteTagesAufgaben.length;

  /// TR-07: Prüft, ob die Aufgabe des Tages für ein bestimmtes Datum bereits gelöst wurde.
  bool istTagesAufgabeGeloest(DateTime datum) => geloesteTagesAufgaben
      .contains(AkademieTagesAufgabe.datumsSchluessel(datum));

  /// TR-05: Prüft, ob eine Aufgabe im Fehlerstapel liegt.
  bool istImFehlerStapel(String aufgabeId) => fehlerStapel.contains(aufgabeId);

  /// TR-05: Anzahl offener Fehler zur Wiederholung.
  int get anzahlFehler => fehlerStapel.length;

  /// TR-05: Zeigt, ob es offene Fehler zur Wiederholung gibt.
  bool get hatFehler => fehlerStapel.isNotEmpty;

  /// TR-05: Liefert alle noch nicht gemeisterten Code-Rätsel aus dem Fehlerstapel.
  List<CodeRaetsel> get fehlerAufgaben {
    final result = <CodeRaetsel>[];
    for (final id in fehlerStapel) {
      final r = CodeRaetselKatalog.findeAufgabe(id);
      if (r != null) {
        result.add(r);
      }
    }
    return result;
  }

  int geloesteAufgabenInModul(AkademieModul modul) {
    return modul.aufgabenIds
        .where((id) => geloesteAufgaben.contains(id))
        .length;
  }

  double modulFortschritt(AkademieModul modul) {
    if (modul.anzahlAufgaben == 0) return 0.0;
    return (geloesteAufgabenInModul(modul) / modul.anzahlAufgaben)
        .clamp(0.0, 1.0);
  }

  bool istModulAbgeschlossen(AkademieModul modul) {
    return modul.anzahlAufgaben > 0 &&
        geloesteAufgabenInModul(modul) >= modul.anzahlAufgaben;
  }

  bool sindAlleModuleDerStufeAbgeschlossen(
      int stufe, List<AkademieModul> alleModule) {
    final moduleDerStufe = alleModule.where((m) => m.stufe == stufe).toList();
    if (moduleDerStufe.isEmpty) return false;
    return moduleDerStufe.every(istModulAbgeschlossen);
  }

  /// TR-06: Zählt, wie viele Module vollständig abgeschlossen sind.
  int anzahlAbgeschlosseneModule(List<AkademieModul> module) {
    return module.where(istModulAbgeschlossen).length;
  }

  /// TR-06: Berechnet den relativen Gesamtfortschritt (0.0 bis 1.0) über alle Module.
  double gesamtFortschritt(List<AkademieModul> module) {
    if (module.isEmpty) return 0.0;
    final summe =
        module.fold<double>(0.0, (acc, m) => acc + modulFortschritt(m));
    return (summe / module.length).clamp(0.0, 1.0);
  }

  /// Ergänzt eine gelöste Aufgabe und entfernt sie automatisch aus dem Fehlerstapel (TR-05 / TR-06).
  LernpfadFortschritt mitGeloesterAufgabe(String aufgabeId,
      {List<AkademieModul>? katalogModule}) {
    final neuGeloest = Set<String>.from(geloesteAufgaben)..add(aufgabeId);
    final warImFehlerStapel = fehlerStapel.contains(aufgabeId);
    final neuFehler = Set<String>.from(fehlerStapel)..remove(aufgabeId);
    final neuWiederholte = warImFehlerStapel
        ? wiederholteFehlerAnzahl + 1
        : wiederholteFehlerAnzahl;
    var neueStufe = aktuelleStufe;

    if (katalogModule != null && neueStufe < 3) {
      final fortschrittTemporaer = LernpfadFortschritt(
        aktuelleStufe: neueStufe,
        einstufungAbsolviert: einstufungAbsolviert,
        einstufungPunkte: einstufungPunkte,
        geloesteAufgaben: neuGeloest,
        freigeschalteteModule: freigeschalteteModule,
        fehlerStapel: neuFehler,
        wiederholteFehlerAnzahl: neuWiederholte,
        geloesteTagesAufgaben: geloesteTagesAufgaben,
        weiterbildungsEntscheidungen: weiterbildungsEntscheidungen,
        trainermodusAktiv: trainermodusAktiv,
      );
      if (fortschrittTemporaer.sindAlleModuleDerStufeAbgeschlossen(
          neueStufe, katalogModule)) {
        neueStufe = neueStufe + 1;
      }
    }

    return LernpfadFortschritt(
      aktuelleStufe: neueStufe,
      einstufungAbsolviert: einstufungAbsolviert,
      einstufungPunkte: einstufungPunkte,
      geloesteAufgaben: neuGeloest,
      freigeschalteteModule: freigeschalteteModule,
      fehlerStapel: neuFehler,
      wiederholteFehlerAnzahl: neuWiederholte,
      geloesteTagesAufgaben: geloesteTagesAufgaben,
      weiterbildungsEntscheidungen: weiterbildungsEntscheidungen,
      trainermodusAktiv: trainermodusAktiv,
    );
  }

  /// TR-07: Registriert das erfolgreiche Lösen einer Aufgabe des Tages.
  LernpfadFortschritt mitGeloesterTagesAufgabe(
    DateTime datum,
    String aufgabeId, {
    List<AkademieModul>? katalogModule,
  }) {
    final basis = mitGeloesterAufgabe(aufgabeId, katalogModule: katalogModule);
    final schluessel = AkademieTagesAufgabe.datumsSchluessel(datum);
    final neuTage = Set<String>.from(geloesteTagesAufgaben)..add(schluessel);
    return LernpfadFortschritt(
      aktuelleStufe: basis.aktuelleStufe,
      einstufungAbsolviert: basis.einstufungAbsolviert,
      einstufungPunkte: basis.einstufungPunkte,
      geloesteAufgaben: basis.geloesteAufgaben,
      freigeschalteteModule: basis.freigeschalteteModule,
      fehlerStapel: basis.fehlerStapel,
      wiederholteFehlerAnzahl: basis.wiederholteFehlerAnzahl,
      geloesteTagesAufgaben: neuTage,
      weiterbildungsEntscheidungen: basis.weiterbildungsEntscheidungen,
      trainermodusAktiv: basis.trainermodusAktiv,
    );
  }

  /// TR-05: Fügt eine falsch beantwortete Aufgabe dem Fehlerstapel hinzu.
  LernpfadFortschritt mitFehlversuch(String aufgabeId) {
    final neuFehler = Set<String>.from(fehlerStapel)..add(aufgabeId);
    return LernpfadFortschritt(
      aktuelleStufe: aktuelleStufe,
      einstufungAbsolviert: einstufungAbsolviert,
      einstufungPunkte: einstufungPunkte,
      geloesteAufgaben: geloesteAufgaben,
      freigeschalteteModule: freigeschalteteModule,
      fehlerStapel: neuFehler,
      wiederholteFehlerAnzahl: wiederholteFehlerAnzahl,
      geloesteTagesAufgaben: geloesteTagesAufgaben,
      weiterbildungsEntscheidungen: weiterbildungsEntscheidungen,
      trainermodusAktiv: trainermodusAktiv,
    );
  }

  LernpfadFortschritt mitEinstufung({required int stufe, required int punkte}) {
    final neueStufe = stufe > aktuelleStufe ? stufe : aktuelleStufe;
    return LernpfadFortschritt(
      aktuelleStufe: neueStufe,
      einstufungAbsolviert: true,
      einstufungPunkte: punkte,
      geloesteAufgaben: geloesteAufgaben,
      freigeschalteteModule: freigeschalteteModule,
      fehlerStapel: fehlerStapel,
      wiederholteFehlerAnzahl: wiederholteFehlerAnzahl,
      geloesteTagesAufgaben: geloesteTagesAufgaben,
      weiterbildungsEntscheidungen: weiterbildungsEntscheidungen,
      trainermodusAktiv: trainermodusAktiv,
    );
  }

  LernpfadFortschritt mitFreigeschaltetemModul(String modulId) {
    return LernpfadFortschritt(
      aktuelleStufe: aktuelleStufe,
      einstufungAbsolviert: einstufungAbsolviert,
      einstufungPunkte: einstufungPunkte,
      geloesteAufgaben: geloesteAufgaben,
      freigeschalteteModule: Set<String>.from(freigeschalteteModule)
        ..add(modulId),
      fehlerStapel: fehlerStapel,
      wiederholteFehlerAnzahl: wiederholteFehlerAnzahl,
      geloesteTagesAufgaben: geloesteTagesAufgaben,
      weiterbildungsEntscheidungen: weiterbildungsEntscheidungen,
      trainermodusAktiv: trainermodusAktiv,
    );
  }

  /// SP-04: Registriert eine getroffene Weiterbildungsentscheidung (z.B. Schulungstag oder Investition).
  LernpfadFortschritt mitWeiterbildungsEntscheidung() {
    return LernpfadFortschritt(
      aktuelleStufe: aktuelleStufe,
      einstufungAbsolviert: einstufungAbsolviert,
      einstufungPunkte: einstufungPunkte,
      geloesteAufgaben: geloesteAufgaben,
      freigeschalteteModule: freigeschalteteModule,
      fehlerStapel: fehlerStapel,
      wiederholteFehlerAnzahl: wiederholteFehlerAnzahl,
      geloesteTagesAufgaben: geloesteTagesAufgaben,
      weiterbildungsEntscheidungen: weiterbildungsEntscheidungen + 1,
      trainermodusAktiv: trainermodusAktiv,
    );
  }

  /// TR-09: Schaltet den Trainermodus für Schulungen und Demonstrationen um.
  LernpfadFortschritt mitTrainermodus({required bool aktiv}) {
    return LernpfadFortschritt(
      aktuelleStufe: aktuelleStufe,
      einstufungAbsolviert: einstufungAbsolviert,
      einstufungPunkte: einstufungPunkte,
      geloesteAufgaben: geloesteAufgaben,
      freigeschalteteModule: freigeschalteteModule,
      fehlerStapel: fehlerStapel,
      wiederholteFehlerAnzahl: wiederholteFehlerAnzahl,
      geloesteTagesAufgaben: geloesteTagesAufgaben,
      weiterbildungsEntscheidungen: weiterbildungsEntscheidungen,
      trainermodusAktiv: aktiv,
    );
  }

  Map<String, dynamic> toJson() => {
        'aktuelleStufe': aktuelleStufe,
        'einstufungAbsolviert': einstufungAbsolviert,
        'einstufungPunkte': einstufungPunkte,
        'geloesteAufgaben': geloesteAufgaben.toList(),
        'freigeschalteteModule': freigeschalteteModule.toList(),
        'fehlerStapel': fehlerStapel.toList(),
        'wiederholteFehlerAnzahl': wiederholteFehlerAnzahl,
        'geloesteTagesAufgaben': geloesteTagesAufgaben.toList(),
        'weiterbildungsEntscheidungen': weiterbildungsEntscheidungen,
        'trainermodusAktiv': trainermodusAktiv,
      };

  factory LernpfadFortschritt.fromJson(Map<String, dynamic> json) {
    return LernpfadFortschritt(
      aktuelleStufe: json['aktuelleStufe'] as int? ?? 1,
      einstufungAbsolviert: json['einstufungAbsolviert'] as bool? ?? false,
      einstufungPunkte: json['einstufungPunkte'] as int? ?? 0,
      geloesteAufgaben: (json['geloesteAufgaben'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toSet() ??
          const {},
      freigeschalteteModule: (json['freigeschalteteModule'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toSet() ??
          const {},
      fehlerStapel: (json['fehlerStapel'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toSet() ??
          const {},
      wiederholteFehlerAnzahl: json['wiederholteFehlerAnzahl'] as int? ?? 0,
      geloesteTagesAufgaben: (json['geloesteTagesAufgaben'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toSet() ??
          const {},
      weiterbildungsEntscheidungen:
          json['weiterbildungsEntscheidungen'] as int? ?? 0,
      trainermodusAktiv: json['trainermodusAktiv'] as bool? ?? false,
    );
  }
}

/// Deterministische Auswahl der täglichen Programmieraufgabe (TR-07).
///
/// SIM-01: Reines Datenmodell ohne DateTime.now() oder unseeded Random.
/// Das Datum wird von außen übergeben.
abstract final class AkademieTagesAufgabe {
  /// Ermittelt deterministisch die Aufgabe des Tages für ein gegebenes Datum.
  static CodeRaetsel fuerDatum(DateTime datum, {List<CodeRaetsel>? katalog}) {
    final pool = katalog ?? CodeRaetselKatalog.gesamterKatalog;
    if (pool.isEmpty) return CodeRaetselKatalog.alle.first;
    var h = datum.year * 10000 + datum.month * 100 + datum.day;
    h = ((h >> 16) ^ h) * 0x45d9f3b;
    h = ((h >> 16) ^ h) * 0x45d9f3b;
    h = (h >> 16) ^ h;
    final index = h.abs() % pool.length;
    return pool[index];
  }

  /// Formatiert den eindeutigen Datumsschlüssel (YYYY-MM-DD).
  static String datumsSchluessel(DateTime datum) {
    final y = datum.year.toString().padLeft(4, '0');
    final m = datum.month.toString().padLeft(2, '0');
    final d = datum.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Lesbarer deutscher Monatstext für das UI.
  static String formatiertesDatum(DateTime datum) {
    const monate = [
      'Januar',
      'Februar',
      'März',
      'April',
      'Mai',
      'Juni',
      'Juli',
      'August',
      'September',
      'Oktober',
      'November',
      'Dezember',
    ];
    final monatsName = datum.month >= 1 && datum.month <= 12
        ? monate[datum.month - 1]
        : '${datum.month}';
    return '${datum.day}. $monatsName ${datum.year}';
  }
}

/// Ein Meilenstein oder Leistungsabzeichen in der Akademie (TR-06).
class AkademieAbzeichen {
  final String id;
  final String titel;
  final String beschreibung;
  final String icon;
  final bool Function(LernpfadFortschritt fortschritt) istFreigeschaltet;

  const AkademieAbzeichen({
    required this.id,
    required this.titel,
    required this.beschreibung,
    required this.icon,
    required this.istFreigeschaltet,
  });

  /// UX-18: Liefert den aktuellen Fortschrittstext für dieses Abzeichen.
  String fortschrittText(LernpfadFortschritt fortschritt) {
    if (istFreigeschaltet(fortschritt)) {
      return 'Bedingung erfüllt';
    }
    final modulMatch = RegExp(r'^modul-(\d+)-meister$').firstMatch(id);
    if (modulMatch != null) {
      final nr = modulMatch.group(1)!.padLeft(2, '0');
      final mod = AkademieKatalog.modulNachId('MOD-$nr');
      if (mod != null) {
        final geloest = fortschritt.geloesteAufgabenInModul(mod);
        final offen =
            (mod.anzahlAufgaben - geloest).clamp(0, mod.anzahlAufgaben);
        return 'Noch $offen Aufgaben bis $titel';
      }
    }
    switch (id) {
      case 'einstufung-absolviert':
        return 'Noch 1 Einstufungstest bis $titel';
      case 'stufe-2-erreicht':
        final offen = (2 - fortschritt.aktuelleStufe).clamp(1, 2);
        return 'Noch $offen Stufe bis $titel';
      case 'stufe-3-erreicht':
        final offen = (3 - fortschritt.aktuelleStufe).clamp(1, 3);
        return 'Noch $offen Stufen bis $titel';
      case 'fehler-bezwinger':
        return 'Noch 1 Wiederholung bis $titel';
      case 'tages-champion':
        return 'Noch 1 Tagesaufgabe bis $titel';
      case 'akademie-absolvent':
        final abgeschlossen =
            fortschritt.anzahlAbgeschlosseneModule(AkademieKatalog.module);
        final offen = (7 - abgeschlossen).clamp(1, 7);
        return 'Noch $offen Module bis $titel';
      case 'weiterbildungs-entscheider':
        return 'Noch 1 Weiterbildung bis $titel';
      default:
        return 'Noch offen bis $titel';
    }
  }
}

/// Standard-Abzeichen der Akademie (TR-06 / TR-07).
abstract final class AkademieAbzeichenKatalog {
  static final List<AkademieAbzeichen> alle = [
    AkademieAbzeichen(
      id: 'einstufung-absolviert',
      titel: 'Einstufungs-Pionier',
      beschreibung: 'Hat den Einstufungstest der Akademie absolviert.',
      icon: 'school',
      istFreigeschaltet: (f) => f.einstufungAbsolviert,
    ),
    AkademieAbzeichen(
      id: 'modul-1-meister',
      titel: 'Variablen-Meister',
      beschreibung:
          'Alle Aufgaben aus Modul 1 (Variablen & Datentypen) gelöst.',
      icon: 'data_object',
      istFreigeschaltet: (f) {
        final mod = AkademieKatalog.modulNachId('MOD-01');
        return mod != null && f.istModulAbgeschlossen(mod);
      },
    ),
    AkademieAbzeichen(
      id: 'modul-2-meister',
      titel: 'Logik-Profi',
      beschreibung:
          'Alle Aufgaben aus Modul 2 (Bedingungen & Verzweigungen) gelöst.',
      icon: 'alt_route',
      istFreigeschaltet: (f) {
        final mod = AkademieKatalog.modulNachId('MOD-02');
        return mod != null && f.istModulAbgeschlossen(mod);
      },
    ),
    AkademieAbzeichen(
      id: 'modul-3-meister',
      titel: 'Schleifen-Bändiger',
      beschreibung:
          'Alle Aufgaben aus Modul 3 (Schleifen & Ablaufsteuerung) gelöst.',
      icon: 'loop',
      istFreigeschaltet: (f) {
        final mod = AkademieKatalog.modulNachId('MOD-03');
        return mod != null && f.istModulAbgeschlossen(mod);
      },
    ),
    AkademieAbzeichen(
      id: 'modul-4-meister',
      titel: 'Listen-Spezialist',
      beschreibung: 'Alle Aufgaben aus Modul 4 (Listen & Indizierung) gelöst.',
      icon: 'format_list_numbered',
      istFreigeschaltet: (f) {
        final mod = AkademieKatalog.modulNachId('MOD-04');
        return mod != null && f.istModulAbgeschlossen(mod);
      },
    ),
    AkademieAbzeichen(
      id: 'modul-5-meister',
      titel: 'Funktions-Architekt',
      beschreibung:
          'Alle Aufgaben aus Modul 5 (Funktionen & Rückgabewerte) gelöst.',
      icon: 'functions',
      istFreigeschaltet: (f) {
        final mod = AkademieKatalog.modulNachId('MOD-05');
        return mod != null && f.istModulAbgeschlossen(mod);
      },
    ),
    AkademieAbzeichen(
      id: 'modul-6-meister',
      titel: 'Git-Virtuose',
      beschreibung: 'Alle Aufgaben aus Modul 6 (Git & Branching) gelöst.',
      icon: 'fork_right',
      istFreigeschaltet: (f) {
        final mod = AkademieKatalog.modulNachId('MOD-06');
        return mod != null && f.istModulAbgeschlossen(mod);
      },
    ),
    AkademieAbzeichen(
      id: 'modul-7-meister',
      titel: 'Bug-Hunter',
      beschreibung:
          'Alle Aufgaben aus Modul 7 (Fehlersuche & Debugging) gelöst.',
      icon: 'bug_report',
      istFreigeschaltet: (f) {
        final mod = AkademieKatalog.modulNachId('MOD-07');
        return mod != null && f.istModulAbgeschlossen(mod);
      },
    ),
    AkademieAbzeichen(
      id: 'stufe-2-erreicht',
      titel: 'Aufsteiger',
      beschreibung: 'Stufe 2 (Fortgeschritten) auf dem Lernpfad erreicht.',
      icon: 'trending_up',
      istFreigeschaltet: (f) => f.aktuelleStufe >= 2,
    ),
    AkademieAbzeichen(
      id: 'stufe-3-erreicht',
      titel: 'Code-Experte',
      beschreibung: 'Stufe 3 (Profi) auf dem Lernpfad erreicht.',
      icon: 'stars',
      istFreigeschaltet: (f) => f.aktuelleStufe >= 3,
    ),
    AkademieAbzeichen(
      id: 'fehler-bezwinger',
      titel: 'Fehler-Bezwinger',
      beschreibung:
          'Mindestens einen Fehler im Wiederholungsstapel gemeistert.',
      icon: 'auto_fix_high',
      istFreigeschaltet: (f) => f.wiederholteFehlerAnzahl > 0,
    ),
    AkademieAbzeichen(
      id: 'tages-champion',
      titel: 'Tages-Champion',
      beschreibung: 'Mindestens eine Aufgabe des Tages erfolgreich gelöst.',
      icon: 'today',
      istFreigeschaltet: (f) => f.anzahlGeloesteTagesAufgaben > 0,
    ),
    AkademieAbzeichen(
      id: 'akademie-absolvent',
      titel: 'Akademie-Absolvent',
      beschreibung: 'Alle 7 Module des Lernpfads erfolgreich abgeschlossen.',
      icon: 'workspace_premium',
      istFreigeschaltet: (f) =>
          f.anzahlAbgeschlosseneModule(AkademieKatalog.module) >= 7,
    ),
    AkademieAbzeichen(
      id: 'weiterbildungs-entscheider',
      titel: 'Schulungs-Pate',
      beschreibung:
          'Mindestens eine Weiterbildung als Spielentscheidung im Team gefördert.',
      icon: 'psychology',
      istFreigeschaltet: (f) => f.weiterbildungsEntscheidungen > 0,
    ),
  ];
}
