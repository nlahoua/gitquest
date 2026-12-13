// AV-07 — Barrierefreiheit: die zentralen Bedienelemente tragen ein
// Semantics-Label.
//
// WAS HIER GEPRUEFT WIRD — und warum:
//   Ein Screenreader liest vor, was als Semantics hinterlegt ist. Icons
//   allein („Funktionsbilder") und reine CustomPaint-Grafiken sind fuer ihn
//   stumm. Dieser Test baut die KERN-Widgets und prueft, dass jedes ein
//   Semantics-Label traegt — sonst waere die Barrierefreiheit nur behauptet.
//
// Vorgehen: `tester.ensureSemantics()` schaltet den Semantics-Baum ein, dann
// sucht `find.bySemanticsLabel(...)` das erwartete Label. Ein Test je
// Kern-Widget-Klasse, wie in der Anforderung verlangt.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/abschluss.dart';
import 'package:gitquest/core/berater.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/sterne.dart';
import 'package:gitquest/render/analyse_daten.dart';
import 'package:gitquest/render/analyse_seite.dart';
import 'package:gitquest/render/ereignis_karte.dart';
import 'package:gitquest/render/hauptmenue.dart';
import 'package:gitquest/spiel/abschluss_ansichten.dart';

void main() {
  testWidgets('AV-07: die Menue-Kachel traegt ein Semantics-Label',
      (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: MenueKachel(
          icon: Icons.add_circle_outline_rounded,
          titel: 'Neues Spiel',
          untertitel: 'Projektart, Zeit und Team wählen',
          onTap: () {},
        ),
      ),
    ));
    expect(find.bySemanticsLabel(RegExp('Neues Spiel')), findsWidgets);
    handle.dispose();
  });

  testWidgets('AV-07: das Hauptmenue beschriftet seine Kacheln',
      (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(MaterialApp(
      home: Hauptmenue(
        onNeuesSpiel: () {},
        version: '1.0.0',
      ),
    ));
    // Der Menue-Titel selbst plus mindestens eine benannte Kachel.
    expect(find.bySemanticsLabel(RegExp('Neues Spiel')), findsWidgets);
    expect(find.bySemanticsLabel(RegExp('Einstellungen')), findsWidgets);
    handle.dispose();
  });

  testWidgets('AV-07: die Ereigniskarte ist als Dialog benannt',
      (tester) async {
    final handle = tester.ensureSemantics();
    // Ein Dialog braucht einen Overlay/Route-Kontext — sonst rendert er
    // ohne Semantics-Baum. Deshalb ueber einen echten Screen oeffnen.
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (ctx) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => showDialog<void>(
                context: ctx,
                builder: (_) => EreignisKarte(
                  thema: 'insolvenz',
                  titel: 'Insolvenz',
                  text: 'Das Eigenkapital ist aufgebraucht.',
                  optionen: [
                    EreignisOption(
                      titel: 'Brückenkredit aufnehmen',
                      handel: 'Kostet Zinsen.',
                      chips: const [],
                      onTap: () {},
                    ),
                  ],
                ),
              ),
              child: const Text('oeffnen'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('oeffnen'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp('Insolvenz')), findsWidgets);
    handle.dispose();
  });

  testWidgets('AV-07: der Sterne-Banner nennt das Ergebnis als Satz',
      (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SterneBanner(
          sterne: Sterne.ausReport(
            imPlus: true,
            insolvent: false,
            ohneVerzug: true,
            qualitaet: 80,
          ),
        ),
      ),
    ));
    expect(find.bySemanticsLabel(RegExp('Sternen')), findsWidgets);
    handle.dispose();
  });

  testWidgets('AV-07: die Analyse-Karten tragen ein Semantics-Label',
      (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(const MaterialApp(
      home: AnalyseSeite(daten: AnalyseDaten()),
    ));
    // Jede Karte traegt ihren „Was zeigt das?"-Satz als Label.
    expect(
      find.bySemanticsLabel(RegExp('Was zeigt das\\?')),
      findsWidgets,
    );
    handle.dispose();
  });

  testWidgets('AV-07: die End-Ansicht beschriftet den Sterne-Kopf',
      (tester) async {
    final handle = tester.ensureSemantics();
    final eng = EconomyEngine(const Balancing(), 10000, 90);
    eng.buche(1, 'Merge: X', 'size 3', 2500, LedgerArt.merge);
    final firma = Firma('Testfirma', eng, startKapital: 10000);
    final report = AbschlussReport.aus(firma);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: EndAnsicht(
          report: report,
          berater: const _NullBerater(),
        ),
      ),
    ));
    expect(find.bySemanticsLabel(RegExp('Stern')), findsWidgets);
    handle.dispose();
  });
}

/// Ein Berater, der sofort ohne Netzzugriff antwortet — fuer den Test.
class _NullBerater implements Berater {
  const _NullBerater();

  @override
  Future<Beratung> berate(AbschlussReport report) async =>
      const Beratung(zusammenfassung: 'Test', quelle: 'lokal');
}
