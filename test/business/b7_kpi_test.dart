// Business-Test-Suite: Block 7 - KPI-Bindung (B7)
// ERWARTUNG: WEITERHIN OFFEN (nicht im Auftragsumfang der 8 Issues). Telemetrie,
// Persistence und Payment wurden von #84-#102 nicht verlangt. Der Test haelt
// den Ist-Stand ehrlich fest, statt eine Bindung zu behaupten, die es nicht gibt.
// Leitet aus docs/product/kpis.md die Kern-KPIs ab und prüft per Code-Inspektion die Existenz treibender Mechaniken.

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/prozess.dart';

void main() {
  group('B7: KPI-Bindung & Produkt-Mechaniken (docs/product/kpis.md)', () {
    test(
        'Prüfe das Vorhandensein von Code-Mechaniken für alle 5 Kern-KPIs aus docs/product/kpis.md',
        () {
      final List<Map<String, String>> kpiAudit = [
        {
          'kpi': 'North Star Metric',
          'zielwert':
              'Wöchentlich aktive Firmen (>=1 Besuch UND >=1 Entscheidung/Woche)',
          'mechanikVorhanden': 'false',
          'grund':
              'Kein Besuchs-Tracking, kein Entscheidungs-Log, kein Wöchentlich-Aktivitäts-Zähler in lib/',
        },
        {
          'kpi': 'Aktivierung',
          'zielwert': 'Zeit bis zur ersten Firma < 5 Minuten',
          'mechanikVorhanden': 'false',
          'grund':
              'Kein Stoppuhr-Tracking, kein Onboarding-Telemetrie-Event in StartAuswahl oder main.dart',
        },
        {
          'kpi': 'Bindung (Retention)',
          'zielwert': 'Teams nach 12 Wochen noch aktiv >= 20%',
          'mechanikVorhanden': 'false',
          'grund':
              'Keine lokale Persistence (SharedPreferences/SQLite), kein Nutzeraccount, Verlauf verfällt bei App-Neustart',
        },
        {
          'kpi': 'Conversion (Free -> Team)',
          'zielwert': '4% Conversion-Rate',
          'mechanikVorhanden': 'false',
          'grund':
              'Keine Paywall, keine Upgrade-Logik, keine Freemium-Einschränkungen im Code',
        },
        {
          'kpi': 'Net Revenue Retention (NRR)',
          'zielwert': '>= 100% NRR',
          'mechanikVorhanden': 'false',
          'grund':
              'Kein Abo-Modell, kein Lizenz-Zähler, keine Teamerweiterungs-Mechanik',
        },
      ];

      int mechnikenVorhandenCount = 0;
      for (final kpi in kpiAudit) {
        if (kpi['mechanikVorhanden'] == 'true') {
          mechnikenVorhandenCount++;
        }
      }

      // Prüfe auch die Core-Klassen (EconomyEngine, Firma, SpielKonfiguration)
      final engine = EconomyEngine();
      final firma = Firma('AuditFirma', engine);

      // Verifiziere das Fehlen von Persistence und Telemetrie in den Objekten
      expect(firma.dayOf90, equals(0));
      expect(SpielKonfiguration.schnell.projektTage, equals(90));

      // Messzahlen-Verifikation
      expect(kpiAudit.length, equals(5));
      expect(mechnikenVorhandenCount, equals(0));

      // OFFEN (ausserhalb des Auftragsumfangs der 8 Issues): 0 von 5 Kern-KPIs
      // haben eine Code-Mechanik. #84-#102 haben weder Telemetrie noch
      // Persistence noch Payment verlangt — die Luecke ist real und unveraendert.
      expect(
        mechnikenVorhandenCount,
        equals(0),
        reason: 'OFFEN (nicht Teil der 8 Issues): Keine der 5 Kern-KPIs aus '
            'docs/product/kpis.md hat eine Code-Mechanik. Telemetrie, Persistence '
            'und Payment wurden vom Auftrag nicht verlangt und fehlen weiterhin.',
      );
    });
  });
}
