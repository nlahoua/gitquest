// Widget-Tests: Teamwahl- und Team-Aenderungs-UI (TW-01/TW-03).
//
// Die Tests halten fest, was die UI ZUSICHERT:
//   * Die TeamWahlKarte zeigt die Wahrheit je Rolle (Satz, Punkte, Fehler)
//     und die Kernzahl EUR/Punkt.
//   * +/-- aendern die Besetzung ueber den Callback — die Karte rechnet
//     NICHTS selbst.
//   * Die drei Vorlagen setzen gueltige Besetzungen.
//   * Der Team-Aenderungs-Screen sperrt Aufstockung/Entlassung, sobald der
//     Sprint-Deckel erreicht ist (kein stiller Klick ins Leere).
//
// Determinismus (SIM-01): feste Katalogdaten, kein Zufall.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/team.dart';
import 'package:gitquest/core/teamwahl.dart';
import 'package:gitquest/core/vertrag.dart';
import 'package:gitquest/render/team_skin.dart';
import 'package:gitquest/render/teamwahl_skin.dart';

Widget _huelle(Widget child) => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: Scaffold(body: SingleChildScrollView(child: child)),
    );

TeamBesetzung _leer(Projektart art) =>
    const TeamBesetzung(wahl: [], projektTage: 90);

void main() {
  group('TeamWahlKarte — Anzeige und Bearbeitung', () {
    testWidgets('zeigt den Kern (EUR/Punkt) und die Rollenkennzahlen', (
      tester,
    ) async {
      final b = TeamBesetzung(
        wahl: [
          Rollenwahl(RollenKatalog.nachId('senior'), 1),
          Rollenwahl(RollenKatalog.nachId('praktikant'), 2),
        ],
        projektTage: 90,
      );
      await tester.pumpWidget(_huelle(TeamWahlKarte(
        besetzung: b,
        art: Projektart.software,
        projektTage: 90,
        onWahlGeaendert: (_) {},
      )));
      await tester.pumpAndSettle();

      // Kernzahl € je Punkt ist sichtbar.
      expect(find.text('€ je Punkt'), findsOneWidget);
      // Der Praktikant erscheint im Angebot (Software: Nachwuchs passt).
      expect(find.byKey(const Key('teamwahl-plus-praktikant')), findsOneWidget);
      expect(find.byKey(const Key('teamwahl-plus-senior')), findsOneWidget);
      // Der Maschinenbau-Ingenieur passt NICHT zu Software — er fehlt.
      expect(find.byKey(const Key('teamwahl-plus-maschinenbau')), findsNothing);
    });

    testWidgets('plus meldet die erhoehte Besetzung zurueck', (tester) async {
      TeamBesetzung? geaendert;
      await tester.pumpWidget(_huelle(TeamWahlKarte(
        besetzung: _leer(Projektart.software),
        art: Projektart.software,
        projektTage: 90,
        onWahlGeaendert: (b) => geaendert = b,
      )));
      await tester.pumpAndSettle();

      // UI-05: Die Karte ist durch die groesseren Schriften hoeher geworden;
      // der Knopf liegt auf dem schmalen Testschirm unterhalb des Rands.
      // Erst in den sichtbaren Bereich scrollen, dann tippen.
      await tester.ensureVisible(find.byKey(const Key('teamwahl-plus-senior')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('teamwahl-plus-senior')));
      await tester.pumpAndSettle();

      expect(geaendert, isNotNull);
      expect(geaendert!.rollen.any((r) => r.id == 'senior'), isTrue);
    });

    testWidgets('minus unter null bleibt bei null (kein Unterlauf)',
        (tester) async {
      TeamBesetzung? geaendert;
      await tester.pumpWidget(_huelle(TeamWahlKarte(
        besetzung: _leer(Projektart.software),
        art: Projektart.software,
        projektTage: 90,
        onWahlGeaendert: (b) => geaendert = b,
      )));
      await tester.pumpAndSettle();

      // Ohne Wahl ist der Minus-Knopf inaktiv — der Tap tut nichts.
      // UI-05: erst in den sichtbaren Bereich scrollen (siehe oben).
      await tester
          .ensureVisible(find.byKey(const Key('teamwahl-minus-senior')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('teamwahl-minus-senior')));
      await tester.pumpAndSettle();
      expect(geaendert, isNull);
    });

    testWidgets('die drei Vorlagen setzen eine gueltige Besetzung',
        (tester) async {
      for (final s in Teamstrategie.values) {
        TeamBesetzung? geaendert;
        await tester.pumpWidget(_huelle(TeamWahlKarte(
          besetzung: _leer(Projektart.software),
          art: Projektart.software,
          projektTage: 90,
          onWahlGeaendert: (b) => geaendert = b,
        )));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(Key('teamwahl-vorlage-${s.name}')));
        await tester.pumpAndSettle();

        expect(geaendert, isNotNull, reason: 'Vorlage ${s.name} ohne Wirkung');
        expect(geaendert!.koepfe, greaterThan(0),
            reason: 'Vorlage ${s.name} leer');
      }
    });

    testWidgets('Warnungen erscheinen als Hinweis (kein Verbot)',
        (tester) async {
      // Ein einzelner Praktikant: zu klein UND kein Fundament — zwei
      // Warnungen, aber die Knoepfe bleiben bedienbar.
      final b = TeamBesetzung(
        wahl: [Rollenwahl(RollenKatalog.nachId('praktikant'), 1)],
        projektTage: 90,
      );
      await tester.pumpWidget(_huelle(TeamWahlKarte(
        besetzung: b,
        art: Projektart.software,
        projektTage: 90,
        onWahlGeaendert: (_) {},
      )));
      await tester.pumpAndSettle();

      expect(find.text('Hinweise — erlaubt, aber bedacht'), findsOneWidget);
      // Trotz Warnung bleibt der Plus-Knopf aktiv.
      final plus = tester.widget<InkWell>(
        find.byKey(const Key('teamwahl-plus-senior')),
      );
      expect(plus.onTap, isNotNull);
    });
  });

  group('TeamAenderungsKarte — Deckel und Kosten', () {
    Widget karte({
      required TeamAenderungen aenderungen,
      void Function(Aufstockung)? onAuf,
      void Function(Entlassung)? onEnt,
    }) =>
        _huelle(TeamAenderungsKarte(
          rollen: [RollenKatalog.nachId('senior')],
          art: Projektart.software,
          aenderungen: aenderungen,
          sprint: 0,
          sprintTage: 10,
          tag: 5,
          onAufstocken: onAuf ?? (_) {},
          onEntlassen: onEnt ?? (_) {},
        ));

    testWidgets('zeigt Aufstockungs- und Entlassungszeilen mit Kosten',
        (tester) async {
      await tester.pumpWidget(karte(aenderungen: const TeamAenderungen()));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('team-aenderungen')), findsOneWidget);
      expect(find.byKey(const Key('aufstocken-senior')), findsOneWidget);
      expect(find.byKey(const Key('entlassen-senior')), findsOneWidget);
      // Die Abfindung (ein Monatslohn) steht in der Zeile.
      expect(
        find.textContaining('Abfindung'),
        findsWidgets,
      );
    });

    testWidgets('unter dem Deckel ist Aufstocken ausloesbar', (tester) async {
      Aufstockung? gebucht;
      await tester.pumpWidget(karte(
        aenderungen: const TeamAenderungen(),
        onAuf: (a) => gebucht = a,
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.descendant(
        of: find.byKey(const Key('aufstocken-senior')),
        matching: find.text('Aufstocken'),
      ));
      await tester.pumpAndSettle();
      expect(gebucht, isNotNull);
      expect(gebucht!.tagessatz, greaterThan(0));
    });

    testWidgets('am Deckel sind die Knoepfe gesperrt', (tester) async {
      // Zwei Aenderungen im Sprint 0 => Deckel erreicht.
      final voll = const TeamAenderungen()
          .plusAufstockung(const Aufstockung(_seniorTest, 5))
          .plusAufstockung(const Aufstockung(_seniorTest, 6));
      Aufstockung? gebucht;
      await tester
          .pumpWidget(karte(aenderungen: voll, onAuf: (a) => gebucht = a));
      await tester.pumpAndSettle();

      expect(find.textContaining('Deckel erreicht'), findsOneWidget);
      await tester.tap(find.descendant(
        of: find.byKey(const Key('aufstocken-senior')),
        matching: find.text('Aufstocken'),
      ));
      await tester.pumpAndSettle();
      // Der gesperrte Knopf loest NICHTS aus.
      expect(gebucht, isNull);
    });
  });
}

/// Eine feste Testrolle (Stundensatz 68, wie der Senior) — nur fuer die
/// Deckel-Tests, damit die erwarteten Kosten ablesbar bleiben.
const _seniorTest = Rolle(
  id: 'senior',
  bezeichnung: 'Senior-Entwickler',
  stundensatz: 68,
  punkteProTag: 3.1,
  fehlerAnteil: 0.05,
  beschreibung: 'Testrolle.',
);
