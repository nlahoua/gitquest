// TAB-02: Die Untertabs je Prozessphase — reine Daten, kein Flutter.
//
// WOZU DIESE DATEI GIBT ES
//   Die Werkzeug-Reiter waren bislang reine Dekoration (Kommentar #95):
//   `anmutungFuer(stil, phase)` lieferte fuer ALLE sechs Phasen dieselben
//   vier Titel — nur der Stil tauschte sie aus. Damit war kein Reiter
//   antippbar und kein Reiter trug eigene Daten. TAB-02 kehrt das um:
//   Jede Phase hat einen FESTEN Satz Untertabs (Schluessel + Titel), der
//   Stil tauscht nur die Beschriftung (TAB-02, Abschnitt 5). Der Schluessel
//   ist die stabile Identitaet — er traegt den Key des Untertabs in der
//   Oberflaeche (`Key('integration-branches')`) und bleibt ueber alle Stile
//   und ueber die Partie hinweg gleich.
//
// REINER KERN: keine Flutter-Imports, kein `Random`, kein `DateTime.now()`.

import 'prozess.dart';

/// Ein Untertab eines Werkzeugs.
///
/// [schluessel] ist der stabile Slug (z. B. `branches`); [titel] die
/// Standard-Beschriftung. Der Stil darf nur [titel] tauschen — nie den
/// Schluessel, die Anzahl oder die Reihenfolge (TAB-02).
class WerkzeugUntertab {
  final String schluessel;
  final String titel;

  const WerkzeugUntertab(this.schluessel, this.titel);
}

/// TAB-02: Die verbindliche Belegung je Phase (Abschnitt 5, „Soll-Belegung“).
///
/// Schluessel sind global eindeutig (kein Untertab erscheint in zwei
/// Werkzeugen — TAB-02-Abnahme). Die Beschriftung ist der neutrale
/// Standard; Stil-Ueberschreibungen liegen in der Darstellungsschicht
/// (`tool_skin.dart`), nicht hier.
const Map<ProzessPhase, List<WerkzeugUntertab>> werkzeugUntertabs = {
  ProzessPhase.planung: [
    WerkzeugUntertab('backlog', 'Backlog'),
    WerkzeugUntertab('sprint', 'Sprint'),
    WerkzeugUntertab('schaetzung', 'Schätzung'),
    WerkzeugUntertab('roadmap', 'Roadmap'),
  ],
  ProzessPhase.entwicklung: [
    WerkzeugUntertab('board', 'Board'),
    WerkzeugUntertab('pullRequests', 'Pull Requests'),
    WerkzeugUntertab('codeReview', 'Code-Review'),
    WerkzeugUntertab('techDebt', 'Tech-Debt'),
  ],
  ProzessPhase.integration: [
    WerkzeugUntertab('pipeline', 'Pipeline'),
    WerkzeugUntertab('versionsverlauf', 'Versionen'),
    WerkzeugUntertab('branches', 'Branches'),
    WerkzeugUntertab('releases', 'Releases'),
  ],
  ProzessPhase.betrieb: [
    WerkzeugUntertab('status', 'Status'),
    WerkzeugUntertab('incidents', 'Incidents'),
    WerkzeugUntertab('bugs', 'Bugs'),
    WerkzeugUntertab('deployments', 'Deployments'),
  ],
  ProzessPhase.kommunikation: [
    WerkzeugUntertab('posteingang', 'Posteingang'),
    WerkzeugUntertab('kunde', 'Kunde'),
    WerkzeugUntertab('team', 'Intern'),
    WerkzeugUntertab('markt', 'Markt'),
  ],
  ProzessPhase.finanz: [
    WerkzeugUntertab('uebersicht', 'Übersicht'),
    WerkzeugUntertab('guv', 'GuV'),
    WerkzeugUntertab('bilanz', 'Bilanz'),
    WerkzeugUntertab('geldfluss', 'Geldfluss'),
    WerkzeugUntertab('investitionen', 'Investitionen'),
  ],
};
