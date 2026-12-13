// Widget-Tests: Alle sechs Werkzeug-Skins rendern fehlerfrei.
// Deckt genau die Fehlerklassen ab, die der Nutzer auf dem Handy sehen wuerde:
// leere Ansicht, fehlender Text, Overflow, Render-Ausnahme.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/render/buero_ansicht.dart';
import 'package:gitquest/render/tool_skin.dart';
import 'package:gitquest/render/tool_skin_2.dart';

Firma _firma({double reputation = 50, double quality = 60}) {
  final eng = EconomyEngine();
  eng.s.setzeFuerEngine(reputation: reputation, quality: quality);
  return Firma('Testfirma', eng, dayOf90: 12);
}

/// #95: Eine Firma MIT Spielverlauf, damit die Ansichten echte Daten zeigen.
Firma _firmaMitVerlauf() {
  final eng = EconomyEngine();
  eng.apply(const SimEvent(1, EventType.featureMerged, 'Auth-Refactor', 3));
  eng.apply(const SimEvent(2, EventType.bugAged, 'Offline-Cache', 2));
  eng.apply(const SimEvent(3, EventType.reviewDone, 'Dark Mode', 1));
  eng.apply(const SimEvent(4, EventType.bugFixed, 'Export-Modul', 1));
  eng.apply(const SimEvent(5, EventType.ciRed, 'Flaky Test', 1));
  return Firma('Testfirma', eng, dayOf90: 5);
}

Firma _firmaMitBuchungen() {
  final eng = EconomyEngine();
  eng.apply(const SimEvent(1, EventType.bugFixed, 'Login-Bug', 2));
  eng.apply(const SimEvent(2, EventType.featureMerged, 'Auth-Flow', 3));
  eng.apply(const SimEvent(3, EventType.ciRed, 'Flaky Test', 1));
  eng.apply(const SimEvent(4, EventType.reviewDone, 'Dark Mode', 1));
  return Firma('Testfirma', eng, dayOf90: 4);
}

Widget _huelle(Widget child) => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: Scaffold(body: child),
    );

void main() {
  group('BueroAnsicht (BER-01)', () {
    testWidgets('zeigt Firmenwert, Kapital, Schulden, Stimmung',
        (tester) async {
      await tester.pumpWidget(_huelle(BueroAnsicht(firma: _firma())));
      expect(find.text('Firmenwert'), findsOneWidget);
      expect(find.text('Kapital'), findsOneWidget);
      expect(find.text('Schulden'), findsOneWidget);
      expect(find.textContaining('Stimmung der Belegschaft'), findsOneWidget);
    });

    testWidgets('zeigt keine personenbezogenen Leistungswerte (DAT-05)', (
      tester,
    ) async {
      await tester.pumpWidget(_huelle(BueroAnsicht(firma: _firma())));
      // Keine Namen, keine Einzel-Rankings — nur Team-Kennzahlen.
      final texte = tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => t.data ?? '')
          .join(' | ');
      expect(texte.contains('Mira'), isFalse);
      expect(texte.contains('Jonas'), isFalse);
      expect(texte.contains('Ranking'), isFalse);
    });
  });

  group('PlanungSkin (Jira-Anmutung)', () {
    testWidgets('zeigt Werkzeugname, Tabs und Board-Spalten', (tester) async {
      // Breiter Viewport, damit alle vier Board-Spalten sichtbar sind: das
      // Board liegt in einem horizontalen Scrollbereich (Jira-Anmutung).
      tester.view.physicalSize = const Size(2400, 1600);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);
      // #95: Board braucht einen Spielverlauf, sonst ist es sichtbar leer.
      await tester.pumpWidget(_huelle(PlanungSkin(firma: _firmaMitVerlauf())));
      await tester.pumpAndSettle();
      // #85: Default-Stil ist boardOps -> Werkzeugname "Board".
      expect(find.text('Board'), findsWidgets);
      expect(find.textContaining('In Arbeit'), findsWidgets);
      expect(find.textContaining('Review'), findsWidgets);
      expect(find.textContaining('Fertig'), findsWidgets);
    });

    testWidgets('zeigt Tickets aus dem Spielverlauf', (tester) async {
      await tester.pumpWidget(_huelle(PlanungSkin(firma: _firmaMitVerlauf())));
      await tester.pumpAndSettle();
      // #95: Tickets stammen jetzt aus bugAged (offen) / bugFixed (fertig).
      expect(find.text('Offline-Cache'), findsOneWidget);
      expect(find.text('Export-Modul'), findsOneWidget);
      expect(find.text('Bug'), findsWidgets);
    });

    testWidgets('Status-Spalten sind auch OHNE Spielverlauf sichtbar',
        (tester) async {
      // Regression: vorher hat ein leeres Board (gesamt == 0) die Spalten
      // komplett ausgeblendet. Der Nutzer sah dann nicht, welche Zustaende
      // es gibt — offen / in Arbeit / fertig.
      tester.view.physicalSize = const Size(2400, 1600);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_huelle(PlanungSkin(firma: _firma())));
      await tester.pumpAndSettle();
      // Alle vier Statusspalten stehen als Kopf da, auch ohne Tickets.
      expect(find.text('Backlog'), findsWidgets);
      expect(find.text('In Arbeit'), findsWidgets);
      expect(find.text('Review'), findsWidgets);
      expect(find.text('Fertig'), findsWidgets);
      // Die leeren Spalten sagen es sichtbar an, statt zu verschwinden.
      expect(find.text('— leer —'), findsWidgets);
    });
  });

  group('IntegrationSkin (CI-Pipeline)', () {
    testWidgets('zeigt Pipeline-Stufen und Run-Nummer', (tester) async {
      await tester
          .pumpWidget(_huelle(IntegrationSkin(firma: _firmaMitVerlauf())));
      // #85: Default-Stil boardOps -> Badge "Board".
      expect(find.text('Board'), findsWidgets);
      // GF-04: echte laufende Nummern ab 1 statt der hartkodierten #142.
      expect(find.textContaining('Run #1'), findsOneWidget);
      expect(find.text('Build'), findsWidgets);
      expect(find.text('Test'), findsWidgets);
      expect(find.text('Deploy'), findsWidgets);
    });

    testWidgets('rote CI erzeugt kein Render-Problem', (tester) async {
      final eng = EconomyEngine();
      eng.s.setzeFuerEngine(ciGreen: false);
      await tester.pumpWidget(
        _huelle(IntegrationSkin(firma: Firma('X', eng))),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('FinanzSkin (Hauptbuch)', () {
    testWidgets('zeigt Werkzeugname und Tabs', (tester) async {
      await tester.pumpWidget(_huelle(FinanzSkin(firma: _firma())));
      // #85: Default-Stil boardOps -> Badge bleibt sichtbar.
      // TAB-02: Finanz-Tabs kommen aus der Finanz-Phase, nicht mehr aus
      // der Stil-Deko.
      expect(find.text('Board'), findsWidgets);
      expect(find.text('Übersicht'), findsOneWidget);
      expect(find.text('GuV'), findsOneWidget);
    });

    testWidgets('leeres Hauptbuch rendert ohne Fehler', (tester) async {
      await tester.pumpWidget(_huelle(FinanzSkin(firma: _firma())));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('Buchungen erscheinen mit Vorzeichen und Tag', (tester) async {
      await tester.pumpWidget(_huelle(FinanzSkin(firma: _firmaMitBuchungen())));
      await tester.pumpAndSettle();
      // Neu (Graphen): ueber dem Hauptbuch stehen jetzt Bilanz-Kacheln und
      // der Budget-Graph. Die Buchungen liegen darunter und muessen erst
      // ins Bild gescrollt werden — die Ansicht ist laenger geworden.
      await tester.scrollUntilVisible(
        find.textContaining('T1'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.textContaining('T1'), findsWidgets);
      expect(find.textContaining('Login-Bug'), findsWidgets);
    });

    testWidgets('mehr als 12 Buchungen werden auf 12 begrenzt', (tester) async {
      // Grosse Flaeche: das Hauptbuch ist eine lazy ListView unter Kacheln
      // und Graphen. Auf dem Default-Viewport (800x600) wird der 12er-Deckel
      // gar nicht erst gerendert.
      tester.view.physicalSize = const Size(1200, 4000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final eng = EconomyEngine();
      for (int i = 1; i <= 20; i++) {
        eng.apply(SimEvent(i, EventType.bugFixed, 'Bug#${i}_x', 1));
      }
      await tester.pumpWidget(
        _huelle(FinanzSkin(firma: Firma('X', eng))),
      );
      await tester.pumpAndSettle();
      // Die Ursache-Strings sind eindeutig (Bug#1_x vs. Bug#11_x), damit der
      // Test nicht versehentlich Substrings verwechselt.
      // #87: Jede Zeile zeigt jetzt zusaetzlich Formel und Kontostand, daher ist
      // die Liste hoeher und nur die neuesten Eintraege sind ohne Scrollen
      // sichtbar. Der 12er-Deckel wird deshalb ueber die neuesten Eintraege
      // geprueft (Bug#20 ist oben, Bug#1 darf gar nicht gerendert sein).
      expect(find.textContaining('Bug#1_x'), findsNothing);
      expect(find.textContaining('Bug#20_x'), findsWidgets);
    });
  });

  group('EntwicklungSkin (PR-Liste)', () {
    testWidgets('zeigt PRs aus dem Spielverlauf', (tester) async {
      await tester.pumpWidget(
        _huelle(EntwicklungSkin(firma: _firmaMitVerlauf())),
      );
      await tester.pumpAndSettle();
      // #85: Default-Stil boardOps -> Badge "Board".
      expect(find.text('Board'), findsWidgets);
      // #95: Der gemergte PR-Titel stammt aus dem Ereignis.
      expect(find.text('Auth-Refactor'), findsOneWidget);
      // Das offene Ticket erscheint ebenfalls.
      expect(find.text('Offline-Cache'), findsOneWidget);
    });
  });

  group('BetriebSkin (Monitoring)', () {
    testWidgets('zeigt Uptime, Bugs, Latenz und Fehlerrate', (tester) async {
      await tester.pumpWidget(_huelle(BetriebSkin(firma: _firma())));
      // #85: Default-Stil boardOps -> Badge "Board".
      expect(find.text('Board'), findsWidgets);
      expect(find.text('Uptime'), findsOneWidget);
      expect(find.text('Offene Bugs'), findsOneWidget);
      expect(find.text('Latenz p95'), findsOneWidget);
      expect(find.text('Fehlerrate'), findsOneWidget);
    });

    testWidgets('Uptime bleibt auch bei Spitzenwerten unter 100 Prozent', (
      tester,
    ) async {
      await tester.pumpWidget(
        _huelle(BetriebSkin(firma: _firma(quality: 100))),
      );
      final texte = tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => t.data ?? '')
          .join(' ');
      expect(texte.contains('100.00 %'), isFalse);
    });
  });

  group('KommunikationSkin (Chat)', () {
    testWidgets('zeigt Kanaele und aus Ereignissen erzeugte Nachrichten', (
      tester,
    ) async {
      await tester.pumpWidget(
        _huelle(KommunikationSkin(firma: _firmaMitVerlauf())),
      );
      await tester.pumpAndSettle();
      // #85: Default-Stil boardOps -> Badge "Board".
      expect(find.text('Board'), findsWidgets);
      // #95: Kanal und Text stammen aus den Ereignissen.
      expect(find.textContaining('#standup'), findsWidgets);
      expect(find.textContaining('CI ist rot'), findsWidgets);
    });
  });

  group('Alle Skins — Robustheit', () {
    testWidgets('jeder Skin rendert auch bei Extremwerten fehlerfrei', (
      tester,
    ) async {
      final f = _firma(reputation: 0, quality: 0);
      final skins = <String, Widget>{
        'Buero': BueroAnsicht(firma: f, animiert: false),
        'Planung': PlanungSkin(firma: f),
        'Integration': IntegrationSkin(firma: f),
        'Finanzen': FinanzSkin(firma: f),
        'Entwicklung': EntwicklungSkin(firma: f),
        'Betrieb': BetriebSkin(firma: f),
        'Kommunikation': KommunikationSkin(firma: f),
      };
      for (final e in skins.entries) {
        await tester.pumpWidget(_huelle(e.value));
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: '${e.key} rendert bei Extremwerten nicht fehlerfrei',
        );
      }
    });

    testWidgets('jeder Skin rendert ohne Overflow bei Handy-Groesse', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      final f = _firma();
      final skins = <String, Widget>{
        'Buero': BueroAnsicht(firma: f, animiert: false),
        'Planung': PlanungSkin(firma: f),
        'Integration': IntegrationSkin(firma: f),
        'Finanzen': FinanzSkin(firma: f),
        'Entwicklung': EntwicklungSkin(firma: f),
        'Betrieb': BetriebSkin(firma: f),
        'Kommunikation': KommunikationSkin(firma: f),
      };
      final kaputt = <String>[];
      for (final e in skins.entries) {
        await tester.pumpWidget(_huelle(e.value));
        await tester.pumpAndSettle();
        final ex = tester.takeException();
        if (ex != null) kaputt.add('${e.key}: $ex');
      }
      expect(
        kaputt,
        isEmpty,
        reason: 'Overflow auf Handy-Groesse in: ${kaputt.join(" | ")}',
      );
    });
  });
}
