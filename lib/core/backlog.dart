// Backlog — die Arbeit, aus der ein Sprint geplant wird.
//
// Das Tutorial ist der erste Sprint. Der Spieler zieht hier echte
// Anforderungen in den Sprint und schaetzt sie. Es gibt keinen zweiten
// Massstab: die Story Points kommen aus DERSELBEN Diff-Groessen-Skala,
// die das Spiel schon benutzt (sizeFromDiff in repo_signal.dart:
// churn >= 400 -> L, >= 80 -> M, sonst S). Punkte = 3/5/8 fuer S/M/L.
//
// DREI ENTSCHEIDUNGEN, die dieser Backlog erzwingt:
//
//   1. WICHTIGKEIT — die Rangstufe. Was muss in Sprint 1, was kann
//      warten? Der Backlog ist absichtlich groesser als jeder Sprint:
//      in der Realitaet waechst die Liste immer schneller, als man sie
//      abarbeitet. Niedrige Prioritaet bleibt liegen — nicht aus
//      Versehen, sondern weil sie nie dringend genug wird.
//
//   2. ABHÄNGIGKEIT — erst die Architektur (komplex, wirkt auf alles),
//      dann das UI-Gerüst, erst danach Funktionen. Eine Funktion ohne
//      Grundlage ist nicht "schnell fertig", sondern gar nicht
//      angefangen: sie belegt Kapazität und liefert nichts.
//
//   3. BALLASST — manche Eintraege stiften keinen Wert. Sie zu ziehen
//      kostet Kapazitaet, die an Wichtigerem fehlt. Wer sie liegen
//      laesst, verliert nichts.
//
// SIM-01: Der Backlog ist eine feste, deterministische Liste. Kein
// Zufall, keine Reihenfolge, die sich von Lauf zu Lauf aendert — sonst
// waere das Tutorial nicht wiederholbar.

import 'maschinen_backlog.dart';
import 'projektart.dart';
import 'repo_signal.dart' show sizeFromDiff;

/// Rangstufe einer Anforderung — die Priorisierung des Backlogs.
///
/// Die Reihenfolge der Werte IST die Rangfolge: [muss] ist die
/// dringendste Stufe, [spaeter] die, die in der Realitaet regelmaessig
/// liegen bleibt.
enum Rang {
  muss('Muss', 0),
  soll('Soll', 1),
  kann('Kann', 2),
  spaeter('Später', 3);

  const Rang(this.bezeichnung, this.stufe);

  final String bezeichnung;

  /// Zahlwert fuer Sortierung und Anzeige (kleiner = dringender).
  final int stufe;
}

/// Eine Anforderung im Backlog.
class Anforderung {
  /// Stabiler Schluessel fuer Tests und Wiederholbarkeit.
  final String id;

  /// Der Name, wie er im Spiel sonst auch auftaucht (kein erfundener
  /// Nebenstrang). Auth-Flow, Export-Funktion, Edge-Case Login, ...
  final String titel;

  /// Churn der Anforderung in Zeilen — die Grundlage der Groesse.
  /// Wird mitgehalten, damit die Herkunft der Punkte nachpruefbar ist.
  final int churn;

  /// Prioritaet. Bestimmt, was zuerst in den Sprint gehoert.
  final Rang rang;

  /// Ist das ein Bug (Nacharbeit) oder ein Feature (neuer Wert)?
  final bool istBug;

  /// IDS, die im Sprint liegen muessen, bevor diese Story ziehbar ist.
  /// Leer heisst: sofort ziehbar (Fundament-Stories).
  final List<String> voraussetzungen;

  /// Kurze Begründung der Abhängigkeit — für die Anzeige im Tutorial.
  final String? begruendung;

  /// Ist das eine Fundament-Story? Architektur und UI-Gerüst tragen
  /// spätere Stories und sind deshalb selbst nie abhängig.
  final bool istFundament;

  /// Ballast: ein Eintrag ohne echten Wert. Ziehen kostet Kapazität,
  /// liegen lassen kostet nichts. Bewusst im Backlog, weil jedes echte
  /// Ballast: ein Eintrag ohne echten Wert. Ziehen kostet Kapazität,
  /// liegen lassen kostet nichts. Bewusst im Backlog, weil jedes echte
  /// Backlog solchen Ballast enthält.
  final bool istBallast;

  /// SP-01: Themen-Tag der Story für Code-Reviews und Akademie.
  final String? themenTag;

  const Anforderung({
    required this.id,
    required this.titel,
    required this.churn,
    this.rang = Rang.soll,
    this.istBug = false,
    this.voraussetzungen = const [],
    this.begruendung,
    this.istFundament = false,
    this.istBallast = false,
    this.themenTag,
  });

  /// SP-01: Die anerkannten Themen-Tags für Stories und Aufgaben.
  static const List<String> alleThemenTags = [
    'Bedingungen',
    'Listen',
    'Schleifen',
    'Funktionen',
    'Git Flow',
    'Variablen',
    'Fehler und Tests',
  ];

  /// Das Thema der Story für Code-Reviews und Akademie.
  String get tag => themenTag ?? ermittleThemaTag(titel);

  /// Leitet das Thema aus dem Titel ab, wenn kein explizites Tag vergeben ist.
  static String ermittleThemaTag(String titel) {
    final t = titel.toLowerCase();
    if (t.contains('bug') ||
        t.contains('fehler') ||
        t.contains('flaky') ||
        t.contains('test') ||
        t.contains('audit') ||
        t.contains('sentry')) {
      return 'Fehler und Tests';
    }
    if (t.contains('auth') ||
        t.contains('login') ||
        t.contains('sso') ||
        t.contains('2fa') ||
        t.contains('security') ||
        t.contains('regel') ||
        t.contains('einstellung') ||
        t.contains('bedingung') ||
        t.contains('if')) {
      return 'Bedingungen';
    }
    if (t.contains('git') ||
        t.contains('branch') ||
        t.contains('merge') ||
        t.contains('hotfix') ||
        t.contains('release') ||
        t.contains('ci') ||
        t.contains('architektur')) {
      return 'Git Flow';
    }
    if (t.contains('liste') ||
        t.contains('array') ||
        t.contains('dashboard') ||
        t.contains('report') ||
        t.contains('analytics') ||
        t.contains('suche') ||
        t.contains('mobile')) {
      return 'Listen';
    }
    if (t.contains('schleife') ||
        t.contains('loop') ||
        t.contains('batch') ||
        t.contains('sync') ||
        t.contains('optimierung') ||
        t.contains('perf')) {
      return 'Schleifen';
    }
    if (t.contains('funktion') ||
        t.contains('api') ||
        t.contains('service') ||
        t.contains('webhook') ||
        t.contains('export') ||
        t.contains('calc') ||
        t.contains('berechnung')) {
      return 'Funktionen';
    }
    return 'Variablen';
  }

  /// Story Points aus der Diff-Groesse. S=3, M=5, L=8.
  ///
  /// Fibonacci-artige Spreizung, damit grosse Stories sichtbar teurer
  /// sind als zwei kleine — der klassische Grund, Stories zu schneiden.
  static int punkteFuerSize(int size) => switch (size) {
        1 => 3, // S
        2 => 5, // M
        _ => 8, // L
      };

  /// Eine geaenderte Kopie dieser Anforderung.
  Anforderung kopie({
    String? titel,
    Rang? rang,
    List<String>? voraussetzungen,
    String? themenTag,
  }) =>
      Anforderung(
        id: id,
        titel: titel ?? this.titel,
        churn: churn,
        rang: rang ?? this.rang,
        istBug: istBug,
        voraussetzungen: voraussetzungen ?? this.voraussetzungen,
        begruendung: begruendung,
        istFundament: istFundament,
        istBallast: istBallast,
        themenTag: themenTag ?? this.themenTag,
      );

  /// Als JSON-taugliche Map — fuer den Spielstand. Eine gepflegte oder neu
  /// angelegte Anforderung muss den Round-Trip ueberleben, deshalb tragen
  /// wir den GANZEN Wert (nicht nur die ID): sonst fiele eine Aenderung
  /// beim Wiederherstellen still auf den Katalog zurueck.
  Map<String, Object?> toJson() => {
        'id': id,
        'titel': titel,
        'churn': churn,
        'rang': rang.name,
        'istBug': istBug,
        'voraussetzungen': voraussetzungen,
        'begruendung': begruendung,
        'istFundament': istFundament,
        'istBallast': istBallast,
        'themenTag': themenTag,
      };

  /// Aus einer Map. Robust: fehlende Felder -> Default werte, kein Throw.
  static Anforderung fromJson(Map<String, Object?> json) {
    String asString(Object? v, String fallback) => v is String ? v : fallback;
    int asInt(Object? v, int fallback) =>
        v is int ? v : (v is num ? v.toInt() : fallback);
    bool asBool(Object? v, bool fallback) => v is bool ? v : fallback;
    Rang asRang(Object? v) {
      final name = v is String ? v : '';
      for (final r in Rang.values) {
        if (r.name == name) return r;
      }
      return Rang.soll;
    }

    return Anforderung(
      id: asString(json['id'], ''),
      titel: asString(json['titel'], ''),
      churn: asInt(json['churn'], 0),
      rang: asRang(json['rang']),
      istBug: asBool(json['istBug'], false),
      voraussetzungen: json['voraussetzungen'] is List
          ? [
              for (final e in json['voraussetzungen'] as List)
                if (e is String) e,
            ]
          : const [],
      begruendung:
          json['begruendung'] is String ? json['begruendung'] as String : null,
      istFundament: asBool(json['istFundament'], false),
      istBallast: asBool(json['istBallast'], false),
      themenTag:
          json['themenTag'] is String ? json['themenTag'] as String : null,
    );
  }

  /// Die Groesse (1/2/3) dieser Anforderung — ABGELEITET aus [churn].
  ///
  /// Bewusst ein Getter und kein Feld: ein gespeichertes `size` lief in
  /// einem frueheren Entwurf neben [punkte] her und blieb auf 0 stehen.
  /// Abgeleitet kann es nicht mehr auseinanderlaufen.
  int get size => sizeFromDiff(churn, 0);

  /// Punkte dieser Anforderung, aus derselben Quelle wie [size].
  int get punkte => punkteFuerSize(size);

  /// Groessenkuerzel fuer die Anzeige.
  String get groesse => switch (size) {
        1 => 'S',
        2 => 'M',
        _ => 'L',
      };
}

/// Der Backlog — die echten Anforderungen des Beispielprojekts.
///
/// Punkte (3/5/8) entstehen aus dem Churn, nicht aus Geschmack:
///   * 40 Zeilen   -> S -> 3 P
///   * 100 Zeilen  -> M -> 5 P
///   * 580 Zeilen  -> L -> 8 P
///
/// Die Liste ist ABSICHTLICH groesser als ein Sprint: der Spieler muss
/// priorisieren. Wer alles zieht, ueberzieht den Sprint und bucht das
/// im Review. Und die untere Haelfte ist ehrlich als "spaeter" markiert
/// — so wie in einem echten Projekt.
class Backlog {
  /// Die vollstaendige Liste. Reihenfolge = Vorschlag, nicht Pflicht.
  ///
  /// Zuerst die Fundamente (Architektur, UI-Gerüst), dann die
  /// Funktionen, die darauf aufbauen, dann Ballast.
  static const List<Anforderung> sprint1 = [
    // --- Fundament: muss zuerst stehen ---------------------------------
    Anforderung(
      id: 'architektur',
      titel: 'Architektur entworfen',
      churn: 620, // grosser Entwurf -> L -> 8 P
      rang: Rang.muss,
      istFundament: true,
      themenTag: 'Git Flow',
      begruendung: 'Ohne Architektur steht keine Funktion auf festem Grund. '
          'Die Entscheidung ist komplex und wirkt auf alles Weitere.',
    ),
    Anforderung(
      id: 'ui-geruest',
      titel: 'UI-Geruest',
      churn: 420, // L -> 8 P
      rang: Rang.muss,
      istFundament: true,
      voraussetzungen: ['architektur'],
      themenTag: 'Variablen',
      begruendung: 'Das Interface braucht die Architektur: Navigation, Zustand '
          'und Datenfluss müssen vorher geklärt sein.',
    ),

    // --- Funktionen auf dem Fundament: der Kern des Sprints -----------
    Anforderung(
      id: 'auth-flow',
      titel: 'Auth-Flow',
      churn: 580, // L -> 8 P
      rang: Rang.muss,
      voraussetzungen: ['architektur'],
      themenTag: 'Bedingungen',
      begruendung: 'Braucht das Datenmodell und die Sicherheitsgrenzen '
          'aus der Architektur.',
    ),
    Anforderung(
      id: 'export-funktion',
      titel: 'Export-Funktion',
      churn: 170, // M -> 5 P
      rang: Rang.soll,
      voraussetzungen: ['architektur'],
      themenTag: 'Funktionen',
      begruendung: 'Setzt auf dem Datenmodell auf.',
    ),
    Anforderung(
      id: 'dashboard',
      titel: 'Dashboard',
      churn: 240, // M -> 5 P
      rang: Rang.soll,
      voraussetzungen: ['ui-geruest'],
      themenTag: 'Listen',
      begruendung: 'Braucht das UI-Gerüst: Layout und Komponenten.',
    ),
    Anforderung(
      id: 'einstellungen',
      titel: 'Einstellungen',
      churn: 130, // M -> 5 P
      rang: Rang.kann,
      voraussetzungen: ['ui-geruest'],
      themenTag: 'Bedingungen',
      begruendung: 'Braucht das UI-Gerüst für Formulare und Validierung.',
    ),

    // --- Nacharbeit / Bugs ---------------------------------------------
    Anforderung(
      id: 'alt-bug',
      titel: 'Alt-Bug entdeckt',
      churn: 95, // M -> 5 P
      rang: Rang.muss,
      istBug: true,
      voraussetzungen: ['architektur'],
      themenTag: 'Fehler und Tests',
      begruendung: 'Der Alt-Bug sitzt in der Datenschicht — er ist erst '
          'nach dem Architektur-Entwurf greifbar.',
    ),
    Anforderung(
      id: 'edge-case-login',
      titel: 'Edge-Case Login',
      churn: 45, // S -> 3 P
      rang: Rang.soll,
      istBug: true,
      voraussetzungen: ['auth-flow'],
      themenTag: 'Bedingungen',
      begruendung: 'Den Randfall kann man erst prüfen, wenn der '
          'Auth-Flow steht.',
    ),
    Anforderung(
      id: 'flaky-test',
      titel: 'Flaky Test',
      churn: 40, // S -> 3 P
      rang: Rang.soll,
      istBug: true,
      voraussetzungen: ['ui-geruest'],
      themenTag: 'Fehler und Tests',
      begruendung: 'Der wackelige Test entsteht im UI-Gerüst.',
    ),
    Anforderung(
      id: 'ci-entflakt',
      titel: 'CI entflakt',
      churn: 40, // S -> 3 P
      rang: Rang.kann,
      istBug: true,
      themenTag: 'Git Flow',
    ),

    // --- Nachrangiges: kann warten ------------------------------------
    Anforderung(
      id: 'onboarding-text',
      titel: 'Onboarding-Text',
      churn: 90, // M -> 5 P
      rang: Rang.kann,
      themenTag: 'Variablen',
    ),
    Anforderung(
      id: 'abhaengigkeiten',
      titel: 'Abhängigkeiten aktualisiert',
      churn: 100, // M -> 5 P
      rang: Rang.kann,
      themenTag: 'Git Flow',
    ),
    Anforderung(
      id: 'suchfunktion',
      titel: 'Suchfunktion',
      churn: 260, // M -> 5 P
      rang: Rang.spaeter,
      voraussetzungen: ['ui-geruest'],
      themenTag: 'Schleifen',
      begruendung: 'Baut auf dem UI-Gerüst auf — kommt nach Sprint 1.',
    ),
    Anforderung(
      id: 'mehrsprachig',
      titel: 'Mehrsprachigkeit',
      churn: 340, // M -> 5 P
      rang: Rang.spaeter,
      voraussetzungen: ['ui-geruest'],
      themenTag: 'Variablen',
      begruendung: 'Braucht stabile Texte im UI-Gerüst.',
    ),
    Anforderung(
      id: 'report-versand',
      titel: 'Report-Versand',
      churn: 210, // M -> 5 P
      rang: Rang.spaeter,
      voraussetzungen: ['export-funktion'],
      themenTag: 'Funktionen',
      begruendung: 'Baut auf der Export-Funktion auf.',
    ),
    Anforderung(
      id: 'mobile-app',
      titel: 'Mobile App',
      churn: 540, // L -> 8 P
      rang: Rang.spaeter,
      voraussetzungen: ['ui-geruest'],
      begruendung: 'Ein zweiter Client — nicht in Sprint 1.',
    ),

    // --- Ballast: kostet Kapazitaet, bringt nichts --------------------
    Anforderung(
      id: 'impressum',
      titel: 'Rechtschreibung Impressum',
      churn: 20, // S -> 3 P
      rang: Rang.spaeter,
      istBallast: true,
    ),
    Anforderung(
      id: 'logo',
      titel: 'Altes Logo ersetzen',
      churn: 15, // S -> 3 P
      rang: Rang.spaeter,
      istBallast: true,
    ),
    Anforderung(
      id: 'emojis',
      titel: 'Emojis im Chat',
      churn: 25, // S -> 3 P
      rang: Rang.spaeter,
      istBallast: true,
    ),
  ];

  /// Folge-Stories fuer Sprints nach Sprint 1.
  /// Bietet genug Nachschub fuer ein vollstaendiges Quartal (und Verzug).
  static const List<Anforderung> folgeStories = [
    Anforderung(
      id: 'performance',
      titel: 'Performance-Optimierung',
      churn: 120, // M -> 5 P
      rang: Rang.muss,
      voraussetzungen: ['architektur'],
      begruendung: 'Baut auf der Kernarchitektur auf.',
    ),
    Anforderung(
      id: 'api-erweiterung',
      titel: 'REST-API v2',
      churn: 450, // L -> 8 P
      rang: Rang.muss,
      voraussetzungen: ['auth-flow'],
      begruendung: 'Schnittstelle auf Basis des Auth-Flows.',
    ),
    Anforderung(
      id: 'security-hardening',
      titel: 'Security-Audit Fixes',
      churn: 110, // M -> 5 P
      rang: Rang.muss,
      voraussetzungen: ['architektur'],
      begruendung: 'Sicherheits-Haertung der Kernkomponenten.',
    ),
    Anforderung(
      id: 'cloud-sync',
      titel: 'Cloud-Sync & Backup',
      churn: 130, // M -> 5 P
      rang: Rang.soll,
      voraussetzungen: ['export-funktion'],
      begruendung: 'Synchronisation auf Basis der Export-Funktion.',
    ),
    Anforderung(
      id: 'reporting-v2',
      titel: 'Erweitertes Reporting',
      churn: 500, // L -> 8 P
      rang: Rang.soll,
      voraussetzungen: ['dashboard'],
      begruendung: 'Umfassende Berichte im Dashboard.',
    ),
    Anforderung(
      id: 'dark-mode',
      titel: 'Dark Mode UI',
      churn: 50, // S -> 3 P
      rang: Rang.kann,
      voraussetzungen: ['ui-geruest'],
      begruendung: 'Optische Theme-Unterstuetzung im UI-Geruest.',
    ),
    Anforderung(
      id: 'audit-logging',
      titel: 'Audit-Logging',
      churn: 90, // M -> 5 P
      rang: Rang.soll,
      voraussetzungen: ['architektur'],
      begruendung: 'Revisionssicheres Logging für Compliance.',
    ),
    Anforderung(
      id: 'auto-tests',
      titel: 'Automatisierte E2E Tests',
      churn: 140, // M -> 5 P
      rang: Rang.muss,
      voraussetzungen: ['ui-geruest'],
      begruendung: 'Ende-zu-Ende-Tests auf UI-Ebene.',
    ),
    Anforderung(
      id: 'db-migration',
      titel: 'DB-Migration & Indizierung',
      churn: 480, // L -> 8 P
      rang: Rang.muss,
      voraussetzungen: ['architektur'],
      begruendung: 'Datenbank-Performance und Schema-Migration.',
    ),
    Anforderung(
      id: 'notification-service',
      titel: 'Push-Benachrichtigungen',
      churn: 150, // M -> 5 P
      rang: Rang.soll,
      voraussetzungen: ['dashboard'],
      begruendung: 'Benachrichtigungszentrale im Dashboard.',
    ),
    Anforderung(
      id: 'analytics',
      titel: 'Nutzungs-Analytics',
      churn: 95, // M -> 5 P
      rang: Rang.kann,
      voraussetzungen: ['dashboard'],
      begruendung: 'Datensparsame Nutzungsstatistiken.',
    ),
    Anforderung(
      id: 'refactoring-kern',
      titel: 'Core-Refactoring',
      churn: 100, // M -> 5 P
      rang: Rang.soll,
      voraussetzungen: ['architektur'],
      begruendung: 'Aufräumen von technischer Schuld im Kern.',
    ),
    Anforderung(
      id: 'multi-mandant',
      titel: 'Mandantenfähigkeit',
      churn: 550, // L -> 8 P
      rang: Rang.spaeter,
      voraussetzungen: ['auth-flow'],
      begruendung: 'Trennung für mehrere Unternehmenskunden.',
    ),
    Anforderung(
      id: 'webhook-service',
      titel: 'Webhooks & Integrationen',
      churn: 160, // M -> 5 P
      rang: Rang.soll,
      voraussetzungen: ['export-funktion'],
      begruendung: 'Echtzeit-Anbindung externer Systeme.',
    ),
    Anforderung(
      id: 'offline-modus',
      titel: 'Offline-Modus',
      churn: 510, // L -> 8 P
      rang: Rang.spaeter,
      voraussetzungen: ['ui-geruest'],
      begruendung: 'Lokaler Cache für unterbrechungsfreies Arbeiten.',
    ),
    Anforderung(
      id: 'sre-monitoring',
      titel: 'SRE-Monitoring & Alerting',
      churn: 120, // M -> 5 P
      rang: Rang.muss,
      voraussetzungen: ['architektur'],
      begruendung: 'Frühwarnsystem für Störungen.',
    ),
    Anforderung(
      id: 'graphql-api',
      titel: 'GraphQL Gateway',
      churn: 460, // L -> 8 P
      rang: Rang.soll,
      voraussetzungen: ['auth-flow'],
      begruendung: 'Flexible Datenabfragen für Frontends.',
    ),
    Anforderung(
      id: 'sso-login',
      titel: 'SSO / SAML Login',
      churn: 490, // L -> 8 P
      rang: Rang.soll,
      voraussetzungen: ['auth-flow'],
      begruendung: 'Enterprise Single Sign-On.',
    ),
    Anforderung(
      id: 'billing-integration',
      titel: 'Stripe Billing & Invoicing',
      churn: 140, // M -> 5 P
      rang: Rang.muss,
      voraussetzungen: ['export-funktion'],
      begruendung: 'Automatisierte Rechnungsstellung.',
    ),
    Anforderung(
      id: 'audit-compliance',
      titel: 'SOC2 Compliance Logging',
      churn: 130, // M -> 5 P
      rang: Rang.soll,
      voraussetzungen: ['architektur'],
      begruendung: 'Sicherheitsnachweise für Großkunden.',
    ),
    Anforderung(
      id: 'accessibility',
      titel: 'Barrierefreiheit (a11y)',
      churn: 110, // M -> 5 P
      rang: Rang.kann,
      voraussetzungen: ['ui-geruest'],
      begruendung: 'WCAG-Konformität für alle Nutzer.',
    ),
    Anforderung(
      id: 'i18n-erweiterung',
      titel: 'Lokalisierung (FR/ES)',
      churn: 90, // M -> 5 P
      rang: Rang.kann,
      voraussetzungen: ['ui-geruest'],
      begruendung: 'Sprachpakete für internationale Märkte.',
    ),
    Anforderung(
      id: 'search-v2',
      titel: 'Elasticsearch-Integration',
      churn: 470, // L -> 8 P
      rang: Rang.soll,
      voraussetzungen: ['architektur'],
      begruendung: 'Schnelle Volltextsuche über alle Daten.',
    ),
    Anforderung(
      id: 'rate-limiting',
      titel: 'API Rate Limiting',
      churn: 80, // M -> 5 P
      rang: Rang.muss,
      voraussetzungen: ['architektur'],
      begruendung: 'Schutz gegen Überlastung und Missbrauch.',
    ),
    Anforderung(
      id: 'cdn-setup',
      titel: 'CDN Asset Distribution',
      churn: 45, // S -> 3 P
      rang: Rang.soll,
      voraussetzungen: ['ui-geruest'],
      begruendung: 'Schnellere Ladezeiten durch Edge-Server.',
    ),
    Anforderung(
      id: 'caching-redis',
      titel: 'Redis Session & Query Cache',
      churn: 150, // M -> 5 P
      rang: Rang.muss,
      voraussetzungen: ['architektur'],
      begruendung: 'Entlastung der primären Datenbank.',
    ),
    Anforderung(
      id: 'gdpr-delete',
      titel: 'DSGVO Datenlöschung & Export',
      churn: 120, // M -> 5 P
      rang: Rang.muss,
      voraussetzungen: ['architektur'],
      begruendung: 'Rechtssichere Umsetzung von Betroffenenrechten.',
    ),
    Anforderung(
      id: 'two-factor-auth',
      titel: '2FA Zwei-Faktor-Authentifizierung',
      churn: 480, // L -> 8 P
      rang: Rang.muss,
      voraussetzungen: ['auth-flow'],
      begruendung: 'Erhöhte Kontosicherheit per TOTP.',
    ),
    Anforderung(
      id: 'audit-trail-export',
      titel: 'Audit Trail PDF-Export',
      churn: 100, // M -> 5 P
      rang: Rang.soll,
      voraussetzungen: ['export-funktion'],
      begruendung: 'Nachweisdokumentation für Prüfer.',
    ),
    Anforderung(
      id: 'api-doc-swagger',
      titel: 'OpenAPI / Swagger Dokumentation',
      churn: 50, // S -> 3 P
      rang: Rang.soll,
      voraussetzungen: ['architektur'],
      begruendung: 'Interaktive Dokumentation für Entwickler.',
    ),
    Anforderung(
      id: 'data-import-wizard',
      titel: 'Daten-Import Assistent',
      churn: 520, // L -> 8 P
      rang: Rang.soll,
      voraussetzungen: ['ui-geruest'],
      begruendung: 'Bequemer CSV/JSON-Import für Neukunden.',
    ),
    Anforderung(
      id: 'notification-preferences',
      titel: 'Benachrichtigungs-Einstellungen',
      churn: 95, // M -> 5 P
      rang: Rang.kann,
      voraussetzungen: ['ui-geruest'],
      begruendung: 'Granulare E-Mail- und Push-Optionen.',
    ),
    Anforderung(
      id: 'batch-processing',
      titel: 'Asynchrone Batch-Verarbeitung',
      churn: 140, // M -> 5 P
      rang: Rang.muss,
      voraussetzungen: ['architektur'],
      begruendung: 'Hintergrundjobs für rechenintensive Aufgaben.',
    ),
    Anforderung(
      id: 'health-checks',
      titel: 'Readiness & Health Checks',
      churn: 40, // S -> 3 P
      rang: Rang.soll,
      voraussetzungen: ['architektur'],
      begruendung: 'Automatische Zustandsprüfung im Betrieb.',
    ),
    Anforderung(
      id: 'dashboard-widgets',
      titel: 'Anpassbare Dashboard-Widgets',
      churn: 530, // L -> 8 P
      rang: Rang.kann,
      voraussetzungen: ['dashboard'],
      begruendung: 'Personalisierbare KPI-Kacheln.',
    ),
    Anforderung(
      id: 'auto-scaling-config',
      titel: 'Auto-Scaling Konfiguration',
      churn: 85, // M -> 5 P
      rang: Rang.soll,
      voraussetzungen: ['architektur'],
      begruendung: 'Dynamische Lastanpassung der Server.',
    ),
    Anforderung(
      id: 'session-management',
      titel: 'Session-Invalidierung & Timeout',
      churn: 90, // M -> 5 P
      rang: Rang.muss,
      voraussetzungen: ['auth-flow'],
      begruendung: 'Automatischer Logout bei Inaktivität.',
    ),
    Anforderung(
      id: 'error-tracking-sentry',
      titel: 'Sentry Error Reporting',
      churn: 45, // S -> 3 P
      rang: Rang.soll,
      voraussetzungen: ['ui-geruest'],
      begruendung: 'Echtzeit-Fehlererfassung im Frontend.',
    ),
    Anforderung(
      id: 'load-testing-suite',
      titel: 'Lasttest-Suite (k6)',
      churn: 110, // M -> 5 P
      rang: Rang.soll,
      voraussetzungen: ['architektur'],
      begruendung: 'Stresstests vor großen Releases.',
    ),
    Anforderung(
      id: 'responsive-mobile-web',
      titel: 'Mobile Web Optimierung',
      churn: 510, // L -> 8 P
      rang: Rang.soll,
      voraussetzungen: ['ui-geruest'],
      begruendung: 'Flüssige Bedienung auf Smartphone-Browsern.',
    ),
  ];

  /// Erzeugt fortlaufende Wartungs-Stories fuer Folgesprints, falls der Backlog
  /// erschoepft ist.
  static List<Anforderung> wartungsStories(int sprintNummer) => [
        Anforderung(
          id: 'wartung-$sprintNummer',
          titel: 'Wartung & Support $sprintNummer',
          churn: 120, // 5 P
          rang: Rang.muss,
          begruendung: 'Laufende Systempflege und Bug-Bereinigung.',
        ),
        Anforderung(
          id: 'refactor-$sprintNummer',
          titel: 'Refactoring $sprintNummer',
          churn: 450, // 8 P
          rang: Rang.muss,
          begruendung: 'Code-Hygiene und Abbau technischer Schuld.',
        ),
        Anforderung(
          id: 'tests-$sprintNummer',
          titel: 'Test-Automatisierung $sprintNummer',
          churn: 130, // 5 P
          rang: Rang.soll,
          begruendung: 'Stabilisierung der Regressionstests.',
        ),
        Anforderung(
          id: 'perf-$sprintNummer',
          titel: 'Performance-Tuning $sprintNummer',
          churn: 480, // 8 P
          rang: Rang.soll,
          begruendung: 'Laufzeitoptimierung und Skalierbarkeit.',
        ),
      ];

  /// Alle regulaeren Anforderungen fuer Software.
  static List<Anforderung> get alle => [...sprint1, ...folgeStories];

  /// Gesamtumfang des Backlogs in Story Points.
  static int get gesamtPunkte =>
      sprint1.fold(0, (summe, a) => summe + a.punkte);

  /// Punkte der Features (neuer Wert) bzw. Bugs (Nacharbeit).
  static int punkteVon({required bool istBug}) => sprint1
      .where((a) => a.istBug == istBug)
      .fold(0, (summe, a) => summe + a.punkte);

  /// Punkte je Rangstufe — zeigt, wie viel wirklich liegen bleiben muss.
  static int punkteVonRang(Rang rang) => sprint1
      .where((a) => a.rang == rang)
      .fold(0, (summe, a) => summe + a.punkte);

  /// Punkte des Ballasts (Wert = 0).
  static int get ballastPunkte => sprint1
      .where((a) => a.istBallast)
      .fold(0, (summe, a) => summe + a.punkte);

  /// Die Anforderung zu einer [id] — oder null.
  static Anforderung? finde(String id) {
    for (final a in sprint1) {
      if (a.id == id) return a;
    }
    for (final a in folgeStories) {
      if (a.id == id) return a;
    }
    if (id.startsWith('wartung-') ||
        id.startsWith('refactor-') ||
        id.startsWith('tests-') ||
        id.startsWith('perf-')) {
      final teile = id.split('-');
      if (teile.length >= 2) {
        final nr = int.tryParse(teile.last);
        if (nr != null) {
          for (final a in wartungsStories(nr)) {
            if (a.id == id) return a;
          }
        }
      }
    }
    return null;
  }

  /// Ist [a] ziehbar, wenn [imSprint] schon gezogen wurde?
  ///
  /// Ziehbar heisst: alle Voraussetzungen liegen im Sprint. Eine
  /// Fundament-Story ohne Voraussetzungen ist immer ziehbar.
  static bool ziehbar(Anforderung a, Iterable<String> imSprint) {
    if (a.voraussetzungen.isEmpty) return true;
    final vorhanden = imSprint.toSet();
    return a.voraussetzungen.every(vorhanden.contains);
  }

  /// Welche Voraussetzungen fehlen [a] noch?
  static List<String> fehlendeVoraussetzungen(
      Anforderung a, Iterable<String> imSprint) {
    final vorhanden = imSprint.toSet();
    return a.voraussetzungen.where((v) => !vorhanden.contains(v)).toList();
  }
}

/// Der geplante Sprint 1: was der Spieler gezogen hat.
///
/// Bewusst ein eigener, kleiner Zustand: die Planung ist eine ENTSCHEIDUNG
/// des Spielers, kein abgeleiteter Wert. Sie wird am Tag 10 im Review
/// gegen das tatsaechliche Ergebnis gehalten.
class SprintPlan {
  /// Die Sprint-Nummer (1-basiert). Sie steht im Urteil, damit eine
  /// Planungs-Zeile den RICHTIGEN Sprint nennt — nicht immer "Sprint 1".
  final int nummer;

  /// Laenge des Sprints in Tagen (Standard 10 = zwei Arbeitswochen).
  final int sprintTage;

  /// Die Projektart — sie bestimmt, WELCHER Backlog geplant wird.
  /// Software hat ein Fundament, eine Maschine drei. Die Planungslogik
  /// (Kapazitaet, Abhaengigkeit, Urteil) bleibt dieselbe.
  final Projektart art;

  /// Kapazitaet je Tag in Story Points. GEMESSEN: Sprint 1 traegt 41 P
  /// bei 10 Tagen in der echten Generatorverteilung. 3.2 P/Tag ist die
  /// gemessene Groesse — bei 10 Tagen also ~32 P. Sie waechst mit, statt
  /// als feste Zahl zu veralten, sobald die Sprintlaenge sich aendert.
  static const double kapazitaetProTag = 3.2;

  /// TW-BRUECKE: die Kapazitaet je Tag aus der GEWAEHLTEN Besetzung.
  ///
  /// null = KEINE Wahl getroffen: es gilt unveraendert der gemessene
  /// Standardwert [kapazitaetProTag] (3.2). Das ist die wichtigste
  /// Eigenschaft dieses Feldes — der bestehende Spielpfad OHNE Teamwahl
  /// bleibt bitgleich, damit die gemessenen Balancing-Groessen und die
  /// Guards sich nicht still verschieben.
  ///
  /// Ist der Wert gesetzt, hat der Spieler im Start-Dialog eine Besetzung
  /// gewaehlt, und die Kapazitaet wandert mit dieser Wahl mit (siehe
  /// [teamKapazitaetProTag]). Eine schwaecher besetzte oder in der
  /// Einarbeitung steckende Mannschaft liefert dann sichtbar weniger.
  final double? kapazitaetProTagOverride;

  /// Die gezogenen Anforderungen (in Zieh-Reihenfolge).
  final List<Anforderung> gezogen;

  /// Ein optionaler Backlog-Override. Der Planungs-Zyklus reicht hier den
  /// gefilterten Product Backlog herein: fertig abgenommene Stories fallen
  /// heraus, zurueckgewanderte (unfertige) sind wieder da. Bleibt er null,
  /// gilt der volle Backlog der Projektart.
  final List<Anforderung>? backlogOverride;

  /// Vollstaendig fertiggestellte Stories frueherer Sprints.
  /// Ermoeglicht das Erfuellen von Voraussetzungen ueber Sprintgrenzen hinweg.
  final Set<String> erledigt;

  const SprintPlan({
    this.nummer = 1,
    this.sprintTage = 10,
    this.art = Projektart.software,
    this.gezogen = const [],
    this.backlogOverride,
    this.kapazitaetProTagOverride,
    this.erledigt = const {},
  });

  /// Der Backlog dieser Projektart — oder der gefilterte Product Backlog,
  /// wenn einer hereingereicht wurde.
  List<Anforderung> get backlog => backlogOverride ?? BacklogQuelle.fuer(art);

  /// Findet eine Position im Backlog dieser Projektart.
  Anforderung? finde(String id) => BacklogQuelle.finde(art, id);

  /// Die wirksame Tageskapazitaet: die gewahlte Besetzung, sonst der
  /// gemessene Standardwert. Ohne Wahl bleibt es exakt 3.2.
  double get kapazitaetProTagWirksam =>
      kapazitaetProTagOverride ?? kapazitaetProTag;

  /// Kapazitaet des Sprints in Punkten.
  int get kapazitaet => (sprintTage * kapazitaetProTagWirksam).floor();

  /// Summe der gezogenen Punkte.
  int get gezogenePunkte => gezogen.fold(0, (s, a) => s + a.punkte);

  /// Die IDs der gezogenen Anforderungen.
  List<String> get gezogeneIds => gezogen.map((a) => a.id).toList();

  /// Punkte, die auf Ballast entfallen — investierte Kapazitaet ohne Wert.
  int get ballastPunkte =>
      gezogen.where((a) => a.istBallast).fold(0, (s, a) => s + a.punkte);

  /// Wie weit der Sprint ueberladen ist (0 = im Rahmen).
  int get ueberladung => gezogenePunkte - kapazitaet;

  /// True, wenn mehr gezogen wurde als Kapazitaet da ist.
  bool get ueberladen => ueberladung > 0;

  /// Auslastung in Prozent (kann > 100 sein).
  int get auslastungProzent =>
      kapazitaet == 0 ? 0 : (gezogenePunkte / kapazitaet * 100).round();

  /// Punkte, die auf Stories entfallen, deren Voraussetzungen NICHT im
  /// Sprint liegen und nicht frueher abgeschlossen wurden.
  int get punkteOhneGrundlage => gezogen
      .where((a) => !Backlog.ziehbar(a, [...gezogeneIds, ...erledigt]))
      .fold(0, (s, a) => s + a.punkte);

  /// True, wenn mindestens eine Story ohne Grundlage im Sprint liegt.
  bool get hatFehlendeGrundlage => punkteOhneGrundlage > 0;

  /// Kann [a] in diesen Sprint gezogen werden?
  bool kannZiehen(Anforderung a) =>
      Backlog.ziehbar(a, [...gezogeneIds, ...erledigt]);

  SprintPlan mitZug(Anforderung a) => SprintPlan(
        nummer: nummer,
        sprintTage: sprintTage,
        art: art,
        gezogen: [...gezogen, a],
        backlogOverride: backlogOverride,
        kapazitaetProTagOverride: kapazitaetProTagOverride,
        erledigt: erledigt,
      );

  SprintPlan ohneZug(String id) => SprintPlan(
        nummer: nummer,
        sprintTage: sprintTage,
        art: art,
        gezogen: gezogen.where((a) => a.id != id).toList(),
        backlogOverride: backlogOverride,
        kapazitaetProTagOverride: kapazitaetProTagOverride,
        erledigt: erledigt,
      );

  /// Ersetzt eine bereits GEZOGENE Anforderung durch ihre geaenderte Fassung.
  ///
  /// Anforderungen pflegen heisst: Titel kuerzen, Punkte justieren,
  /// Prioritaet umhaengen — auch waehrend sie schon im Sprint liegen. Die
  /// Aenderung wirkt sofort auf Kapazitaet und Urteil, weil [gezogen] die
  /// neue Fassung traegt. Ist die Story (noch) nicht gezogen, bleibt der
  /// Plan unveraendert — die Aenderung gehoert dann in den Product Backlog.
  SprintPlan ersetze(Anforderung neu) => SprintPlan(
        nummer: nummer,
        sprintTage: sprintTage,
        art: art,
        gezogen: [
          for (final a in gezogen)
            if (a.id == neu.id) neu else a,
        ],
        backlogOverride: backlogOverride,
        kapazitaetProTagOverride: kapazitaetProTagOverride,
        erledigt: erledigt,
      );

  /// Ersetzt eine Anforderung im Product Backlog dieses Plans — ueber einen
  /// [backlogOverride]. So kann das Project Backlog gepflegt werden, ohne die
  /// gezogenen Stories anzutasten; eine bereits gezogene Fassung wird
  /// mitgezogen, damit Sprint und Vorrat nicht auseinanderlaufen.
  SprintPlan ersetzeImBacklog(Anforderung neu) => SprintPlan(
        nummer: nummer,
        sprintTage: sprintTage,
        art: art,
        gezogen: [
          for (final a in gezogen)
            if (a.id == neu.id) neu else a,
        ],
        backlogOverride: [
          for (final a in backlog)
            if (a.id == neu.id) neu else a,
        ],
        kapazitaetProTagOverride: kapazitaetProTagOverride,
        erledigt: erledigt,
      );

  /// Setzt einen neuen Product Backlog (nach dem Review). Der Zug-Stand
  /// bleibt; nur die Auswahl darunter aendert sich.
  SprintPlan mitBacklog(List<Anforderung> neu, {Set<String>? erledigt}) =>
      SprintPlan(
        nummer: nummer,
        sprintTage: sprintTage,
        art: art,
        gezogen: gezogen,
        backlogOverride: neu,
        kapazitaetProTagOverride: kapazitaetProTagOverride,
        erledigt: erledigt ?? this.erledigt,
      );

  /// Verschiebt die Prioritaet um eine Stufe (Rangstufe). Klemmen an den
  /// Enden: [Rang.muss] kennt kein "dringender", [Rang.spaeter] kein
  /// "spaeter". Ist es die erste/lastte Stufe, gibt es einen neuen Plan mit
  /// demselben Inhalt zurueck — kein Fehler, nur keine Aenderung.
  SprintPlan mitRang(String id, {required bool hoch}) {
    final a = finde(id);
    if (a == null) return this;
    final stufe =
        (a.rang.stufe + (hoch ? -1 : 1)).clamp(0, Rang.values.length - 1);
    final neu = Rang.values.firstWhere((r) => r.stufe == stufe);
    if (neu == a.rang) return this;
    return ersetzeImBacklog(a.kopie(rang: neu));
  }

  /// START-04: Ein Vorschlag — fuellt den Sprint auf etwa 85 % der
  /// Kapazitaet, Muss vor Soll vor Kann vor Spaeter. Ballast bleibt draussen,
  /// Voraussetzungen werden respektiert (mehrere Durchlaeufe, damit Ketten
  /// wie "UI-Geruest nach Architektur" auch dann ziehen, wenn die
  /// Voraussetzung erst im naechsten Rangstufen-Durchlauf dran ist).
  /// Deterministisch (SIM-01): kein Zufall — gleiche Eingabe, gleicher Plan.
  SprintPlan vorschlag() {
    final ziel = (kapazitaet * 0.85).floor();
    final sortiert = [...backlog]..sort((a, b) {
        final r = a.rang.stufe.compareTo(b.rang.stufe);
        if (r != 0) return r;
        if (a.istFundament != b.istFundament) return a.istFundament ? -1 : 1;
        return a.titel.compareTo(b.titel);
      });
    var plan = SprintPlan(
      nummer: nummer,
      sprintTage: sprintTage,
      art: art,
      backlogOverride: backlogOverride,
      kapazitaetProTagOverride: kapazitaetProTagOverride,
      erledigt: erledigt,
    );
    var verbraucht = 0;
    var geaendert = true;
    while (geaendert) {
      geaendert = false;
      for (final a in sortiert) {
        if (plan.gezogeneIds.contains(a.id)) continue;
        if (a.istBallast) continue;
        if (verbraucht + a.punkte > ziel) continue;
        if (!plan.kannZiehen(a)) continue;
        plan = plan.mitZug(a);
        verbraucht += a.punkte;
        geaendert = true;
      }
    }
    return plan;
  }

  /// Deutsche Kurzfassung fuer das Review am Tag 10.
  ///
  /// Reihenfolge der Aussage: erst die fehlende Grundlage (harter Fehler),
  /// dann der Ballast (verschenkter Wert), dann die Ueberladung (weicher
  /// Fehler), sonst das Lob.
  String get urteil {
    if (hatFehlendeGrundlage) {
      return 'Sprint $nummer auf falscher Grundlage: '
          '$punkteOhneGrundlage P ohne Voraussetzung';
    }
    if (ballastPunkte > 0) {
      return 'Sprint $nummer mit Ballast: $ballastPunkte P ohne Wert';
    }
    if (ueberladen) {
      return 'Sprint $nummer überzogen: $gezogenePunkte/$kapazitaet Punkte';
    }
    return 'Sprint $nummer im Rahmen: $gezogenePunkte/$kapazitaet Punkte';
  }
}
