// TAB-01: Werkzeug-Untertabs sind echte Reiter, nicht mehr Dekoration.
//
// Abnahme: Jeder Untertab in jedem Werkzeug ist antippbar und der aktive
// Inhalt bekommt einen stabilen, funktionalen Key wie
// Key('integration-branches').
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/render/tool_skin.dart';

void main() {
  testWidgets('TAB-01 — jeder Werkzeug-Untertab ist antippbar und keyed',
      (tester) async {
    for (final phase in ProzessPhase.values) {
      final tabs = anmutungFuer(ToolStil.boardOps, phase).tabs;
      var aktiv = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => ToolSkin(
                werkzeugName: 'Test',
                phaseLabel: phase.name,
                tabs: tabs,
                aktivTab: aktiv,
                onTabWechsel: (i) => setState(() => aktiv = i),
                tabKeyPrefix: phase.name,
                child: const Center(child: Text('Inhalt')),
              ),
            ),
          ),
        ),
      );

      for (var i = 0; i < tabs.length; i++) {
        await tester.tap(find.text(tabs[i].titel));
        await tester.pumpAndSettle();
        expect(
          find.byKey(Key('${phase.name}-${tabs[i].schluessel}')),
          findsOneWidget,
          reason: '${phase.name}/${tabs[i].schluessel} muss eigenen Inhalt '
              'aktivieren.',
        );
      }
    }
  });

  testWidgets('TAB-03 — jeder Untertab zeigt Daten- oder Leerzustand-Key',
      (tester) async {
    for (final phase in ProzessPhase.values) {
      final tabs = anmutungFuer(ToolStil.boardOps, phase).tabs;
      for (final tagHatDaten in [false, true]) {
        var aktiv = 0;
        final daten = {
          for (final t in tabs) t.schluessel: tagHatDaten,
        };

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) => ToolSkin(
                  werkzeugName: 'Test',
                  phaseLabel: phase.name,
                  tabs: tabs,
                  aktivTab: aktiv,
                  onTabWechsel: (i) => setState(() => aktiv = i),
                  tabKeyPrefix: phase.name,
                  tabDatenVorhanden: daten,
                  child: const Center(child: Text('Inhalt')),
                ),
              ),
            ),
          ),
        );

        for (var i = 0; i < tabs.length; i++) {
          await tester.tap(find.text(tabs[i].titel));
          await tester.pumpAndSettle();
          final suffix = tagHatDaten ? 'daten' : 'leer';
          expect(
            find.byKey(Key('${phase.name}-${tabs[i].schluessel}-$suffix')),
            findsOneWidget,
            reason: '${phase.name}/${tabs[i].schluessel} braucht bei Tag '
                '${tagHatDaten ? 30 : 1} einen sichtbaren Zustand.',
          );
        }
      }
    }
  });

  test('TAB-04 — maximal fuenf Untertabs mit kurzer Beschriftung', () {
    for (final phase in ProzessPhase.values) {
      final tabs = anmutungFuer(ToolStil.boardOps, phase).tabs;
      expect(tabs.length, lessThanOrEqualTo(5), reason: phase.name);
      for (final tab in tabs) {
        expect(tab.titel.characters.length, lessThanOrEqualTo(14),
            reason: '${phase.name}/${tab.schluessel}: ${tab.titel}');
      }
    }
  });

  testWidgets('TAB-04 — fuenf Untertabs laufen auf 360 dp ohne Overflow',
      (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final tabs = anmutungFuer(ToolStil.boardOps, ProzessPhase.finanz).tabs;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ToolSkin(
            werkzeugName: 'Test',
            phaseLabel: 'finanz',
            tabs: tabs,
            aktivTab: tabs.length - 1,
            tabKeyPrefix: 'finanz',
            child: const Center(child: Text('Inhalt')),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('finanz-investitionen')), findsOneWidget);
  });
}
