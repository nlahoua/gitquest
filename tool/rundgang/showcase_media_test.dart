// Showcase-Medien-Generator (Step 3) — erzeugt 4 deterministische PNGs mit
// echten Schriften (Roboto, MaterialIcons, JetBrainsMono) unter `docs/media/`.
//
// Aufruf:
//   flutter test --no-pub -j 1 tool/rundgang/showcase_media_test.dart

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/backlog.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/git_flow.dart';
import 'package:gitquest/core/heute.dart';
import 'package:gitquest/core/kampagne.dart';
import 'package:gitquest/core/lagebild.dart';
import 'package:gitquest/core/perspektive.dart';
import 'package:gitquest/core/pm_algorithmen.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/scrum.dart';
import 'package:gitquest/core/spielstand.dart';
import 'package:gitquest/main.dart';
import 'package:gitquest/render/analyse_daten.dart';
import 'package:gitquest/render/git_flow_ansicht.dart';
import 'package:gitquest/render/marke.dart';
import 'package:gitquest/render/planung_skin.dart';
import 'package:gitquest/render/pm_workbench_karte.dart';
import 'package:gitquest/render/rollen_dashboard.dart';
import 'package:gitquest/render/theme.dart';
import 'package:gitquest/spiel/spiel_beratung_rechner.dart';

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
  throw StateError('Flutter-Root nicht gefunden');
}

Future<ByteData> _fontBytes(String pfad) async {
  final bytes = await File(pfad).readAsBytes();
  return ByteData.sublistView(bytes);
}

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

Firma _baueDemoFirma() {
  final eng = EconomyEngine(const Balancing(), 22000, 90, Projektart.software);
  eng.abnahme(1, 'Vertragsanzahlung', 8000, formel: 'Anzahlung');
  for (var t = 2; t <= 38; t++) {
    if (t % 3 == 0) {
      eng.apply(SimEvent(t, EventType.featureMerged, 'Feature-$t', 2));
    }
    if (t % 7 == 0) {
      eng.apply(SimEvent(t, EventType.reviewDone, 'PR-Review-$t', 1));
    }
    if (t == 14 || t == 28) {
      eng.apply(SimEvent(t, EventType.release, 'v1.${t ~/ 14}.0', 2));
    }
    if (t == 21) {
      eng.apply(SimEvent(t, EventType.bugAged, 'Auth-Session Timeout', 1));
    }
    if (t % 10 == 0) {
      eng.buche(t, 'Abnahme Sprint ${t ~/ 10}', '24 P x 430 EUR', 10320,
          LedgerArt.abnahme);
    }
    eng.closeDay(t);
  }
  return Firma(
    'Commit & Co. GmbH',
    eng,
    projektart: Projektart.software,
    startKapital: 22000,
    dayOf90: 38,
    scrum: ScrumPlan.fuer(90, sprintTage: 10),
  );
}

Future<void> _knipse(
  WidgetTester tester,
  String ausgabePfad, {
  double pixelRatio = 2.0,
}) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const Key('showcase-capture')),
  );
  final ui.Image? bild = await tester.runAsync(
    () => boundary.toImage(pixelRatio: pixelRatio),
  );
  final ByteData? bytes = await tester.runAsync<ByteData?>(
    () => bild!.toByteData(format: ui.ImageByteFormat.png),
  );
  File(ausgabePfad)
    ..parent.createSync(recursive: true)
    ..writeAsBytesSync(bytes!.buffer.asUint8List());
}

void main() {
  setUpAll(_ladeSchriften);

  testWidgets('Erzeugt 4 CTO-Showcase-Screenshots unter docs/media/',
      (tester) async {
    SimBeratungsRechner.konfiguriere(nutzeIsolate: false, laeufe: 30);
    addTearDown(SimBeratungsRechner.zuruecksetzen);

    final firma = _baueDemoFirma();
    const tag = 38;

    // 1) 01_cto_role_dashboard.png (393x852 mobile CTO Dashboard)
    tester.view.physicalSize = const Size(393 * 2, 852 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    final lagebild = LagebildRechner.berechne(
      rolle: SpielerRolle.cto,
      firma: firma,
      tagOverride: tag,
    );
    final aufgaben = aufgabenFuerRolle(
      firma,
      aktiveRolle: SpielerRolle.cto,
      offeneEntscheidung: false,
      tag: tag,
    );

    await tester.pumpWidget(
      RepaintBoundary(
        key: const Key('showcase-capture'),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: markenThemeDunkel(),
          home: Scaffold(
            backgroundColor: Marke.hintergrund,
            body: SafeArea(
              child: RollenDashboardAnsicht(
                firma: firma,
                tag: tag,
                lagebild: lagebild,
                aufgaben: aufgaben,
                kasseDelta: 680,
                onRolleWechseln: (_) {},
                onAufgabeTippen: (_) {},
                onKennzahlTippen: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _knipse(tester, 'docs/media/01_cto_role_dashboard.png',
        pixelRatio: 2.0);

    // 2) 02_wsjf_cpm_planning.png (393x852 Sprint Planning + WSJF/Knapsack)
    final opt = WsjfKnapsackOptimierer.optimiereSprint(
      const SprintPlan(nummer: 4, sprintTage: 10, art: Projektart.software),
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: const Key('showcase-capture'),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: markenThemeDunkel(),
          home: Scaffold(
            backgroundColor: Marke.hintergrund,
            body: SafeArea(
              child: PlanningAnsicht(
                plan: opt.optimalerPlan,
                sprintNummer: 4,
                initialerTab: 1,
                onZiehen: (_) {},
                onZuruecklegen: (_) {},
                onUebernehmen: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _knipse(tester, 'docs/media/02_wsjf_cpm_planning.png',
        pixelRatio: 2.0);

    // 3) 04_evm_analytics_gitflow.png (900x760 PM Analytics + 5-Lane Git Flow)
    tester.view.physicalSize = const Size(960, 720);
    tester.view.devicePixelRatio = 1.0;
    final daten = AnalyseDaten(firma: firma, tag: tag);
    final gitGraph = GitFlow.aus(firma.repoVerlauf);

    await tester.pumpWidget(
      RepaintBoundary(
        key: const Key('showcase-capture'),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: markenThemeDunkel(),
          home: Scaffold(
            backgroundColor: Marke.hintergrund,
            body: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Expanded(
                    flex: 5,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: PmEvmGraph(
                            bericht: daten.evmBericht,
                            hoehe: 135,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: PmCpmSlackGraph(
                            cpm: daten.cpmErgebnis,
                            hoehe: 135,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    flex: 6,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Marke.kartenFlaeche,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: GitFlowAnsicht(firma: firma, graph: gitGraph),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _knipse(tester, 'docs/media/04_evm_analytics_gitflow.png',
        pixelRatio: 1.5);

    // 4) 03_browser_web_edition.png (1280x720 Desktop Web Edition Live Shell)
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    await tester.pumpWidget(
      RepaintBoundary(
        key: const Key('showcase-capture'),
        child: CommitCoApp(
          spielstandSpeicher: SpeicherImSpeicher(),
          rekordSpeicher: RekordSpeicherImSpeicher(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menue-neues-spiel')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('start-los')));
    await tester.tap(find.byKey(const Key('start-los')));
    await tester.pumpAndSettle();
    if (find.byKey(const Key('zurueck')).evaluate().isNotEmpty) {
      await tester.tap(find.byKey(const Key('zurueck')).first);
      await tester.pumpAndSettle();
    }
    await _knipse(tester, 'docs/media/03_browser_web_edition.png',
        pixelRatio: 1.0);
  });
}
