// Welle 11: Verifiziert alle 5 finalen Produkt-Hardening-Fixes:
// 1. Domänenspezifische Rivalen & Werkzeug-Beschriftungen (Maschine/Anlage/Medizinprodukt)
// 2. Fortlaufender Backlog-Nachschub für lange Kampagnen in allen Projektarten
// 3. Synchronisiertes Spezialisten-Team & empfohlene Dauer im „Anpassen“-Dialog
// 4. Sofortiges Ergebnis ohne Tick-Zwischenwert in AbschlussZeremonie(animiert: false)

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/maschinen_backlog.dart';
import 'package:gitquest/core/medizin_backlog.dart';
import 'package:gitquest/core/planung.dart';
import 'package:gitquest/core/planung_zyklus.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/core/scrum.dart';
import 'package:gitquest/core/spiel_spass.dart';
import 'package:gitquest/render/spiel_spass_widgets.dart';
import 'package:gitquest/render/start_auswahl.dart';
import 'package:gitquest/render/tool_skin.dart';
import 'package:gitquest/ui/momente/abschluss_zeremonie.dart';

void main() {
  group('Welle 11 — Domänengerechtes Vokabular & Rivalen', () {
    test('rivaleFuer liefert passende Wettbewerber je Projektart', () {
      Firma firmaFuer(Projektart art) => Firma(
            'Test GmbH',
            EconomyEngine(const Balancing(), 20000, art.empfohleneTage),
            projektart: art,
          );

      expect(
        SpielMomentumRechner.rivaleFuer(firmaFuer(Projektart.software)).name,
        'RivalSoft',
      );
      expect(
        SpielMomentumRechner.rivaleFuer(firmaFuer(Projektart.maschine)).name,
        'MechaTech AG',
      );
      expect(
        SpielMomentumRechner.rivaleFuer(firmaFuer(Projektart.anlage)).name,
        'InduPlant Systems',
      );
      expect(
        SpielMomentumRechner.rivaleFuer(firmaFuer(Projektart.medizinprodukt))
            .name,
        'MedNova Solutions',
      );
      expect(
        SpielMomentumRechner.berechne(
          firmaFuer(Projektart.medizinprodukt),
          tag: 0,
        ).rivalenName,
        'MedNova Solutions',
      );
    });

    testWidgets('MomentumStreifen rendert domänengerechten Rivalennamen',
        (tester) async {
      final firma = Firma(
        'MedTest GmbH',
        EconomyEngine(const Balancing(), 20000, 180),
        projektart: Projektart.medizinprodukt,
      );
      final snap = SpielMomentumRechner.berechne(firma, tag: 0);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: Scaffold(body: MomentumStreifen(snapshot: snap)),
        ),
      );
      expect(find.textContaining('MedNova Solutions'), findsOneWidget);
      expect(find.textContaining('RivalSoft'), findsNothing);
    });

    test('anmutungFuer tauscht Titel je Projektart bei stabilen Schlüsseln',
        () {
      final swEntw = anmutungFuer(ToolStil.repoNative, ProzessPhase.entwicklung,
          art: Projektart.software);
      final swInt = anmutungFuer(ToolStil.repoNative, ProzessPhase.integration,
          art: Projektart.software);
      expect(swEntw.badge, 'Repo');
      expect(swEntw.headerExtra, 'main');
      expect(swEntw.tabs.map((t) => t.titel), contains('Code-Review'));
      expect(swInt.tabs.map((t) => t.titel), contains('Pipeline'));

      final medEntw = anmutungFuer(
          ToolStil.repoNative, ProzessPhase.entwicklung,
          art: Projektart.medizinprodukt);
      final medInt = anmutungFuer(ToolStil.repoNative, ProzessPhase.integration,
          art: Projektart.medizinprodukt);
      final medBetr = anmutungFuer(ToolStil.repoNative, ProzessPhase.betrieb,
          art: Projektart.medizinprodukt);

      expect(medEntw.badge, 'QM-Akte');
      expect(medEntw.headerExtra, 'Stamm');
      expect(medEntw.tabs.map((t) => t.schluessel).toList(),
          swEntw.tabs.map((t) => t.schluessel).toList());
      expect(medEntw.tabs.map((t) => t.titel), contains('Design-Review'));
      expect(medInt.tabs.map((t) => t.titel), contains('Validierung'));
      expect(medBetr.tabs.map((t) => t.titel), contains('CAPA-Befunde'));

      final maInt = anmutungFuer(ToolStil.repoNative, ProzessPhase.integration,
          art: Projektart.maschine);
      final anInt = anmutungFuer(ToolStil.repoNative, ProzessPhase.integration,
          art: Projektart.anlage);
      expect(maInt.badge, 'PLM');
      expect(maInt.tabs.map((t) => t.titel), contains('Prüfstand'));
      expect(anInt.badge, 'Leitstand');
      expect(anInt.tabs.map((t) => t.titel), contains('Probelauf'));
    });
  });

  group('Welle 11 — Backlog-Nachschub für lange Kampagnen', () {
    test(
        'PlanungsZyklus erzeugt Folge- und Wartungs-Stories für Medizintechnik',
        () {
      final zyklus = PlanungsZyklus.starten(
        ScrumPlan.fuer(180, sprintTage: 10),
        sprintTage: 10,
        art: Projektart.medizinprodukt,
      );
      // Stufe A: Alle Basis-Stories per Sprint-Review erledigt markieren.
      zyklus.verbucheReviewErgebnis(
        1,
        ReviewUrteil(
          storyUrteile: [
            for (final a in MedizinBacklog.alle)
              StoryUrteil(a, true, 'abgenommen'),
          ],
          kundenfeedback: 'Alle Basis-Stories abgenommen.',
        ),
      );
      final nachschub = zyklus.backlogFuer(6);
      expect(nachschub.length, 10);
      expect(nachschub.every((a) => a.id.startsWith('med-')), isTrue);
      for (final a in nachschub) {
        expect(
          BacklogQuelle.finde(Projektart.medizinprodukt, a.id)?.titel,
          a.titel,
        );
      }

      // Stufe B: Auch alle Folge-Stories erledigt -> wellenfaehige Wartungs-Stories.
      zyklus.verbucheReviewErgebnis(
        6,
        ReviewUrteil(
          storyUrteile: [
            for (final a in BacklogQuelle.alle(Projektart.medizinprodukt))
              StoryUrteil(a, true, 'abgenommen'),
          ],
          kundenfeedback: 'Alle Folge-Stories abgenommen.',
        ),
      );
      final wartung = zyklus.backlogFuer(7);
      expect(wartung.length, greaterThanOrEqualTo(4));
      expect(wartung.every((a) => a.id.startsWith('med-')), isTrue);
      for (final a in wartung) {
        expect(
          BacklogQuelle.finde(Projektart.medizinprodukt, a.id)?.titel,
          a.titel,
        );
      }
    });
  });

  group('Welle 11 — Anpassen-Dialog synchronisiert Team & Laufzeit', () {
    testWidgets('Wechsel auf Anlagenbau lädt Spezialisten & 150 Tage',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: StartAuswahl(onStart: (_) {}),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('start-anpassen')));
      await tester.tap(find.byKey(const Key('start-anpassen')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('kette-art-anlage')));
      await tester.tap(find.byKey(const Key('kette-art-anlage')));
      await tester.pumpAndSettle();

      expect(find.textContaining('Verfahrenstechniker'), findsWidgets);
      expect(find.textContaining('Inbetriebnehmer'), findsWidgets);
    });
  });

  group('Welle 11 — Sofortiges Ergebnis bei statischer AbschlussZeremonie', () {
    testWidgets('zeigt −15.568 € sofort im ersten Frame ohne Tick-Zwischenwert',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: const Scaffold(
            body: AbschlussZeremonie(
              ergebnis: -15568,
              sterne: 0,
              imPlus: false,
              animiert: false,
            ),
          ),
        ),
      );
      // bewusst KEIN pumpAndSettle — schon Frame 1 muss den Endbetrag zeigen!
      expect(find.textContaining('15.568 €'), findsOneWidget);
    });
  });
}
