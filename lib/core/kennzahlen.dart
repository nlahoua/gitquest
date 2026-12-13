// DSH-01: Ein Name je Kennzahl — zentraler, headless Kennzahl-Katalog im Kern.
//
// Jede Kennzahl hat genau einen Namen, einen Kurznamen, einen Symbol-Schlüssel,
// eine Einheit und eine dreiteilige Erklärung (Was / Wie / Warum) sowie einen
// optionalen Richt-/Zielwert. Alle Ansichten, Chips und Rollen-Dashboards
// beziehen sich auf diesen Katalog.
//
// „Reputation (Ruf)" und „Team-Stimmung" sind strikt getrennte Kennzahlen:
// kein Chip „Moral" zeigt `reputation`.

/// Die drei Ampelstufen für Kennzahlen und Rollen-Kernfragen (DSH-02 / DSH-03).
enum AmpelStufe {
  gut('Gut'),
  warnung('Warnung'),
  kritisch('Kritisch');

  final String label;
  const AmpelStufe(this.label);
}

/// Definition einer einzelnen Kennzahl im zentralen Katalog (DSH-01).
class KennzahlDefinition {
  /// Stabiler Schlüssel, z. B. `kapital`, `reichweite`, `qualitaet`.
  final String id;

  /// Eindeutiger Anzeigename der Kennzahl.
  final String name;

  /// Kompakter Name für schmale Kacheln und Kopfzeile.
  final String kurzname;

  /// Symbol-Kennung (headless, wird im UI auf Material-Icons abgebildet).
  final String symbolName;

  /// Einheit der Kennzahl (z. B. `€`, `/100`, `Tage`, `%`, `P`).
  final String einheit;

  /// Klartext: Was ist das?
  final String was;

  /// Klartext: Wie ändert es sich?
  final String wie;

  /// Klartext: Warum zählt es?
  final String warum;

  /// Bekannter Ziel- oder Grenzwert im Spiel (DSH-05).
  final String? zielText;

  const KennzahlDefinition({
    required this.id,
    required this.name,
    required this.kurzname,
    required this.symbolName,
    required this.einheit,
    required this.was,
    required this.wie,
    required this.warum,
    this.zielText,
  });
}

/// Der vollständige, headless Kennzahl-Katalog (DSH-01).
abstract final class KennzahlKatalog {
  static const Map<String, KennzahlDefinition> alle = {
    'firmenwert': KennzahlDefinition(
      id: 'firmenwert',
      name: 'Firmenwert',
      kurzname: 'Firmenwert',
      symbolName: 'trending_up',
      einheit: '€',
      was: 'Was deine Firma heute wert wäre: Eigenkapital plus der Wert '
          'von Ruf und Qualität.',
      wie: 'Er steigt mit Kapital, Reputation und Qualität und sinkt mit '
          'Schulden. Eine gute Firma ist mehr wert als ihr Kontostand.',
      warum: 'Am Firmenwert siehst du den Gesamterfolg — nicht nur, ob '
          'gerade Geld da ist.',
      zielText: 'Steigend über Startwert',
    ),
    'kapital': KennzahlDefinition(
      id: 'kapital',
      name: 'Kapital',
      kurzname: 'Kasse',
      symbolName: 'wallet',
      einheit: '€',
      was: 'Das Geld auf dem Firmenkonto. Tagesfixkosten, Hürden und '
          'Zeremonien gehen davon ab, Merges und Aufträge kommen dazu.',
      wie: 'Fällt das Kapital unter null, ist die Firma insolvent — dann '
          'musst du retten (Kredit, Umfang kürzen) oder schließen.',
      warum: 'Kapital ist dein Puffer. Wer Puffer einplant, übersteht '
          'Störungen, ohne zu straucheln.',
      zielText: 'Ziel ≥ 20.000 €',
    ),
    'schulden': KennzahlDefinition(
      id: 'schulden',
      name: 'Schulden',
      kurzname: 'Schulden',
      symbolName: 'account_balance',
      einheit: '€',
      was:
          'Geliehenes Geld und aufgelaufene Verpflichtungen, die Zinsen kosten.',
      wie: 'Zinsen kosten jeden Tag Geld. Retros, saubere Planung und Tilgung '
          'bauen Schulden wieder ab.',
      warum: 'Schulden fressen deinen Gewinn, auch wenn du gerade nichts '
          'falsch machst.',
      zielText: 'Limit: 0 € zum Abschluss',
    ),
    'reputation': KennzahlDefinition(
      id: 'reputation',
      name: 'Reputation',
      kurzname: 'Ruf',
      symbolName: 'verified',
      einheit: '/100',
      was: 'Wie gut dein Ruf am Markt ist (0 bis 100 Punkte).',
      wie: 'Steigt mit gelieferten Merges und gelungenen Reviews, sinkt '
          'bei Hürden, Audits und Ausfällen.',
      warum: 'Ein guter Ruf bringt bessere Aufträge und senkt die '
          'Fixkosten — er ist ein zinsloses Kapital.',
      zielText: 'Ziel ≥ 60/100',
    ),
    'qualitaet': KennzahlDefinition(
      id: 'qualitaet',
      name: 'Qualität',
      kurzname: 'Qualität',
      symbolName: 'shield',
      einheit: '/100',
      was: 'Wie sauber und stabil das Produkt gebaut ist (0 bis 100).',
      wie: 'Sinkt bei Nacharbeit und Hürden, steigt mit Zeremonien, '
          'Reviews und sauberer Architektur.',
      warum: 'Saubere Arbeit fängt Störungen auf. Für den Sieg sind '
          'mindestens 58 Punkte nötig.',
      zielText: 'Ziel ≥ 58/100',
    ),
    'stimmung': KennzahlDefinition(
      id: 'stimmung',
      name: 'Team-Stimmung',
      kurzname: 'Stimmung',
      symbolName: 'mood',
      einheit: '/100',
      was: 'Wie belastbar und motiviert das Team im Arbeitsalltag ist.',
      wie: 'Hängt von Arbeitslast, offenen Fehlern, Verzug und Team-Pflege '
          'ab — getrennt vom Ruf am Markt.',
      warum:
          'Gute Team-Stimmung verhindert Ausfälle und hält das Tempo stabil.',
      zielText: 'Ziel ≥ 60/100',
    ),
    'sterne_ziele': KennzahlDefinition(
      id: 'sterne_ziele',
      name: 'Sterne & Ziele',
      kurzname: 'Ziele',
      symbolName: 'star',
      einheit: 'Sterne',
      was:
          'Wie viele der Quartalsziele und Erfolgssterne aktuell erreicht sind.',
      wie:
          'Steigt, sobald Kapital-, Qualitäts- und Terminziele erfüllt werden.',
      warum: 'Zeigt auf einen Blick, ob die Firma auf Siegkurs liegt.',
      zielText: 'Ziel: 3/3 Ziele',
    ),
    'verzug': KennzahlDefinition(
      id: 'verzug',
      name: 'Verzug',
      kurzname: 'Verzug',
      symbolName: 'schedule',
      einheit: 'Tage',
      was: 'Wie viele Tage das Projekt hinter dem geplanten Termin liegt.',
      wie: 'Wächst durch ungelöste Hürden und schnelle Abkürzungen.',
      warum:
          'Über 20 % Verzug gefährdet den Sieg; über 50 % führt zum Abbruch.',
      zielText: 'Limit ≤ 20 % der Periode',
    ),
    'kundenlaune': KennzahlDefinition(
      id: 'kundenlaune',
      name: 'Kundenlaune',
      kurzname: 'Kunde',
      symbolName: 'handshake',
      einheit: '/100',
      was: 'Wie zufrieden der Auftraggeber mit Lieferung und Qualität ist.',
      wie:
          'Steigt mit pünktlichen Merges und Reviews, fällt bei Bugs und Verzug.',
      warum:
          'Ein unzufriedener Kunde kürzt Zahlungen oder bricht das Projekt ab.',
      zielText: 'Ziel ≥ 55/100',
    ),
    'marktrennen': KennzahlDefinition(
      id: 'marktrennen',
      name: 'Marktrennen',
      kurzname: 'Markt',
      symbolName: 'emoji_events',
      einheit: '€',
      was:
          'Dein Vorsprung oder Rückstand beim Firmenwert gegenüber dem Rivalen.',
      wie:
          'Vergleicht deinen aktuellen Firmenwert mit dem Tempo des Wettbewerbers.',
      warum: 'Zeigt, ob deine Strategie am Markt besteht.',
      zielText: 'Vor dem Rivalen liegen',
    ),
    'reichweite': KennzahlDefinition(
      id: 'reichweite',
      name: 'Reichweite',
      kurzname: 'Reichweite',
      symbolName: 'hourglass_bottom',
      einheit: 'Tage',
      was:
          'Wie viele Tage die Kasse beim aktuellen Netto-Verbrauch noch reicht.',
      wie:
          'Berechnet sich aus Kassenbestand geteilt durch die tägliche Burn-Rate.',
      warum: 'Unter 5 Tagen Reichweite droht unmittelbare Zahlungsunfähigkeit.',
      zielText: 'Sicher ab ≥ 15 Tagen',
    ),
    'ergebnis': KennzahlDefinition(
      id: 'ergebnis',
      name: 'Ergebnis',
      kurzname: 'Ergebnis',
      symbolName: 'assessment',
      einheit: '€',
      was: 'Der wirtschaftliche Gewinn oder Verlust der laufenden Partie.',
      wie: 'Umsatz aus Lieferungen und Abnahmen abzüglich aller Kosten.',
      warum: 'Nur ein Projekt im Plus kann am Ende gewinnen.',
      zielText: 'Ziel > 0 € (im Plus)',
    ),
    'forderungen': KennzahlDefinition(
      id: 'forderungen',
      name: 'Offene Forderungen',
      kurzname: 'Forderungen',
      symbolName: 'receipt_long',
      einheit: '€',
      was: 'Bereits erarbeitete Leistungen, deren Zahlung noch aussteht.',
      wie:
          'Entstehen durch Fortschritt im Sprint und fließen beim Review in die Kasse.',
      warum: 'Hohe Forderungen bei leerer Kasse zeigen eine Liquiditätslücke.',
      zielText: 'Im Review abrechnen',
    ),
    'kosten_je_punkt': KennzahlDefinition(
      id: 'kosten_je_punkt',
      name: 'Kosten vs. Preis je Punkt',
      kurzname: '€/Punkt',
      symbolName: 'price_check',
      einheit: '€/P',
      was:
          'Was ein gelieferter Story Point in der Herstellung kostet im Vergleich zum Erlös.',
      wie:
          'Sinkt durch gute Auslastung und Automatisierung, steigt bei Leerlauf.',
      warum:
          'Liegen die Kosten je Punkt über dem Erlös, macht jeder Sprint Verlust.',
      zielText: 'Kosten < Erlös je Punkt',
    ),
    'sprint_punkte': KennzahlDefinition(
      id: 'sprint_punkte',
      name: 'Sprint-Punkte',
      kurzname: 'Sprint-P.',
      symbolName: 'speed',
      einheit: 'P',
      was: 'Geplante und gelieferte Story Points im aktuellen Sprint.',
      wie:
          'Werden im Sprint-Planning gezogen und durch tägliche Arbeit abgeschlossen.',
      warum: 'Maßstab für den Lieferfortschritt des Sprints.',
      zielText: '70–95 % Kapazität',
    ),
    'auslastung': KennzahlDefinition(
      id: 'auslastung',
      name: 'Auslastung',
      kurzname: 'Auslastung',
      symbolName: 'donut_large',
      einheit: '%',
      was:
          'Verhältnis von geplanten Story Points zur verfügbaren Team-Kapazität.',
      wie: 'Steigt mit gezogenen Anforderungen im Sprint-Planning.',
      warum: 'Über 100 % Auslastung führt zu Überlastung, Fehlern und Verzug.',
      zielText: 'Optimal: 75–95 %',
    ),
    'release_termin': KennzahlDefinition(
      id: 'release_termin',
      name: 'Release-Termin',
      kurzname: 'Release',
      symbolName: 'event_available',
      einheit: 'Tag',
      was: 'Der prognostizierte Abschlusstag des Projekts inklusive Verzug.',
      wie:
          'Verschiebt sich nach hinten, wenn Hürden oder Nacharbeit Tage kosten.',
      warum: 'Zeigt dem COO sofort, wann das Projekt tatsächlich fertig wird.',
      zielText: 'Im geplanten Rahmen',
    ),
    'huerden': KennzahlDefinition(
      id: 'huerden',
      name: 'Hürden',
      kurzname: 'Hürden',
      symbolName: 'warning',
      einheit: '',
      was: 'Eingetretene Störungen und verlorene Arbeitstage im Projekt.',
      wie:
          'Entstehen durch Risiken im Projektverlauf; gute Qualität dämpft sie.',
      warum: 'Hürden sind der Haupttreiber für Verzug und ungeplante Kosten.',
      zielText: 'Durch Vorsorge minimieren',
    ),
    'teamleistung': KennzahlDefinition(
      id: 'teamleistung',
      name: 'Teamleistung',
      kurzname: 'Leistung',
      symbolName: 'bolt',
      einheit: 'P/Tag',
      was: 'Effektiver Durchsatz des Teams in Story Points pro Spieltag.',
      wie: 'Hängt von Besetzung, Einarbeitung, KI-Stufe und Tech-Debt ab.',
      warum: 'Bestimmt, wie viel Umfang ein Sprint realistisch schafft.',
      zielText: 'Ziel ≥ 3,0 P/Tag',
    ),
    'tech_debt': KennzahlDefinition(
      id: 'tech_debt',
      name: 'Tech-Debt',
      kurzname: 'Tech-Debt',
      symbolName: 'build_circle',
      einheit: '€',
      was: 'Technische Schuld durch schnelle Abkürzungen und fehlende Pflege.',
      wie:
          'Wächst bei riskanten Entscheidungen, sinkt durch Refactoring und Retros.',
      warum:
          'Hohe technische Schuld bremst das Team und erhöht die Fehlerrate.',
      zielText: 'Limit < 1.500 €',
    ),
    'offene_bugs': KennzahlDefinition(
      id: 'offene_bugs',
      name: 'Offene Bugs',
      kurzname: 'Bugs',
      symbolName: 'bug_report',
      einheit: '',
      was: 'Bekannte, noch nicht behobene Fehler im Produkt.',
      wie:
          'Entstehen bei Merges ohne Schutznetz, sinken durch Bugfixes und Reviews.',
      warum:
          'Ab 3 offenen Bugs wird die CI-Pipeline rot; für den Sieg sind ≤ 4 erlaubt.',
      zielText: 'Limit ≤ 4 (CI grün < 3)',
    ),
    'ci_status': KennzahlDefinition(
      id: 'ci_status',
      name: 'CI-Status',
      kurzname: 'CI',
      symbolName: 'check_circle',
      einheit: '',
      was:
          'Zustand der automatischen Build- und Test-Pipeline (grün oder rot).',
      wie: 'Wird rot bei zu vielen offenen Bugs oder fehlerhaften Merges.',
      warum: 'Eine rote Pipeline blockiert saubere Releases.',
      zielText: 'Grün',
    ),
    'reverts': KennzahlDefinition(
      id: 'reverts',
      name: 'Reverts',
      kurzname: 'Reverts',
      symbolName: 'undo',
      einheit: '',
      was: 'Zurückgerollte Änderungen nach fehlerhaften Auslieferungen.',
      wie: 'Steigt bei Notfall-Rollbacks; erfordert anschließend einen Hotfix.',
      warum: 'Jeder Revert kostet Zeit, Vertrauen und verzögert Funktionen.',
      zielText: 'Ziel: 0 offene Reverts',
    ),
    'review_quote': KennzahlDefinition(
      id: 'review_quote',
      name: 'Review-Quote',
      kurzname: 'Reviews',
      symbolName: 'rate_review',
      einheit: '%',
      was: 'Anteil der Änderungen, die durch ein Code-Review geprüft wurden.',
      wie: 'Steigt durch gelöste Code-Reviews und aktive Review-Teamregeln.',
      warum:
          'Hohe Review-Quote fängt Bugs ab, bevor sie in die Produktion gelangen.',
      zielText: 'Ziel ≥ 75 %',
    ),
    'meilensteine': KennzahlDefinition(
      id: 'meilensteine',
      name: 'Meilensteine & Abnahmen',
      kurzname: 'Abnahmen',
      symbolName: 'flag',
      einheit: '',
      was: 'Abgeschlossene Sprints und Kunden-Reviews im Verhältnis zum Plan.',
      wie: 'Steigt mit jedem erfolgreich abgenommenen Sprint-Review.',
      warum: 'Sichert Zahlungseingänge und Vertrauen beim Auftraggeber.',
      zielText: 'Alle Sprint-Reviews halten',
    ),
    'kundenforderungen': KennzahlDefinition(
      id: 'kundenforderungen',
      name: 'Kundenforderungen',
      kurzname: 'Kundenwunsch',
      symbolName: 'record_voice_over',
      einheit: '',
      was: 'Offene Muss-Anforderungen und dringende Erwartungen des Kunden.',
      wie:
          'Sinkt, wenn Muss-Stories im Sprint geliefert und abgenommen werden.',
      warum:
          'Unerfüllte Muss-Anforderungen verhindern die erfolgreiche Abnahme.',
      zielText: 'Muss-Stories zuerst',
    ),
    'besetzung': KennzahlDefinition(
      id: 'besetzung',
      name: 'Besetzung',
      kurzname: 'Teamgröße',
      symbolName: 'groups',
      einheit: 'Köpfe',
      was: 'Anzahl und Rollenverteilung der Mitarbeitenden im Projektteam.',
      wie: 'Ändert sich durch Aufstocken oder Verkleinern im Bereich Team.',
      warum: 'Bestimmt sowohl die tägliche Schlagkraft als auch die Fixkosten.',
      zielText: 'Passend zum Projektumfang',
    ),
    'einarbeitung': KennzahlDefinition(
      id: 'einarbeitung',
      name: 'Einarbeitung',
      kurzname: 'Onboarding',
      symbolName: 'person_add',
      einheit: 'Köpfe',
      was:
          'Neue Teammitglieder, die sich aktuell noch in der Einarbeitung befinden.',
      wie:
          'Jede Aufstockung braucht einige Tage, bis volle Produktivität erreicht ist.',
      warum:
          'Während der Einarbeitung kostet neues Personal Geld, bremst aber kurzfristig.',
      zielText: 'Frühzeitig einplanen',
    ),
    'team_aenderungen': KennzahlDefinition(
      id: 'team_aenderungen',
      name: 'Team-Änderungen',
      kurzname: 'Umbau',
      symbolName: 'swap_horiz',
      einheit: '',
      was: 'Anzahl der Aufstockungen und Abgänge im laufenden Projekt.',
      wie: 'Steigt bei jeder Personaländerung während der Sprints.',
      warum: 'Häufiger Team-Umbau bringt Unruhe in die Sprint-Planung.',
      zielText: 'Ruhige Teamstruktur',
    ),
    'weiterbildung': KennzahlDefinition(
      id: 'weiterbildung',
      name: 'Weiterbildung',
      kurzname: 'Schulung',
      symbolName: 'school',
      einheit: 'Stufe',
      was: 'Fortbildungsstand und gelöste Lernaufgaben des Teams.',
      wie:
          'Steigt durch Weiterbildungs-Entscheidungen, Code-Reviews und Akademie.',
      warum:
          'Geschulte Teams machen weniger Fehler und lösen schwierige Aufgaben schneller.',
      zielText: 'Kontinuierlich ausbauen',
    ),
    'akademie_stand': KennzahlDefinition(
      id: 'akademie_stand',
      name: 'Akademie-Stand',
      kurzname: 'Akademie',
      symbolName: 'workspace_premium',
      einheit: 'XP',
      was: 'Gesammelte Erfahrungspunkte und Lernstufe in der Akademie.',
      wie: 'Steigt durch Tagesaufgaben, Lernpfad-Übungen und Freischaltungen.',
      warum:
          'Dokumentiert deinen persönlichen Lernfortschritt über alle Partien.',
      zielText: 'Tagesaufgabe nutzen',
    ),
    'roadmap_fundament': KennzahlDefinition(
      id: 'roadmap_fundament',
      name: 'Roadmap & Fundament',
      kurzname: 'Fundament',
      symbolName: 'foundation',
      einheit: '%',
      was:
          'Anteil der erledigten Architektur- und Fundament-Bausteine im Backlog.',
      wie:
          'Steigt, wenn zuerst die Grundsteine vor den Fachfunktionen gebaut werden.',
      warum: 'Funktionen ohne Fundament erzeugen Nacharbeit und Ausfälle.',
      zielText: 'Fundament vor Funktion',
    ),
    'backlog_muss': KennzahlDefinition(
      id: 'backlog_muss',
      name: 'Backlog (Muss/Fundament)',
      kurzname: 'Backlog',
      symbolName: 'list_alt',
      einheit: 'Stories',
      was: 'Noch offene Muss-Anforderungen im Product Backlog.',
      wie:
          'Sinkt, wenn priorisierte Muss-Stories in Sprints gezogen und geliefert werden.',
      warum:
          'Der Product Owner verantwortet, dass das Wichtigste zuerst gebaut wird.',
      zielText: 'Alle Muss-Stories liefern',
    ),
    'sprintziel': KennzahlDefinition(
      id: 'sprintziel',
      name: 'Sprintziel',
      kurzname: 'Sprintziel',
      symbolName: 'track_changes',
      einheit: '%',
      was:
          'Fortschritt des aktuellen Sprints auf dem Weg zum geplanten Sprintziel.',
      wie:
          'Steigt mit jedem abgeschlossenen Tag und gelieferten Ticket im Sprint.',
      warum: 'Zeigt frühzeitig, ob der Sprint sein Versprechen hält.',
      zielText: '100 % bis Sprintende',
    ),
    'schaetzgenauigkeit': KennzahlDefinition(
      id: 'schaetzgenauigkeit',
      name: 'Schätzgenauigkeit',
      kurzname: 'Schätzung',
      symbolName: 'straighten',
      einheit: '%',
      was:
          'Übereinstimmung zwischen geschätzten Story Points und tatsächlichem Aufwand.',
      wie:
          'Verbessert sich durch Planning Poker und Erfahrung aus abgeschlossenen Sprints.',
      warum: 'Gute Schätzungen verhindern Überbuchung und Leckagen im Sprint.',
      zielText: 'Ziel ≥ 80 %',
    ),
    'zeremonien_heute': KennzahlDefinition(
      id: 'zeremonien_heute',
      name: 'Zeremonien heute',
      kurzname: 'Zeremonien',
      symbolName: 'event',
      einheit: '',
      was:
          'Anstehende und gehaltene Scrum-Termine (Planning, Daily, Review, Retro).',
      wie: 'Werden im Kalender und am Sprint-Start/-Ende durchgeführt.',
      warum:
          'Gehaltene Zeremonien heben Qualität und bauen technische Schuld ab.',
      zielText: 'Keine Retro auslassen',
    ),
    'team_regeln': KennzahlDefinition(
      id: 'team_regeln',
      name: 'Team-Regeln',
      kurzname: 'Regeln',
      symbolName: 'rule',
      einheit: 'aktiv',
      was: 'Eingestellte Arbeitsregeln des Teams für Merges, Bugs und Reviews.',
      wie: 'Werden im Bereich Team › Regeln umgeschaltet.',
      warum: 'Steuern den täglichen Kompromiss zwischen Tempo und Sorgfalt.',
      zielText: 'Zur Projektphase passend',
    ),
    'bug_alter': KennzahlDefinition(
      id: 'bug_alter',
      name: 'Bug-Alter',
      kurzname: 'Bug-Alter',
      symbolName: 'history_toggle_off',
      einheit: 'Tage',
      was: 'Geschätzte Liegezeit offener Fehler im Bestand.',
      wie:
          'Wächst, solange offene Bugs unbehoben über mehrere Tage liegen bleiben.',
      warum: 'Alte Bugs sind deutlich teurer zu beheben als frische.',
      zielText: 'Limit ≤ 3 Tage',
    ),
    'pipelines': KennzahlDefinition(
      id: 'pipelines',
      name: 'Pipelines',
      kurzname: 'Pipelines',
      symbolName: 'account_tree',
      einheit: '',
      was: 'Durchläufe und Erfolgsquote der Integrations-Pipelines.',
      wie: 'Steigt mit jedem Merge und automatisierten Testlauf.',
      warum: 'Stabile Pipelines halten den Weg in die Produktion frei.',
      zielText: 'Stabil grün',
    ),
    'releases': KennzahlDefinition(
      id: 'releases',
      name: 'Releases',
      kurzname: 'Releases',
      symbolName: 'rocket_launch',
      einheit: '',
      was: 'Vorbereitete und ausgelieferte Produkt-Releases.',
      wie:
          'Werden in Werkzeuge › Integration › Branches geschnitten und freigegeben.',
      warum: 'Nur ausgelieferte Releases bringen dem Kunden echten Nutzen.',
      zielText: 'Regelmäßig ausliefern',
    ),
    'hotfix': KennzahlDefinition(
      id: 'hotfix',
      name: 'Hotfix-Status',
      kurzname: 'Hotfix',
      symbolName: 'healing',
      einheit: '',
      was:
          'Offene Notfall-Korrekturen nach einem Revert oder Produktionsfehler.',
      wie: 'Wird über einen Hotfix-Branch in der Integration behoben.',
      warum: 'Ein offener Revert muss per Hotfix geschlossen werden.',
      zielText: 'Sofort beheben',
    ),
    'incidents': KennzahlDefinition(
      id: 'incidents',
      name: 'Incidents (Betrieb)',
      kurzname: 'Incidents',
      symbolName: 'monitor_heart',
      einheit: '',
      was: 'Störfälle im laufenden Betrieb aus Qualitätsmängeln und Reverts.',
      wie: 'Sinkt durch hohe Produktqualität, grüne CI und saubere Releases.',
      warum: 'Betriebsstörungen kosten Ruf und binden Entwicklerkapazität.',
      zielText: '0 aktive Incidents',
    ),
    'architektur_raetsel': KennzahlDefinition(
      id: 'architektur_raetsel',
      name: 'Architektur-Reviews',
      kurzname: 'Arch.-Reviews',
      symbolName: 'architecture',
      einheit: '',
      was: 'Gelöste Code- und Architektur-Prüfungen im Projektverlauf.',
      wie: 'Steigt mit jedem erfolgreich beantworteten Code-Review.',
      warum: 'Verhindert strukturelle Fehler direkt beim Merge.',
      zielText: 'Alle Anfragen prüfen',
    ),
    'board_karten': KennzahlDefinition(
      id: 'board_karten',
      name: 'Eigene Board-Karten',
      kurzname: 'Board-Karten',
      symbolName: 'view_kanban',
      einheit: 'Karten',
      was: 'Aktive Aufgabenkarten im laufenden Sprint-Board.',
      wie: 'Werden im Sprint-Planning gezogen und täglich abgearbeitet.',
      warum: 'Zeigt Entwicklerinnen und Entwicklern den konkreten Tagesfokus.',
      zielText: 'Fokus halten (WIP klein)',
    ),
    'merge_requests': KennzahlDefinition(
      id: 'merge_requests',
      name: 'Merge Requests',
      kurzname: 'Merges',
      symbolName: 'merge_type',
      einheit: 'PRs',
      was: 'Zusammengeführte Feature-Branches im Projekt.',
      wie: 'Steigt mit jedem abgeschlossenen Feature-Merge.',
      warum: 'Jeder saubere Merge liefert sichtbaren Produktfortschritt.',
      zielText: 'Kontinuierlich mergen',
    ),
    'review_anfragen': KennzahlDefinition(
      id: 'review_anfragen',
      name: 'Review-Anfragen',
      kurzname: 'Review offen',
      symbolName: 'find_in_page',
      einheit: 'offen',
      was: 'Offene Code-Review-Anfragen aus frisch gemergten Features.',
      wie:
          'Entstehen nach Feature-Merges und werden im Reiter Code-Review gelöst.',
      warum: 'Ein gelöstes Review verhindert einen Bug im Produkt.',
      zielText: '0 offene Anfragen',
    ),
    'aufgabe_des_tages': KennzahlDefinition(
      id: 'aufgabe_des_tages',
      name: 'Aufgabe des Tages',
      kurzname: 'Tagesaufgabe',
      symbolName: 'today',
      einheit: '',
      was: 'Die tägliche Lern- und Code-Herausforderung in der Akademie.',
      wie:
          'Wird einmal pro Tag in der Akademie oder über das Code-Review gelöst.',
      warum:
          'Trainiert Mustererkennung für sauberen Code und hält die Serie aufrecht.',
      zielText: 'Heute erledigen',
    ),
    'lernpfad': KennzahlDefinition(
      id: 'lernpfad',
      name: 'Lernpfad',
      kurzname: 'Lernpfad',
      symbolName: 'route',
      einheit: 'Stufe',
      was:
          'Deine aktuelle Lernstufe und freigeschaltete Themen in der Akademie.',
      wie: 'Steigt durch Einstufungstest und gelöste Übungsaufgaben.',
      warum: 'Passt die Schwierigkeit der Aufgaben an deinen Kenntnisstand an.',
      zielText: 'Nächste Stufe erreichen',
    ),
    'wiederholungsstapel': KennzahlDefinition(
      id: 'wiederholungsstapel',
      name: 'Wiederholungsstapel',
      kurzname: 'Stapel',
      symbolName: 'layers',
      einheit: 'Karten',
      was:
          'Gemerkte Aufgaben aus früheren Fehlversuchen zum gezielten Wiederholen.',
      wie:
          'Wächst bei falschen Antworten und leert sich durch korrektes Wiederholen.',
      warum: 'Gezieltes Wiederholen schließt Wissenslücken dauerhaft.',
      zielText: 'Stapel auf 0 abbauen',
    ),
    'hardware_meilensteine': KennzahlDefinition(
      id: 'hardware_meilensteine',
      name: 'Hardware-Meilensteine',
      kurzname: 'Prototypen',
      symbolName: 'precision_manufacturing',
      einheit: 'Muster',
      was:
          'Fortschritt der Konstruktions-, Muster- und Integrationsstufen (Maschinen-/Anlagenbau).',
      wie: 'Steigt mit gelieferten Fundament- und Integrationsbausteinen.',
      warum:
          'Späte Änderungen an Hardware sind um ein Vielfaches teurer als in Software.',
      zielText: 'Muster fristgerecht prüfen',
    ),
    'zulassung_stand': KennzahlDefinition(
      id: 'zulassung_stand',
      name: 'Zulassung & Nachweise',
      kurzname: 'Zulassung',
      symbolName: 'verified_user',
      einheit: '%',
      was:
          'Vollständigkeit der regulatorischen Dokumentation und Prüfungen (Medizintechnik).',
      wie:
          'Steigt mit hoher Qualität, sauberem Review-Nachweis und erledigten Fundamenten.',
      warum:
          'Ohne Zulassungsnachweis darf ein Medizinprodukt nicht ausgeliefert werden.',
      zielText: '100 % Nachweiskette',
    ),
  };

  /// Liefert die Definition zu [id] oder `null`, falls unbekannt.
  static KennzahlDefinition? fuer(String id) => alle[id];

  /// Prüft, ob eine Kennzahl-ID im Katalog existiert.
  static bool existiert(String id) => alle.containsKey(id);
}
