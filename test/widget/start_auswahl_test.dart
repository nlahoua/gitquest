// Widget-Tests: Startauswahl — der erste Bildschirm, den der Nutzer sieht.
// Ziel: niemand MUSS waehlen, aber jeder KANN. Defaults sind startbar.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/core/spielstand.dart';
import 'package:gitquest/main.dart';
import 'package:gitquest/render/start_auswahl.dart';

Widget _huelle(void Function(SpielKonfiguration) onStart) => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: StartAuswahl(onStart: onStart),
    );

/// Pumpt begrenzt, bis [ziel] im Baum ist (oder das Zeitlimit greift).
/// Noetig fuer CommitCoApp: waehrend des asynchronen Spielstand-Ladens dreht
/// ein CircularProgressIndicator (Dauerschleife), `pumpAndSettle` liefe in
/// den Timeout.
Future<void> _pumpBis(WidgetTester tester, Finder ziel) async {
  for (int i = 0; i < 50; i++) {
    await tester.pump(const Duration(milliseconds: 50));
    if (ziel.evaluate().isNotEmpty) return;
  }
}

/// TW-02: Geht die Start-Dialogkette durch (3 Schritte) und schliesst sie
/// UI-04 (Review 3): „Los geht's" startet SOFORT mit den Standard-Vorgaben
/// — kein Pflicht-Dialog mehr. Der optionale „Anpassen"-Dialog laesst sich
/// mit EINEM Tap auf `kette-weiter` („Team steht — los") abschliessen.
///
/// Diese Hilfsfunktion schliesst einen etwaig offenen Anpassen-Dialog ab;
/// im Standardweg ist gar keiner offen und der Aufruf ist wirkungslos.
Future<void> _ketteDurchlaufen(WidgetTester tester) async {
  await tester.pumpAndSettle();
  final weiter = find.byKey(const Key('kette-weiter'));
  if (weiter.evaluate().isEmpty) return;
  await tester.ensureVisible(weiter);
  await tester.pumpAndSettle();
  await tester.tap(weiter);
  await tester.pumpAndSettle();
}

/// UI-04: Oeffnet den OPTIONALEN Anpassen-Dialog und schliesst ihn ab.
// ignore: unused_element
Future<void> _anpassenDurchlaufen(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(const Key('start-anpassen')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('start-anpassen')));
  await tester.pumpAndSettle();
  await _ketteDurchlaufen(tester);
}

/// PROF-01 (P1/P2): Geht vom App-Start durch Splash und Hauptmenue bis in
/// die Startauswahl.
///
/// Seit dem Menue-Einstieg springt die App NICHT mehr direkt in die
/// Startauswahl: erst kommt der kurze Splash, dann das Menue, und erst auf
/// "Neues Spiel" hin die Auswahl. Die Tests gegen die echte App muessen
/// diesen Weg gehen.
Future<void> _durchMenueZurAuswahl(WidgetTester tester) async {
  // Splash abwarten (er meldet sich selbst per Callback).
  await _pumpBis(tester, find.byKey(const Key('menue-neues-spiel')));
  await tester.tap(find.byKey(const Key('menue-neues-spiel')));
  await tester.pumpAndSettle();
}

/// Die echte App mit einem deterministischen In-Memory-Spielstand.
/// Ohne das wuerde der Ladezustand auf echte Datei-Ein-/Ausgabe warten, die
/// in der Testumgebung nicht faellig wird — der CircularProgressIndicator
/// bliebe stehen und kein Testkaempfe.
Widget _echteApp() => CommitCoApp(spielstandSpeicher: SpeicherImSpeicher());

void main() {
  group('Startauswahl — Grundgeruest', () {
    testWidgets('zeigt Titel, Claim und beide Startwege', (tester) async {
      await tester.pumpWidget(_huelle((_) {}));
      expect(find.text('Commit & Co.'), findsOneWidget);
      expect(find.text('Euer Repo ist eine Firma.'), findsOneWidget);
      expect(find.text('Sofort spielen'), findsOneWidget);
      expect(find.text('Firma einrichten'), findsOneWidget);
      expect(find.text("Los geht's"), findsOneWidget);
    });

    testWidgets('Schnellstart ist vorausgewaehlt (Default)', (tester) async {
      await tester.pumpWidget(_huelle((_) {}));
      // Im Schnellmodus gibt es keine Stil-Auswahl — nur die zwei Karten.
      expect(find.text('Werkzeug-Stil'), findsNothing);
      expect(find.text('Firmenname'), findsNothing);
    });

    testWidgets('rendert ohne Overflow auf Handy-Groesse', (tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_huelle((_) {}));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('vierte Projektart-Karte ist bei 780px sichtbar', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_huelle((_) {}));
      await tester.pumpAndSettle();

      final medizin = find.byKey(const ValueKey('projektart-medizinprodukt'));
      expect(medizin, findsOneWidget);

      final rect = tester.getRect(medizin);
      expect(rect.top, lessThan(780));
      expect(rect.bottom, lessThanOrEqualTo(780),
          reason:
              'Gemessen: Medizin-Karte bottom=${rect.bottom.toStringAsFixed(1)} '
              'bei Fensterhoehe 780.0');
    });
  });

  group('Startauswahl — Schnellstart liefert Defaults', () {
    testWidgets('Klick auf Los geht\'s ohne Auswahl gibt Konfiguration.schnell',
        (
      tester,
    ) async {
      SpielKonfiguration? gewaehlt;
      await tester.pumpWidget(_huelle((k) => gewaehlt = k));
      // Seit der Projektart-Auswahl steht der Knopf unterhalb des ersten
      // Bildschirms. Ohne Scrollen trifft der Tap daneben (2026-09-27).
      await tester.ensureVisible(find.text("Los geht's"));
      await tester.tap(find.text("Los geht's"));
      await tester.pumpAndSettle();

      expect(gewaehlt, isNotNull);
      expect(gewaehlt!.firmenname, 'Unsere Firma');
      expect(gewaehlt!.stil, ToolStil.boardOps);
      expect(gewaehlt!.aktivePhasen, SpielKonfiguration.schnell.aktivePhasen);
      expect(gewaehlt!.projektart, Projektart.software);
      expect(gewaehlt!.projektTage, Projektart.software.empfohleneTage);
    });

    testWidgets('Schnellstart uebernimmt gewaehlte Projektart und Periode', (
      tester,
    ) async {
      SpielKonfiguration? gewaehlt;
      await tester.pumpWidget(_huelle((k) => gewaehlt = k));

      await tester.tap(find.byKey(const ValueKey('projektart-medizinprodukt')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text("Los geht's"));
      await tester.tap(find.text("Los geht's"));
      await tester.pumpAndSettle();

      expect(gewaehlt, isNotNull);
      expect(gewaehlt!.projektart, Projektart.medizinprodukt);
      expect(gewaehlt!.projektTage, Projektart.medizinprodukt.empfohleneTage);
    });
  });

  group('Startauswahl — eigener Weg', () {
    testWidgets('Firma einrichten blendet Name und Stil-Auswahl ein', (
      tester,
    ) async {
      await tester.pumpWidget(_huelle((_) {}));
      await tester.ensureVisible(find.text('Firma einrichten'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Firma einrichten'));
      await tester.pumpAndSettle();

      expect(find.text('Firmenname'), findsOneWidget);
      expect(find.text('Werkzeug-Stil'), findsOneWidget);
      expect(find.text('Klassisch'), findsOneWidget);
      expect(find.text('Boards & Pipelines'), findsOneWidget);
      expect(find.text('Repo-nativ'), findsOneWidget);
    });

    testWidgets('eigener Firmenname wird uebernommen', (tester) async {
      SpielKonfiguration? gewaehlt;
      await tester.pumpWidget(_huelle((k) => gewaehlt = k));
      await tester.ensureVisible(find.text('Firma einrichten'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Firma einrichten'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Testfirma GmbH');
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text("Los geht's"));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Los geht's"));
      // UI-04: Der Standardweg startet sofort — kein Pflicht-Dialog. Ein
      // etwaig offener Anpassen-Dialog wird abgeschlossen.
      await _ketteDurchlaufen(tester);

      expect(gewaehlt!.firmenname, 'Testfirma GmbH');
    });

    testWidgets('eigener Weg uebernimmt Projektart und empfohlene Dauer', (
      tester,
    ) async {
      SpielKonfiguration? gewaehlt;
      await tester.pumpWidget(_huelle((k) => gewaehlt = k));
      await tester.tap(find.byKey(const ValueKey('projektart-anlage')));
      await tester.ensureVisible(find.text('Firma einrichten'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Firma einrichten'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text("Los geht's"));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Los geht's"));
      await _ketteDurchlaufen(tester);

      expect(gewaehlt!.projektart, Projektart.anlage);
      expect(gewaehlt!.projektTage, Projektart.anlage.empfohleneTage);
    });

    testWidgets('leerer Name faellt auf Default zurueck', (tester) async {
      SpielKonfiguration? gewaehlt;
      await tester.pumpWidget(_huelle((k) => gewaehlt = k));
      await tester.ensureVisible(find.text('Firma einrichten'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Firma einrichten'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), '   ');
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text("Los geht's"));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Los geht's"));
      await _ketteDurchlaufen(tester);

      expect(gewaehlt!.firmenname, 'Unsere Firma');
    });

    testWidgets('Stil-Wahl uebernimmt den gewaehlten Stil', (tester) async {
      SpielKonfiguration? gewaehlt;
      await tester.pumpWidget(_huelle((k) => gewaehlt = k));
      await tester.ensureVisible(find.text('Firma einrichten'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Firma einrichten'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Repo-nativ'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Repo-nativ'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text("Los geht's"));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Los geht's"));
      await _ketteDurchlaufen(tester);

      expect(gewaehlt!.stil, ToolStil.repoNative);
    });

    testWidgets('zurueck zu Schnellstart setzt die Auswahl zurueck', (
      tester,
    ) async {
      SpielKonfiguration? gewaehlt;
      await tester.pumpWidget(_huelle((k) => gewaehlt = k));
      await tester.ensureVisible(find.text('Firma einrichten'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Firma einrichten'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sofort spielen'));
      await tester.pumpAndSettle();

      expect(find.text('Werkzeug-Stil'), findsNothing);
      await tester.ensureVisible(find.text("Los geht's"));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Los geht's"));
      await tester.pumpAndSettle();
      expect(gewaehlt!.stil, ToolStil.boardOps);
    });
  });

  // Regression v0.1.3: Der Start-Knopf tat wieder NICHTS.
  // Ursache: beim Zusammenfuehren der Issue-Arbeit ging der Builder in
  // main.dart verloren. onStart bekam damit den Kontext von CommitCoApp —
  // ein Widget OBERHALB des Navigators. Navigator.of() findet dort keinen
  // Navigator, der Klick verpufft ohne sichtbare Reaktion.
  //
  // Die uebrigen Tests hier koennen das NICHT finden: sie bauen die
  // StartAuswahl direkt in eine eigene MaterialApp und pruefen nur, DASS
  // onStart aufgerufen wird. Der Weg ueber den echten Navigator wird dabei
  // nie beruehrt. Darum diese beiden Tests gegen die echte App.
  group('Startauswahl — E2E: Klick oeffnet das Spiel', () {
    testWidgets('Los geht\'s oeffnet die SpielShell (Schnellstart)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_echteApp());
      // PROF-01: erst Splash + Hauptmenue, dann die Startauswahl. NICHT
      // pumpAndSettle waehrend des Ladens: der CircularProgressIndicator
      // dreht als Dauerschleife, pumpAndSettle liefe in den Timeout.
      await _durchMenueZurAuswahl(tester);
      await _pumpBis(tester, find.text("Los geht's"));
      expect(find.text("Los geht's"), findsOneWidget);

      // Seit der Projektart-Auswahl steht der Knopf unterhalb des ersten
      // Bildschirms. Ohne Scrollen trifft der Tap daneben (2026-09-27).
      await tester.ensureVisible(find.text("Los geht's"));
      await tester.tap(find.text("Los geht's"));
      await tester.pumpAndSettle();

      // Kein Navigator-Fehler mehr.
      expect(tester.takeException(), isNull);
      // Die Startauswahl ist weg...
      expect(find.text("Los geht's"), findsNothing);
      // ...und das Spiel ist da.
      expect(find.text('Weiter'), findsOneWidget);
    });

    testWidgets('Los geht\'s oeffnet die SpielShell (Firma einrichten)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_echteApp());
      // PROF-01: erst Splash + Hauptmenue, dann die Startauswahl.
      await _durchMenueZurAuswahl(tester);
      await _pumpBis(tester, find.text('Firma einrichten'));

      await tester.ensureVisible(find.text('Firma einrichten'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Firma einrichten'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text("Los geht's"));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Los geht's"));
      // UI-04: „Los geht's" startet in BEIDEN Wegen sofort. Ein etwaig
      // offener Anpassen-Dialog wird abgeschlossen.
      await _ketteDurchlaufen(tester);

      expect(tester.takeException(), isNull);
      expect(find.text('Weiter'), findsOneWidget);
    });
  });

  // UI-04 (Review 3): Der Standardweg braucht hoechstens ZWEI Tipps vom
  // Menue bis zum ersten Spieltag: (1) „Neues Spiel" im Menue,
  // (2) „Los geht's" auf der Startauswahl. Der Anpassen-Dialog ist OPTIONAL.
  group('UI-04 — Einstieg in zwei Tipps', () {
    testWidgets('Neues Spiel -> Los geht\'s startet direkt (2 Tipps)',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_echteApp());
      // Tipp 1: „Neues Spiel" im Menue.
      await _durchMenueZurAuswahl(tester);
      await _pumpBis(tester, find.text("Los geht's"));

      // Tipp 2: „Los geht's" — OHNE Dialog startet das Spiel.
      await tester.ensureVisible(find.text("Los geht's"));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Los geht's"));
      await tester.pumpAndSettle();

      // Kein Anpassen-Dialog dazwischen — direkt der erste Spieltag.
      expect(find.byKey(const Key('kette-weiter')), findsNothing,
          reason: 'Der Standardweg darf keinen Dialog oeffnen.');
      expect(find.text('Weiter'), findsOneWidget);
    });

    testWidgets('„Anpassen" ist optional und oeffnet den einen Dialog',
        (tester) async {
      await tester.pumpWidget(_huelle((_) {}));
      await tester.ensureVisible(find.byKey(const Key('start-anpassen')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('start-anpassen')));
      await tester.pumpAndSettle();
      // Der eine Dialog zeigt alle Felder; die Wahlfelder tragen ihre Keys.
      expect(find.byKey(const Key('kette-weiter')), findsOneWidget);
      expect(find.byKey(const ValueKey('kette-art-software')), findsOneWidget);
      expect(find.byKey(const ValueKey('kette-tage-90')), findsWidgets);
    });
  });

  // Neue Anforderung (2026-09-29): Der Nutzer legt die Sprintlaenge fest.
  // Geprueft: die Wahl wirkt bis in die Konfiguration, Default bleibt 10,
  // und die grobe Planung zeigt die Anzahl der Sprints.
  group('Startauswahl — Sprintlaenge und grobe Planung', () {
    testWidgets('Sprintlaengen-Chips sind sichtbar (5/10/15/20)', (
      tester,
    ) async {
      await tester.pumpWidget(_huelle((_) {}));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sprintTage-5')), findsOneWidget);
      expect(find.byKey(const ValueKey('sprintTage-10')), findsOneWidget);
      expect(find.byKey(const ValueKey('sprintTage-15')), findsOneWidget);
      expect(find.byKey(const ValueKey('sprintTage-20')), findsOneWidget);
      expect(find.textContaining('Grobe Planung'), findsOneWidget);
    });

    testWidgets('Default ist 10 Tage — Schnellstart unveraendert', (
      tester,
    ) async {
      SpielKonfiguration? gewaehlt;
      await tester.pumpWidget(_huelle((k) => gewaehlt = k));
      await tester.ensureVisible(find.text("Los geht's"));
      await tester.tap(find.text("Los geht's"));
      await tester.pumpAndSettle();
      expect(gewaehlt!.sprintTage, 10);
    });

    testWidgets('gewaehlte Sprintlaenge wirkt bis in die Konfiguration', (
      tester,
    ) async {
      SpielKonfiguration? gewaehlt;
      await tester.pumpWidget(_huelle((k) => gewaehlt = k));
      await tester.ensureVisible(find.byKey(const ValueKey('sprintTage-5')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sprintTage-5')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text("Los geht's"));
      await tester.tap(find.text("Los geht's"));
      await tester.pumpAndSettle();
      expect(gewaehlt!.sprintTage, 5);
    });

    testWidgets('grobe Planung nennt die Zahl der Sprints', (
      tester,
    ) async {
      await tester.pumpWidget(_huelle((_) {}));
      await tester.ensureVisible(find.byKey(const ValueKey('sprintTage-5')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sprintTage-5')));
      await tester.pumpAndSettle();
      // 90 Tage / 5 Tage = 18 Sprints.
      expect(find.textContaining('18 Sprints'), findsOneWidget);
    });
  });

  group('SPS-06 — Neues Spiel fragt vor dem Verwerfen einer laufenden Partie',
      () {
    testWidgets(
        'Mit vorhandenem Stand zeigt Los geht\'s einen Bestaetigungsdialog; '
        'Abbrechen laesst den Stand unveraendert', (tester) async {
      var gestartet = 0;
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData.dark(useMaterial3: true),
        home: StartAuswahl(
          hatSpielstand: true,
          laufendePartieBeschreibung:
              'Partie ‚Alpha GmbH‘, Tag 31, 1.825 € – wirklich verwerfen?',
          onFortsetzen: () {},
          onStart: (_) => gestartet++,
        ),
      ));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text("Los geht's"));
      await tester.tap(find.text("Los geht's"));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('start-verwerfen-dialog')), findsOneWidget);
      expect(
        find.text('Partie ‚Alpha GmbH‘, Tag 31, 1.825 € – wirklich verwerfen?'),
        findsOneWidget,
      );
      expect(gestartet, 0);

      // Abbrechen -> kein Start
      await tester.tap(find.byKey(const Key('start-verwerfen-abbrechen')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('start-verwerfen-dialog')), findsNothing);
      expect(gestartet, 0);

      // Erneut tippen und bestaetigen -> Start wird ausgefuehrt
      await tester.tap(find.text("Los geht's"));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('start-verwerfen-bestaetigen')));
      await tester.pumpAndSettle();
      expect(gestartet, 1);
    });
  });
}
