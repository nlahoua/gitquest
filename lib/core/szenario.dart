// GP-RET-06: Die Szenario-Bibliothek.
//
// Vier Szenarien, die die vorhandenen Module (Kunde, Vertrag, Team,
// Zulassung) tatsaechlich ins Spiel holen — statt sie brach liegen zu
// lassen. Ein Szenario ist eine benannte Startkonfiguration MIT Charakter:
// eine Projektart, ein Kundenauftrag, ein Vertragsmodell und ein Team.
//
// Bewusst Flutter-frei und deterministisch: aus derselben Kennung folgt
// dieselbe Konfiguration (SIM-01). Die UI zeigt nur an.

import 'kunde.dart';
import 'projektart.dart';
import 'scrum.dart';
import 'team.dart';
import 'vertrag.dart';

/// Ein Szenario: der Rahmen, in dem gespielt wird.
class Szenario {
  final String id;
  final String titel;
  final String beschreibung;

  /// Die Projektart — bestimmt Backlog und Oekonomie.
  final Projektart art;

  /// Die Projektperiode in Tagen.
  final int projektTage;

  /// Das Startkapital.
  final double startKapital;

  /// Die Anzahlung bei Vertragsstart.
  final double anzahlung;

  /// Das Abrechnungsmodell (Festpreis / Aufwand / Mischung).
  final Abrechnungsart abrechnung;

  /// Die Team-Strategie.
  final Teamstrategie team;

  /// Was das Szenario lehrt — ein Satz.
  final String lehre;

  const Szenario({
    required this.id,
    required this.titel,
    required this.beschreibung,
    required this.art,
    required this.projektTage,
    required this.startKapital,
    this.anzahlung = 0.0,
    required this.abrechnung,
    required this.team,
    required this.lehre,
  });

  /// Der Kundenauftrag zu diesem Szenario — aus dem echten Katalog.
  Auftrag get auftrag => Kunde.fuer(art, projektTage);

  /// Der Vertrag zu diesem Szenario — Rollen aus dem echten Katalog.
  Vertrag get vertrag => Vertrag(
        art: art,
        abrechnung: abrechnung,
        team: Teamkatalog.fuer(team, art, projektTage: projektTage)
            .mitglieder
            .map((m) => m.rolle)
            .toList(),
      );

  /// Der Scrum-Plan (Kalender) des Szenarios.
  ScrumPlan get plan => ScrumPlan.fuer(projektTage);
}

/// Der Katalog der Szenarien. Reihenfolge = Anzeige-Reihenfolge.
class SzenarioKatalog {
  static const List<Szenario> alle = [
    Szenario(
      id: 'erstes-produkt',
      titel: 'Erstes Produkt',
      beschreibung: 'Ein kleines Software-Projekt mit festem Preis. Der '
          'Klassiker: der Umfang steht, das Risiko trägt die Firma.',
      art: Projektart.software,
      projektTage: 90,
      startKapital: 10000,
      anzahlung: 8000,
      abrechnung: Abrechnungsart.festpreis,
      team: Teamstrategie.stabil,
      lehre: 'Bei Festpreis zahlt jede Stunde Mehrarbeit die Firma.',
    ),
    Szenario(
      id: 'wachstum',
      titel: 'Wachstum',
      beschreibung: 'Software nach Aufwand, mit günstigem Startkapital. '
          'Fleiß zahlt sich aus — bis der Kunde den Deckel zieht.',
      art: Projektart.software,
      projektTage: 90,
      startKapital: 6000,
      abrechnung: Abrechnungsart.aufwand,
      team: Teamstrategie.realistisch,
      lehre: 'Nach Aufwand lohnt Fleiß — bis zum Deckel.',
    ),
    Szenario(
      id: 'maschinenbau',
      titel: 'Die Maschine',
      beschreibung: 'Ein physisches Produkt: Chassis, Elektronik und '
          'Aktorik. Teurer, langsamer — aber ein höherer Stückerlös.',
      art: Projektart.maschine,
      projektTage: 120,
      startKapital: 25000,
      abrechnung: Abrechnungsart.mischung,
      team: Teamstrategie.realistisch,
      lehre: 'Ein physischer Defekt kostet mehr als ein Codefehler.',
    ),
    Szenario(
      id: 'anlage',
      titel: 'Die Anlage',
      beschreibung: 'Aufstellen und BETREIBEN. Das Gerät wird fast zum '
          'Selbstkostenpreis abgegeben — das Geld kommt aus dem Betrieb.',
      art: Projektart.anlage,
      projektTage: 150,
      startKapital: 40000,
      abrechnung: Abrechnungsart.festpreis,
      team: Teamstrategie.stabil,
      lehre: 'Wer den Bestand gross macht, verdient nach dem Aufbau.',
    ),
    Szenario(
      id: 'medizinprodukt',
      titel: 'Zulassung',
      beschreibung: 'Ein Medizinprodukt: die Behörde entscheidet, nicht '
          'der Kunde. Ohne Freigabe kein Betrieb.',
      art: Projektart.medizinprodukt,
      projektTage: 180,
      startKapital: 60000,
      abrechnung: Abrechnungsart.aufwand,
      team: Teamstrategie.stabil,
      lehre: 'Ohne Zulassung ist Betrieb verboten — egal wie gut die Technik.',
    ),
  ];

  /// Findet ein Szenario anhand seiner Kennung.
  static Szenario? nachId(String id) {
    for (final s in alle) {
      if (s.id == id) return s;
    }
    return null;
  }

  /// Das Einstiegs-Szenario (das erste).
  static Szenario get einstieg => alle.first;
}
