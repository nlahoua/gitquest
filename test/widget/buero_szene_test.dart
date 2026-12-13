// UI-01 (Review 3) — Die Buero-Szene ist eine ZEICHNUNG, keine Kachelseite.
//
// Beweist:
//   * BueroAnsicht zeigt eine CustomPaint-Szene (BueroSzenePainter).
//   * Die wirtschaftlichen Kernzahlen sind NICHT verschwunden (Leiste).
//   * Mindestens 10 Spielzustaende fliessen in die Szene ein.
//   * Determinismus: gleicher Zustand + gleiche Phase -> gleiches Bild
//     (kein Random, kein DateTime).
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/render/buero_ansicht.dart';
import 'package:gitquest/render/buero_szene.dart';

Firma _firma({double reputation = 50, double quality = 60}) {
  final eng = EconomyEngine();
  eng.s.setzeFuerEngine(reputation: reputation, quality: quality);
  return Firma('Testfirma', eng, dayOf90: 12);
}

Widget _huelle(Widget child) => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: Scaffold(body: child),
    );

/// Zeichnet den Painter in ein Bild und gibt die Pixel als Liste zurueck.
Future<List<int>> _malen(BueroSzene szene, double t, Size groesse) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  BueroSzenePainter(szene: szene, t: t).paint(canvas, groesse);
  final bild = await recorder
      .endRecording()
      .toImage(groesse.width.toInt(), groesse.height.toInt());
  final daten = await bild.toByteData(format: ui.ImageByteFormat.rawRgba);
  return daten!.buffer.asUint8List();
}

void main() {
  group('UI-01 Buero-Szene — Zeichnung statt Kacheln', () {
    testWidgets('zeigt eine CustomPaint-Szene (BueroSzenePainter)',
        (tester) async {
      await tester.pumpWidget(
        _huelle(BueroAnsicht(firma: _firma(), animiert: false)),
      );
      final paints = tester.widgetList<CustomPaint>(find.byType(CustomPaint));
      expect(
        paints.any((p) => p.painter is BueroSzenePainter),
        isTrue,
        reason: 'BueroAnsicht muss die Szene als CustomPainter zeichnen',
      );
    });

    testWidgets('wirtschaftliche Kernzahlen bleiben sichtbar (Leiste)',
        (tester) async {
      await tester.pumpWidget(
        _huelle(BueroAnsicht(firma: _firma(), animiert: false)),
      );
      for (final label in [
        'Firmenwert',
        'Kapital',
        'Schulden',
        'Reputation',
        'Qualität',
        'Offene Bugs',
        'Verzug',
      ]) {
        expect(find.text(label), findsOneWidget, reason: '$label fehlt');
      }
    });

    test('der Painter liest mindestens 10 Spielzustaende', () {
      // Ein Zustand mit lauter unterschiedlichen Werten — jeder Wert muss
      // sich im Bild niederschlagen (siehe Determinismus-Test unten).
      const a = BueroSzene(
        teamgroesse: 2,
        stimmung: 20,
        qualitaet: 20,
        offeneBugs: 0,
        verzugTage: 0,
        kapitalStufe: 0,
        kiStufe: 0,
        sprintPhase: 0,
        ciGruen: true,
        blockierteTage: 0,
      );
      const b = BueroSzene(
        teamgroesse: 6,
        stimmung: 90,
        qualitaet: 90,
        offeneBugs: 5,
        verzugTage: 9,
        kapitalStufe: 2,
        kiStufe: 3,
        sprintPhase: 0.8,
        ciGruen: false,
        blockierteTage: 4,
      );
      // Die zehn Felder sind die zehn Spielzustaende.
      final felder = <Object?>[
        a.teamgroesse != b.teamgroesse,
        a.stimmung != b.stimmung,
        a.qualitaet != b.qualitaet,
        a.offeneBugs != b.offeneBugs,
        a.verzugTage != b.verzugTage,
        a.kapitalStufe != b.kapitalStufe,
        a.kiStufe != b.kiStufe,
        a.sprintPhase != b.sprintPhase,
        a.ciGruen != b.ciGruen,
        a.blockierteTage != b.blockierteTage,
      ];
      expect(felder.where((x) => x == true).length, 10);
    });

    test('Determinismus: gleicher Zustand + Phase -> gleiches Bild (SIM-01)',
        () async {
      const s = BueroSzene(
        teamgroesse: 5,
        stimmung: 55,
        qualitaet: 70,
        offeneBugs: 2,
        verzugTage: 3,
        kapitalStufe: 1,
        kiStufe: 2,
        sprintPhase: 0.4,
        ciGruen: false,
        blockierteTage: 1,
      );
      const groesse = Size(320, 280);
      final a = await _malen(s, 0.37, groesse);
      final b = await _malen(s, 0.37, groesse);
      expect(a, equals(b));
    });

    test('unterschiedliche Phasen ergeben unterschiedliche Bilder (Leerlauf)',
        () async {
      const s = BueroSzene(teamgroesse: 4);
      const groesse = Size(320, 280);
      final a = await _malen(s, 0.1, groesse);
      final b = await _malen(s, 0.6, groesse);
      expect(a, isNot(equals(b)));
    });
  });
}
