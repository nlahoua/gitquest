// AN-03: Die Monte-Carlo-BERATUNG steht an den drei Einbauorten.
//
// WARUM DIESER TEST:
//   Die Abnahme verlangt, dass die drei Einbauorte Siegchance UND p10/p90
//   des Endkapitals zeigen. Der Kern ist unit-getestet (sim_beratung_test.dart);
//   HIER wird belegt, dass die Karte an den drei Orten WIRKLICH erscheint:
//     1. PLANNING   — im Sprint-Planning-Overlay.
//     2. TEAMWAHL   — im Team-Overlay.
//     3. SITUATION  — in der Situations-Karte (EreignisKarte) vor einer
//                     Wahl mit Chance.
//
//   Und dass der Kopfzeilen-Knopf des alten Modus WEG ist — der eigene
//   Modus lebt im Menue (siehe kopfzeile_simulation_knopf_test.dart).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/main.dart';
import 'package:gitquest/render/ereignis_karte.dart';
import 'package:gitquest/spiel/spiel_beratung_rechner.dart';

Widget _huelle(SpielKonfiguration k) => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: SpielShell(konfig: k),
    );

/// Die Beratungs-Karte: existiert, und nennt Siegchance UND das
/// Endkapitalband (p10–p90).
Future<void> _beratungPruefen(WidgetTester tester,
    {required String ort}) async {
  expect(find.byKey(const Key('sim-beratung')), findsWidgets,
      reason: '$ort: Beratungs-Karte fehlt');
  final sieg = find.byKey(const Key('sim-beratung-sieg'));
  expect(sieg, findsWidgets, reason: '$ort: Siegchance fehlt');
  final toggle = find.byKey(const Key('sim-beratung-details-toggle'));
  if (toggle.evaluate().isNotEmpty) {
    await tester.tap(toggle.first);
    await tester.pumpAndSettle();
  }
  final kapital = find.byKey(const Key('sim-beratung-kapital'));
  expect(kapital, findsWidgets, reason: '$ort: Endkapitalband p10–p90 fehlt');
}

void main() {
  setUp(() {
    SimBeratungsRechner.konfiguriere(nutzeIsolate: false, laeufe: 30);
  });
  tearDown(SimBeratungsRechner.zuruecksetzen);

  testWidgets('AN-03 Einbauort 1: das Planning zeigt die Beratung',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_huelle(const SpielKonfiguration()));
    await tester.pumpAndSettle();

    // Tag 1 = Sprint-Starttag: das Planning oeffnet sich automatisch.
    await tester.tap(find.byKey(const Key('naechsterTag')),
        warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('planung-overlay')), findsOneWidget);
    await _beratungPruefen(tester, ort: 'Planning');
    expect(tester.takeException(), isNull);
  });

  testWidgets('AN-03 Einbauort 2: die Teamwahl zeigt die Beratung',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_huelle(const SpielKonfiguration()));
    await tester.pumpAndSettle();

    // NAV-03: Die Teamwahl ist der Team-Bereich.
    await tester.tap(find.byKey(const Key('bereich-team')));
    await tester.pumpAndSettle();

    await _beratungPruefen(tester, ort: 'Teamwahl');
    expect(tester.takeException(), isNull);
  });

  testWidgets('AN-03 Einbauort 3: die Situation mit Chance zeigt die Beratung',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_huelle(const SpielKonfiguration()));
    await tester.pumpAndSettle();

    // Am Starttag zuerst das Planning beiseitelegen/ueberspringen — dann erscheint die
    // Situations-Karte (EreignisKarte) mit der Chance.
    await tester.tap(find.byKey(const Key('naechsterTag')),
        warnIfMissed: false);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('planung-ueberspringen')),
        warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(find.byType(EreignisKarte), findsOneWidget,
        reason: 'Die Situations-Karte muss offen sein.');

    // UX-10 Abnahme: Die Entscheidungskarte zeigt ohne Tipp keinen Text "p10"
    expect(find.textContaining('p10'), findsNothing,
        reason: 'UX-10: Entscheidungskarte darf ohne Tipp kein p10 zeigen');

    // Sitzt die Beratung IN der Ereignis-Karte?
    final inKarte = find.descendant(
      of: find.byType(EreignisKarte),
      matching: find.byKey(const Key('sim-beratung')),
    );
    expect(inKarte, findsOneWidget,
        reason: 'Situation: Beratungs-Karte fehlt in der Ereignis-Karte');

    // Kasten aufklappen
    await tester.tap(find.byKey(const Key('sim-beratung-aufklappen')));
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(EreignisKarte),
        matching: find.byKey(const Key('sim-beratung-sieg')),
      ),
      findsOneWidget,
      reason: 'Situation: Siegchance fehlt',
    );

    // Details aufklappen
    await tester.tap(find.byKey(const Key('sim-beratung-details-toggle')));
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(EreignisKarte),
        matching: find.byKey(const Key('sim-beratung-kapital')),
      ),
      findsOneWidget,
      reason: 'Situation: Endkapitalband p10–p90 fehlt',
    );
    expect(tester.takeException(), isNull);
  });
}
