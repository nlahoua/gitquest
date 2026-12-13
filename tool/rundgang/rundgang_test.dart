// QA-01 — Bildschirm-Rundgang mit ECHTER Schrift.
//
// WARUM DIESES WERKZEUG
//   Die Golden-Tests rendern Text als Bloecks (Testschrift), weil in der
//   Testumgebung keine echten Fonts geladen sind. Deshalb blieben Layout-
//   Fehler (Toast in Debug-Optik, abgeschnittene Chips, veraltete Tages-
//   anzeige) unsichtbar. Dieser Rundgang laedt Roboto + Material-Icons aus
//   dem Flutter-Cache (`bin/cache/artifacts/material_fonts`) und spielt eine
//   ganze Partie: Start, jeden Bereich, jeden Untertab, 30 Spieltage mit
//   Sprint-Planung, ein Raetsel, eine Entscheidung und das Spielende. Jeden
//   Schritt legt er als nummeriertes PNG (393 x 852 dp) unter
//   `build/rundgang/` ab; das CI haengt sie als Artefakt an.
//
// AUFRUF
//   flutter test tool/rundgang/rundgang_test.dart
//
// DETERMINISMUS (SIM-01): Die Partie laeuft mit den Standard-Vorgaben der
// Startauswahl (Software, 90 Tage, Standard-Team). Es wird nichts gezogen,
// was nicht auch im echten Spiel gezogen wuerde.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/main.dart';
import 'package:gitquest/core/abschluss.dart';
import 'package:gitquest/core/berater.dart';
import 'package:gitquest/core/code_raetsel.dart';
import 'package:gitquest/core/code_raetsel_katalog.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/kampagne.dart';
import 'package:gitquest/core/spielstand.dart';
import 'package:gitquest/render/code_review_sheet.dart';
import 'package:gitquest/render/ereignis_karte.dart';
import 'package:gitquest/spiel/abschluss_ansichten.dart';
import 'package:gitquest/spiel/spiel_beratung_rechner.dart';
import 'package:gitquest/ui/tokens/tokens.dart';

/// Findet das Flutter-Root aus der Umgebung (CI setzt FLUTTER_ROOT) oder
/// laeuft vom ausfuehrbaren Dart die Verzeichniskette hoch, bis die
/// `bin/cache/artifacts/material_fonts`-Kette passt.
Directory _flutterRoot() {
  final env = Platform.environment['FLUTTER_ROOT'];
  if (env != null && env.isNotEmpty) return Directory(env);
  var dir = Directory(Platform.resolvedExecutable).parent;
  for (var i = 0; i < 12; i++) {
    if (Directory('${dir.path}/bin/cache/artifacts/material_fonts')
        .existsSync()) {
      return Directory(dir.path);
    }
    if (dir.parent.path == dir.path) break;
    dir = dir.parent;
  }
  throw StateError('Flutter-Root nicht gefunden (FLUTTER_ROOT fehlt?)');
}

Future<ByteData> _fontBytes(String pfad) async {
  final bytes = await File(pfad).readAsBytes();
  return ByteData.sublistView(bytes);
}

/// Laedt Roboto (alle Schnitte) und die Material-Icons aus dem Flutter-Cache,
/// damit Text und Piktogramme mit echten Glyphen statt Test-Bloecks rendern.
Future<void> _ladeSchriften() async {
  final fonts =
      Directory('${_flutterRoot().path}/bin/cache/artifacts/material_fonts');
  final roboto = FontLoader('Roboto')
    ..addFont(_fontBytes('${fonts.path}/Roboto-Regular.ttf'))
    ..addFont(_fontBytes('${fonts.path}/Roboto-Medium.ttf'))
    ..addFont(_fontBytes('${fonts.path}/Roboto-Bold.ttf'))
    ..addFont(_fontBytes('${fonts.path}/Roboto-Light.ttf'))
    ..addFont(_fontBytes('${fonts.path}/Roboto-Italic.ttf'));
  await roboto.load();
  final icons = FontLoader('MaterialIcons')
    ..addFont(_fontBytes('${fonts.path}/MaterialIcons-Regular.otf'));
  await icons.load();
  final mono = FontLoader('JetBrainsMono')
    ..addFont(_fontBytes('assets/fonts/JetBrainsMono-Regular.ttf'));
  await mono.load();
}

const String variante =
    String.fromEnvironment('VARIANTE', defaultValue: 'dunkel');

/// Gerategroesse:
/// - klein: 360 x 640 dp (physisch 1080 x 1920 bei 3x)
/// - Standard: 393 x 852 dp (physisch 1179 x 2556 bei 3x)
void _konfiguriereGeraet(WidgetTester tester) {
  if (variante == 'klein') {
    tester.view.physicalSize = const Size(1080, 1920);
  } else {
    tester.view.physicalSize = const Size(1179, 2556);
  }
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  if (variante == 'gross') {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  if (variante == 'hell') {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
  } else {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
  }
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
}

/// Tippt einen Werkzeug-Untertab per Titel an. Die Werkzeug-Reiter tragen
/// keine Keys (nur Team/Firma tun das) — deshalb ueber den sichtbaren Titel.
/// Der Reiter steht im Baum VOR dem Inhalt; `.first` trifft daher den Reiter,
/// auch wenn der Inhalt dasselbe Wort (z. B. „Bilanz“) als Ueberschrift zeigt.
Future<void> _tabAntippen(WidgetTester tester, String titel) async {
  final finder = find.text(titel).first;
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder, warnIfMissed: false);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(_ladeSchriften);

  testWidgets('Rundgang legt lesbare Bilder unter build/rundgang/ ab',
      (tester) async {
    _konfiguriereGeraet(tester);

    var overflowGefunden = false;
    final alterOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.toString().contains('overflowed by') ||
          details.exceptionAsString().contains('overflowed by')) {
        overflowGefunden = true;
      }
      alterOnError?.call(details);
    };
    addTearDown(() {
      FlutterError.onError = alterOnError;
      SimBeratungsRechner.zuruecksetzen();
    });
    SimBeratungsRechner.konfiguriere(nutzeIsolate: false, laeufe: 30);

    final zielPfad = switch (variante) {
      'hell' => 'build/rundgang/hell',
      'gross' => 'build/rundgang/gross',
      'klein' => 'build/rundgang/klein',
      _ => 'build/rundgang',
    };
    final zielDir = Directory(zielPfad);
    zielDir.createSync(recursive: true);
    // Alte Bilder wegräumen, damit ein Lauf nicht mit Altlasten mischt.
    for (final f in zielDir.listSync()) {
      if (f is File && f.path.endsWith('.png')) f.deleteSync();
    }

    var nr = 0;
    Future<void> foto(String name) async {
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const Key('rundgang')),
      );
      final ui.Image? bild = await tester.runAsync(
        () => boundary.toImage(pixelRatio: 3.0),
      );
      final ByteData? bytes = await tester.runAsync<ByteData?>(
        () => bild!.toByteData(format: ui.ImageByteFormat.png),
      );
      final nummer = nr.toString().padLeft(3, '0');
      nr++;
      File('$zielPfad/${nummer}_$name.png')
          .writeAsBytesSync(bytes!.buffer.asUint8List());
    }

    // In-Memory-Speicher: kein Datei-Zustand, deterministischer Start.
    await tester.pumpWidget(
      RepaintBoundary(
        key: const Key('rundgang'),
        child: CommitCoApp(
          spielstandSpeicher: SpeicherImSpeicher(),
          rekordSpeicher: RekordSpeicherImSpeicher(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await foto('hauptmenue');

    // Neues Spiel -> Startauswahl.
    await tester.tap(find.byKey(const Key('menue-neues-spiel')));
    await tester.pumpAndSettle();
    await foto('startauswahl');

    // PRF-01 / QS-13: 30-Tage-Projekt wählen, damit Tag 30 das Spielende erreicht.
    // Findet der Rundgang den Knopf nicht, muss er scheitern statt still 90 Tage zu spielen.
    final einrichtenFinder = find.text('Firma einrichten');
    expect(einrichtenFinder, findsOneWidget,
        reason: 'QS-13: Knopf "Firma einrichten" muss sichtbar sein');
    await tester.ensureVisible(einrichtenFinder);
    await tester.pumpAndSettle();
    await tester.tap(einrichtenFinder);
    await tester.pumpAndSettle();
    final tage30Finder = find.byKey(const ValueKey('projektTage-30'));
    expect(tage30Finder, findsOneWidget,
        reason: 'QS-13: Knopf "projektTage-30" muss wählbar sein');
    await tester.ensureVisible(tage30Finder);
    await tester.pumpAndSettle();
    await tester.tap(tage30Finder);
    await tester.pumpAndSettle();

    // Los geht's -> Spiel (Büro, ggf. mit Sprint-Planning-Overlay).
    // Der Startknopf liegt unter dem Falz — erst sichtbar scrollen.
    await tester.ensureVisible(find.byKey(const Key('start-los')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('start-los')));
    await tester.pumpAndSettle();

    // Sprint-Planning, falls es am Starttag offen steht.
    if (find.byKey(const Key('planung-overlay')).evaluate().isNotEmpty) {
      await foto('planung_tag0');
      final zurueck = find.byKey(const Key('zurueck'));
      if (zurueck.evaluate().isNotEmpty) {
        await tester.tap(zurueck.first, warnIfMissed: false);
      } else {
        await tester.tap(find.byKey(const Key('planung-ueberspringen')),
            warnIfMissed: false);
      }
      await tester.pumpAndSettle();
    }
    await foto('buero_tag0');

    // ---- Jeder Bereich ------------------------------------------------
    final bereiche = [
      ('buero', 'buero'),
      ('werkzeuge', 'werkzeuge'),
      ('finanzen', 'finanzen'),
      ('team', 'team'),
      ('firma', 'firma'),
    ];
    for (final (key, name) in bereiche) {
      await tester.tap(find.byKey(Key('bereich-$key')), warnIfMissed: false);
      await tester.pumpAndSettle();
      await foto('bereich_$name');
    }

    // ---- Team-Untertabs (Besetzung, Regeln, Kalender, Zeremonien) -----
    await tester.tap(find.byKey(const Key('bereich-team')),
        warnIfMissed: false);
    await tester.pumpAndSettle();
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byKey(Key('team-untertab-$i')),
          warnIfMissed: false);
      await tester.pumpAndSettle();
      await foto('team_untertab_$i');
    }

    // ---- Firma-Untertabs (Ziele, Analyse, Prognose, Einstellungen) ----
    await tester.tap(find.byKey(const Key('bereich-firma')),
        warnIfMissed: false);
    await tester.pumpAndSettle();
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byKey(Key('firma-untertab-$i')),
          warnIfMissed: false);
      await tester.pumpAndSettle();
      await foto('firma_untertab_$i');
    }

    // ---- Finanzen-Untertabs (Übersicht, GuV, Bilanz, Geldfluss, Inv.) -
    // Die Werkzeug-Untertabs tragen KEINE Keys (nur Team/Firma tun das) —
    // sie werden wie in tool_skin_untertabs_test per Titel angetippt.
    await tester.tap(find.byKey(const Key('bereich-finanzen')),
        warnIfMissed: false);
    await tester.pumpAndSettle();
    const finanzenTabs = [
      'Übersicht',
      'GuV',
      'Bilanz',
      'Geldfluss',
      'Investitionen'
    ];
    for (var i = 0; i < finanzenTabs.length; i++) {
      await _tabAntippen(tester, finanzenTabs[i]);
      await foto('finanzen_untertab_$i');
    }

    // ---- Werkzeug-Phasen samt Untertabs ------------------------------
    // Die Schnell-Konfiguration aktiviert: Planung, Entwicklung,
    // Integration, Kommunikation (Finanzen ist als eigener Bereich oben
    // erfasst). Betrieb ist aus.
    final phasen = <String, List<String>>{
      'Planung': ['Backlog', 'Sprint', 'Schätzung', 'Roadmap'],
      'Entwicklung': ['Board', 'Merge Requests', 'Code-Review', 'Tech-Debt'],
      'Integration': ['Pipelines', 'Versionen', 'Branches', 'Releases'],
      'Kommunikation': ['Posteingang', 'Kunde', 'Intern', 'Markt'],
    };
    await tester.tap(find.byKey(const Key('bereich-werkzeuge')),
        warnIfMissed: false);
    await tester.pumpAndSettle();
    for (final MapEntry(key: titel, value: tabs) in phasen.entries) {
      await tester.tap(find.text(titel).first, warnIfMissed: false);
      await tester.pumpAndSettle();
      await foto('werkzeug_${titel.toLowerCase()}');
      for (var i = 0; i < tabs.length; i++) {
        await _tabAntippen(tester, tabs[i]);
        await foto('werkzeug_${titel.toLowerCase()}_tab_$i');
      }
    }

    // ---- Das Raetsel & Akademie (Entwicklung > Code-Review) ----------
    await tester.tap(find.text('Entwicklung').first, warnIfMissed: false);
    await tester.pumpAndSettle();
    await _tabAntippen(tester, 'Code-Review');
    await foto('raetsel_anfrage');

    // FIX-01 / TR-01 / QS-13: Zeigt den Leerzustand mit dem Akademie-Knopf,
    // besucht in der Akademie ein gesperrtes Abzeichen und den Einstufungstest.
    final akademieKnopf = find.byKey(const Key('code-review-akademie-knopf'));
    if (akademieKnopf.evaluate().isNotEmpty) {
      await tester.tap(akademieKnopf);
      await tester.pumpAndSettle();
      await foto('akademie_ansicht');

      // QS-13 (UX-18): Gesperrtes Abzeichen antippen und Info-Dialog fotografieren.
      final abzeichenChip =
          find.byKey(const Key('akademie-abzeichen-modul-1-meister'));
      expect(abzeichenChip, findsOneWidget);
      await tester.ensureVisible(abzeichenChip);
      await tester.pumpAndSettle();
      await tester.tap(abzeichenChip);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('abzeichen-info-dialog')), findsOneWidget);
      await foto('abzeichen_gesperrt');
      await tester.tap(find.byKey(const Key('abzeichen-info-schliessen')));
      await tester.pumpAndSettle();

      // QS-13 (UX-17): Einstufungstest oeffnen, fotografieren und sauber abbrechen.
      final einstufungKnopf =
          find.byKey(const Key('akademie-einstufung-knopf'));
      expect(einstufungKnopf, findsOneWidget);
      await tester.ensureVisible(einstufungKnopf);
      await tester.pumpAndSettle();
      await tester.tap(einstufungKnopf);
      await tester.pumpAndSettle();
      expect(find.textContaining('Einstufungstest (1/3)'), findsOneWidget);
      await foto('einstufungstest');
      tester.state<NavigatorState>(find.byType(Navigator).last).maybePop();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('einstufung-abbrechen-knopf')));
      await tester.pumpAndSettle();

      // PRF-01: Zurück aus der Akademie über akademie-zurueck
      final backAkademie = find.byKey(const Key('akademie-zurueck'));
      if (backAkademie.evaluate().isNotEmpty) {
        await tester.tap(backAkademie);
        await tester.pumpAndSettle();
      } else {
        await tester.tap(find.byKey(const Key('bereich-werkzeuge')),
            warnIfMissed: false);
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Entwicklung').first, warnIfMissed: false);
      await tester.pumpAndSettle();
      await _tabAntippen(tester, 'Code-Review');
    }

    // QS-13 (UX-15 & UX-16): Einen PR-Merge und offene Bugs erzeugen, damit
    // Code-Review mit offener Anfrage und die Meldungsliste mit Einträgen
    // in der echten SpielShell fotografiert werden.
    final shellState = tester.state(find.byType(SpielShell)) as dynamic;
    shellState.firma.engine.apply(
      const SimEvent(0, EventType.featureMerged, 'Auth-Modul', 2),
    );
    shellState.firma.engine.s.setzeFuerEngine(openBugs: 2, ciGreen: false);
    tester.element(find.byType(SpielShell)).markNeedsBuild();
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('code-review-anfrage')), findsOneWidget);
    await foto('code_review_anfrage');

    // QS-13 (UX-15): Meldungsliste über die Glocke öffnen und fotografieren.
    await tester.tap(find.byKey(const Key('kopf-glocke')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('meldungen-dialog')), findsOneWidget);
    await foto('meldungsliste');
    await tester.tap(find.text('Schließen'));
    await tester.pumpAndSettle();

    // OffeneBugs/ciGreen wieder auf sauberen Startwert zurücksetzen, bevor das Rätsel gelöst wird.
    shellState.firma.engine.s.setzeFuerEngine(openBugs: 0, ciGreen: true);
    tester.element(find.byType(SpielShell)).markNeedsBuild();
    await tester.pumpAndSettle();

    final oeffnenFinder = find.text('Öffnen');
    if (oeffnenFinder.evaluate().isNotEmpty) {
      await tester.tap(oeffnenFinder.first, warnIfMissed: false);
      await tester.pumpAndSettle();
      await foto('raetsel_sheet');
      if (find.byKey(const Key('raetsel-option-0')).evaluate().isNotEmpty) {
        await tester.tap(find.byKey(const Key('raetsel-option-0')),
            warnIfMissed: false);
      } else if (find.byKey(const Key('code-zeile-1')).evaluate().isNotEmpty) {
        await tester.tap(find.byKey(const Key('code-zeile-1')),
            warnIfMissed: false);
      } else if (find
          .byKey(const Key('ordnen-pruefen'))
          .evaluate()
          .isNotEmpty) {
        await tester.tap(find.byKey(const Key('ordnen-pruefen')),
            warnIfMissed: false);
      } else if (find.byKey(const Key('baustein-0')).evaluate().isNotEmpty) {
        await tester.tap(find.byKey(const Key('baustein-0')),
            warnIfMissed: false);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('luecke-pruefen')),
            warnIfMissed: false);
      } else if (find.byKey(const Key('testfall-0')).evaluate().isNotEmpty) {
        await tester.tap(find.byKey(const Key('testfall-0')),
            warnIfMissed: false);
      }
      await tester.pumpAndSettle();
      await foto('raetsel_aufloesung');
      await tester.tap(find.byKey(const Key('raetsel-weiter')),
          warnIfMissed: false);
      await tester.pumpAndSettle();
    }

    // ---- 30 Spieltage -------------------------------------------------
    // Zurück ins Büro, dann tagweise vorspulen; Planning und Entscheidungen
    // unterbrechen den Zug und werden (einmalig) fotografiert.
    await tester.tap(find.byKey(const Key('bereich-buero')),
        warnIfMissed: false);
    await tester.pumpAndSettle();

    var planungGesehen = 0;
    var entscheidungGesehen = false;
    var insolvent = false;

    Future<bool> raeumeDialoge() async {
      // Entscheidung/Huerde als Karte: einmal fotografieren, dann erste
      // Option waehlen, damit der Zug weitergeht.
      final karte = find.byType(EreignisKarte);
      if (karte.evaluate().isNotEmpty) {
        if (!entscheidungGesehen) {
          await foto('entscheidung');
          entscheidungGesehen = true;
        }
        var option = find.descendant(
          of: karte,
          matching: find.byWidgetPredicate(
            (w) => (w.key is ValueKey &&
                (((w.key as ValueKey).value is String) &&
                    (((w.key as ValueKey).value as String)
                            .startsWith('huerde-option-') ||
                        ((w.key as ValueKey).value as String)
                            .startsWith('entscheidung-option-')))),
          ),
        );
        if (option.evaluate().isEmpty) {
          option =
              find.descendant(of: karte, matching: find.byType(EreignisOption));
        }
        if (option.evaluate().isNotEmpty) {
          await tester.tap(option.first, warnIfMissed: false);
          await tester.pumpAndSettle();
        }
        return true;
      }
      // Insolvenz-Rettung: Ende der Partie, einmal fotografieren.
      if (find.textContaining('Insolvenz').evaluate().isNotEmpty) {
        insolvent = true;
        return true;
      }
      // Sprint-Planning: fotografieren (die ersten beiden Male), dann
      // Vorschlag uebernehmen und Sprint starten, damit das Projekt Sterne holt.
      if (find.byKey(const Key('planung-overlay')).evaluate().isNotEmpty) {
        if (planungGesehen < 2) {
          await foto('planung_sprint');
          planungGesehen++;
        }
        final vorschlag = find.byKey(const Key('vorschlag-uebernehmen'));
        final abschliessen = find.byKey(const Key('planung-abschliessen'));
        if (vorschlag.evaluate().isNotEmpty) {
          await tester.tap(vorschlag.first, warnIfMissed: false);
          await tester.pumpAndSettle();
        }
        if (abschliessen.evaluate().isNotEmpty) {
          await tester.tap(abschliessen.first, warnIfMissed: false);
          await tester.pumpAndSettle();
          return true;
        }
        final zurueck = find.byKey(const Key('zurueck'));
        if (zurueck.evaluate().isNotEmpty) {
          await tester.tap(zurueck.first, warnIfMissed: false);
        } else {
          await tester.tap(find.byKey(const Key('planung-ueberspringen')),
              warnIfMissed: false);
        }
        await tester.pumpAndSettle();
        return true;
      }
      return false;
    }

    for (var tag = 1; tag <= 30 && !insolvent; tag++) {
      if (find.byKey(const Key('naechsterTag')).evaluate().isEmpty) break;
      await tester.tap(find.byKey(const Key('naechsterTag')),
          warnIfMissed: false);
      await tester.pumpAndSettle();
      // Dialoge/Planning abräumen (maximal ein paar Durchgänge).
      for (var i = 0; i < 6; i++) {
        final abgeraeumt = await raeumeDialoge();
        if (!abgeraeumt) break;
      }
      if (insolvent) break;
      // An ausgewählten Tagen einen Blick aufs Büro festhalten.
      if (tag % 5 == 1 || tag == 30) {
        await foto('tag_$tag');
      }
    }

    // QS-09: Bis zum echten Projektabschluss (Tag 90 + etwaiger Verzug)
    // vorruecken, damit das Spielende-Bild den Abschluss mit Sternen zeigt.
    for (var extra = 0;
        extra < 90 &&
            !insolvent &&
            find.text('Projektabschluss').evaluate().isEmpty &&
            find.byKey(const Key('naechsterTag')).evaluate().isNotEmpty;
        extra++) {
      await tester.tap(
        find.byKey(const Key('naechsterTag')),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();
      for (var i = 0; i < 6; i++) {
        final abgeraeumt = await raeumeDialoge();
        if (!abgeraeumt) break;
      }
    }

    // ---- Spielende (QS-13: spielende_sieg & spielende_niederlage) -------
    if (insolvent) {
      await foto('spielende_insolvenz');
    } else {
      expect(find.text('Projektabschluss'), findsOneWidget);
      await foto('spielende');
    }

    // QS-13: Gewonnenen Abschluss (spielende_sieg) und verlorenen Abschluss
    // (spielende_niederlage) explizit über die echte EndAnsicht fotografieren.
    const siegReport = AbschlussReport(
      firmenname: 'Commit & Co.',
      projektart: 'Web-App / SaaS',
      startKapital: 10000,
      endKapital: 24500,
      umsatz: 32000,
      aufwand: 17500,
      ergebnis: 14500,
      firmenwert: 62000,
      geplanteTage: 30,
      tatsaechlicheTage: 30,
      gespielteTage: 30,
      huerden: 1,
      verloreneTage: 0,
      endQualitaet: 84,
      endReputation: 68,
      offeneBugs: 0,
      merges: 6,
      zeremonienGehalten: 3,
      zeremonienUebersprungen: 0,
      kosten: [],
      einnahmen: [],
      lehren: [],
      insolvent: false,
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: const Key('rundgang'),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData.dark(useMaterial3: true),
          home: const Scaffold(
            backgroundColor: Farben.flaeche0,
            body: SafeArea(
              child: EndAnsicht(
                report: siegReport,
                berater: LokalerBerater(),
                feier: true,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await foto('spielende_sieg');

    const niederlageReport = AbschlussReport(
      firmenname: 'Commit & Co.',
      projektart: 'Web-App / SaaS',
      startKapital: 10000,
      endKapital: -4200,
      umsatz: 6000,
      aufwand: 20200,
      ergebnis: -14200,
      firmenwert: 0,
      geplanteTage: 30,
      tatsaechlicheTage: 48,
      gespielteTage: 24,
      huerden: 4,
      verloreneTage: 9,
      endQualitaet: 42,
      endReputation: 28,
      offeneBugs: 5,
      merges: 2,
      zeremonienGehalten: 1,
      zeremonienUebersprungen: 2,
      kosten: [],
      einnahmen: [],
      lehren: [],
      insolvent: true,
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: const Key('rundgang'),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData.dark(useMaterial3: true),
          home: const Scaffold(
            backgroundColor: Farben.flaeche0,
            body: SafeArea(
              child: EndAnsicht(
                report: niederlageReport,
                berater: LokalerBerater(),
                insolvent: true,
                feier: true,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await foto('spielende_niederlage');

    // ---- 7 Aufgaben-Formate (QA-01) -----------------------------------
    // Bildschirm-Rundgang deckt jedes Format (Frage + Auflösung) mit echter
    // Monospace-Schrift (JetBrainsMono) ab:
    // 1. multipleChoice
    // 2. fehlerzeile
    // 3. ordnen
    // 4. luecke
    // 5. wertVerfolgen
    // 6. versionVergleich
    // 7. testAuswahl
    Future<void> zeigeAufgabe({
      required CodeRaetsel raetsel,
      required String formatName,
      required Future<void> Function() loesung,
    }) async {
      await tester.pumpWidget(
        RepaintBoundary(
          key: const Key('rundgang'),
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData.dark(useMaterial3: true),
            home: Scaffold(
              backgroundColor: Farben.flaeche0,
              body: SafeArea(
                child: RaetselSheet(
                  key: ValueKey('sheet-${raetsel.id}'),
                  raetsel: raetsel,
                  bonusBetrag: 150,
                  prTitel: 'PR: Format $formatName',
                  onAntwort: (_) {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await foto('format_${formatName}_frage');
      await loesung();
      await tester.pumpAndSettle();
      await foto('format_${formatName}_aufloesung');
    }

    // 1. multipleChoice
    final mcAufgabe = CodeRaetselKatalog.alle.first;
    await zeigeAufgabe(
      raetsel: mcAufgabe,
      formatName: 'multiple_choice',
      loesung: () async {
        await tester
            .tap(find.byKey(Key('raetsel-option-${mcAufgabe.richtig}')));
      },
    );

    // 2. fehlerzeile
    final fzAufgabe = CodeRaetselKatalog.alle
        .firstWhere((r) => r.typ == RaetselTyp.fehlerzeile);
    await zeigeAufgabe(
      raetsel: fzAufgabe,
      formatName: 'fehlerzeile',
      loesung: () async {
        if (fzAufgabe.effektiveFehlerZeile == 0) {
          await tester.tap(find.byKey(const Key('raetsel-kein-fehler')));
        } else {
          await tester.tap(
              find.byKey(Key('code-zeile-${fzAufgabe.effektiveFehlerZeile}')));
        }
      },
    );

    // 3. ordnen
    final ordnenAufgabe = CodeRaetsel.ordnen(
      id: 'QA-ORD',
      sprache: RaetselSprache.git,
      stufe: 2,
      thema: 'Git-Flow',
      ungeordneteZeilen: [
        'git checkout -b feature/login',
        'git commit -m "feat: login"',
        'git push origin feature/login',
      ],
      richtigeReihenfolge: [0, 1, 2],
      frage: 'Bringe die Git-Befehle in die richtige Reihenfolge.',
      erklaerung: 'Erst Branch anlegen, dann committen, dann zu remote pushen.',
    );
    await zeigeAufgabe(
      raetsel: ordnenAufgabe,
      formatName: 'ordnen',
      loesung: () async {
        await tester.tap(find.byKey(const Key('ordnen-pruefen')));
      },
    );

    // 4. luecke
    final lueckeAufgabe = CodeRaetsel.luecke(
      id: 'QA-LUECKE',
      sprache: RaetselSprache.python,
      stufe: 2,
      thema: 'Bedingungen',
      code: [
        'alter = 18',
        '___ alter >= 18:',
        '    print("Volljährig")',
      ],
      bausteine: ['if', 'while', 'for', 'else'],
      gueltigeLoesungen: [
        ['if']
      ],
      frage: 'Fülle die Lücke mit dem passenden Baustein.',
      erklaerung: 'Für Verzweigungen wird das Schlüsselwort if verwendet.',
    );
    await zeigeAufgabe(
      raetsel: lueckeAufgabe,
      formatName: 'luecke',
      loesung: () async {
        await tester.tap(find.byKey(const Key('baustein-0')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('luecke-pruefen')));
      },
    );

    // 5. wertVerfolgen
    final traceAufgabe = CodeRaetsel.wertVerfolgen(
      id: 'QA-TRACE',
      sprache: RaetselSprache.python,
      stufe: 2,
      thema: 'Schleifen',
      code: [
        'x = 1',
        'x = x + 3',
        'x = x * 2',
      ],
      zielVariable: 'x',
      zielZeile: 3,
      spuren: [
        {
          'zeile': 1,
          'variablen': {'x': 1}
        },
        {
          'zeile': 2,
          'variablen': {'x': 4}
        },
        {
          'zeile': 3,
          'variablen': {'x': 8}
        },
      ],
      frage: 'Welchen Wert hat x am Ende?',
      optionen: ['8', '7', '4', '2'],
      richtig: 0,
      erklaerung: 'x startet bei 1, wird zu 4, dann zu 8 verdoppelt.',
      fehlschluss: {1: 'x = x * 2 verdoppelt 4 zu 8, nicht 7.'},
    );
    await zeigeAufgabe(
      raetsel: traceAufgabe,
      formatName: 'wert_verfolgen',
      loesung: () async {
        await tester.tap(find.byKey(const Key('trace-schritt')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('trace-schritt')));
        await tester.pumpAndSettle();
        await tester
            .tap(find.byKey(Key('raetsel-option-${traceAufgabe.richtig}')));
      },
    );

    // 6. versionVergleich
    final vergleichAufgabe = CodeRaetsel.versionVergleich(
      id: 'QA-VERGL',
      sprache: RaetselSprache.python,
      stufe: 2,
      thema: 'Clean Code',
      codeA: [
        'def ist_positiv(x):',
        '    if x > 0: return True',
        '    return False',
      ],
      codeB: [
        'def ist_positiv(x):',
        '    return x > 0',
      ],
      bessereVersion: 1, // B
      kriterien: [
        'Prägnanter und idiomatisch sauberer',
        'Geringerer Speicherverbrauch',
        'Unterstützt Multithreading',
      ],
      richtigesKriterium: 0,
      frage: 'Welche Version würdest du mergen und warum?',
      erklaerung:
          'Version B nutzt den Vergleichsausdruck direkt als Rückgabewert.',
    );
    await zeigeAufgabe(
      raetsel: vergleichAufgabe,
      formatName: 'version_vergleich',
      loesung: () async {
        await tester.tap(find.byKey(const Key('version-b')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('kriterium-0')));
      },
    );

    // 7. testAuswahl
    final testAuswahlAufgabe = CodeRaetselKatalog.testAuswahlAufgaben.first;
    await zeigeAufgabe(
      raetsel: testAuswahlAufgabe,
      formatName: 'test_auswahl',
      loesung: () async {
        await tester.tap(find.byKey(Key(
            'testfall-${testAuswahlAufgabe.fehlschlagenderTest ?? testAuswahlAufgabe.richtig}')));
      },
    );

    // Abnahme: mindestens 60 Bilder abgelegt (inkl. aller Formate & Akademie).
    final bilder = zielDir
        .listSync()
        .where((f) => f is File && f.path.endsWith('.png'))
        .length;
    // ignore: avoid_print
    print('Rundgang ($variante): $bilder PNG-Bilder unter $zielPfad/');
    expect(bilder, greaterThanOrEqualTo(60));
    expect(overflowGefunden, isFalse,
        reason: 'RenderFlex-Überlauf aufgetreten ($variante)!');
  });
}
