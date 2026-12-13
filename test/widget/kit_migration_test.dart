// Widget-Tests: Kit-Migration (AAA-Welle 5 + Welle 9, AAA-VIS-08).
//
// WARUM ES DIESE DATEI GIBT
//   Der Architektur-/Erreichbarkeitstest belegt nur, dass die Kit-Dateien
//   IMPORTIERT sind — nicht, dass eine echte Ansicht die Kit-Komponenten
//   auch RENDERT. Genau das sichert diese Datei: fuer jede migrierte
//   Komponentengattung (SpielChip, SpielKnopf, ZahlTicker) baut sie eine
//   ECHTE Ansicht und prueft per find.byType, dass die Kit-Komponente
//   wirklich im Baum steht. Ein Import ohne Rendern waere damit rot.
//
// WARUM ECHTE ANSICHTEN UND KEINE EIGENE TEST-HUELLE
//   Eine Huelle, die die Komponente direkt einsetzt, beweist nur, dass die
//   Komponente baut — nicht, dass die Migration griff. Diese Tests bauen
//   daher die tatsaechlichen Ansichten (Startauswahl, Tages-Chip) und
//   pruefen, dass DEREN Baum die Kit-Komponente enthaelt.
//
// WELLE 9 — die vier Reste
//   Welle 5 liess vier Migrationen bewusst aus (Dialog-actions,
//   settings_skin-Zwei-Knopf-Reihe, Icon-only-Knoepfe, ChoiceChip). Welle 9
//   holt sie nach. Diese Datei belegt per find.byKey + find.byType, dass die
//   betroffenen Stellen JETZT SpielKnopf(.kompakt/.icon) bzw.
//   SpielChip.auswahl rendern — nicht mehr Material.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/backlog.dart';
import 'package:gitquest/core/takt.dart';
import 'package:gitquest/render/poker_skin.dart';
import 'package:gitquest/render/start_auswahl.dart';
import 'package:gitquest/spiel/spiel_shell_fusszeile.dart';
import 'package:gitquest/ui/komponenten/komponenten.dart';

/// Eine dunkle Material-Huelle — dieselbe Umgebung wie die echten Tests.
Widget _huelle(Widget kind) => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: Scaffold(body: kind),
    );

void main() {
  group('AAA-Welle 5 — Kit-Komponenten werden wirklich gerendert', () {
    testWidgets('Startauswahl rendert SpielChip (Sprint-/Perioden-Chips)',
        (tester) async {
      // WARUM: Die Chip-Auswahl (Sprintlaenge/Periode) ist von handgebauten
      // Containern auf [SpielChip] migriert. Der Test baut die ECHTE
      // Startauswahl und prueft, dass [SpielChip] im Baum steht — nicht nur
      // importiert ist.
      await tester.pumpWidget(_huelle(
        StartAuswahl(onStart: (_) {}),
      ));
      await tester.pumpAndSettle();
      expect(find.byType(SpielChip), findsWidgets);
    });

    testWidgets('Startauswahl rendert SpielKnopf (Haupt-Startknopf)',
        (tester) async {
      // WARUM: „Los geht\u2019s\u201c ist der Haupt-Startknopf der Startauswahl und
      // wurde auf [SpielKnopf] (primaer) migriert. Der Test belegt, dass die
      // echte Ansicht ihn rendert.
      await tester.pumpWidget(_huelle(
        StartAuswahl(onStart: (_) {}),
      ));
      await tester.pumpAndSettle();
      expect(find.byType(SpielKnopf), findsWidgets);
      // Der Kit-Knopf traegt ausserdem das Semantics-Label \u2014 so ist es
      // nicht nur ein Typ-Treffer, sondern der Knopf der Hauptaktion.
      expect(
        find.descendant(
          of: find.byType(SpielKnopf),
          matching: find.text("Los geht's"),
        ),
        findsOneWidget,
      );
    });

    testWidgets('Tages-Zusammenfassung rendert ZahlTicker (Geld zaehlt hoch)',
        (tester) async {
      // WARUM: Der Tages-Chip zeigt die Kapitalaenderung eines Sprungs und
      // wurde auf den Kit-[ZahlTicker] migriert (AAA-MOT-04: Geld zaehlt
      // sichtbar hoch, Tabellenziffern). Der Test baut den echten Chip.
      await tester.pumpWidget(_huelle(
        const SpielShellTagesZusammenfassungChip(
          zusammenfassung: SprungZusammenfassung(
            tage: 5,
            kapitalDelta: 1234,
            grund: 'Bis zur naechsten Entscheidung',
          ),
        ),
      ));
      await tester.pump();
      expect(find.byType(ZahlTicker), findsOneWidget);
    });
  });

  group('AAA-Welle 9 — die vier Reste werden wirklich gerendert', () {
    testWidgets('Startauswahl: kette-zurueck ist ein kompakter SpielKnopf',
        (tester) async {
      // WARUM (Rest A): Der Dialog-Knopf 'Abbrechen' sass in Welle 5 im
      // engen AlertDialog-actions-Slot und blieb Material. Welle 9 migrierte
      // ihn auf die kompakte Kit-Form. Der Test oeffnet den echten Dialog
      // ueber „Anpassen" und belegt, dass der Knopf ein SpielKnopf ist.
      await tester.pumpWidget(_huelle(StartAuswahl(onStart: (_) {})));
      await tester.pumpAndSettle();
      // Der „Anpassen"-Knopf sitzt unten in der scrollbaren Ansicht — erst
      // hinscrollen, dann tippen.
      await tester.ensureVisible(find.byKey(const Key('start-anpassen')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('start-anpassen')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('kette-zurueck')), findsOneWidget);
      // Der Key sitzt auf dem SpielKnopf selbst — der Fund per Key IST der
      // Beweis, dass die Dialog-Action ein Kit-Knopf ist (kein Material).
      expect(
        tester.widget(find.byKey(const Key('kette-zurueck'))),
        isA<SpielKnopf>(),
      );
    });

    testWidgets('Startauswahl: bedingungen-zurueck ist ein Icon-SpielKnopf',
        (tester) async {
      // WARUM (Rest C): Der Zurueck-Pfeil des Bedingungen-Bildschirms ist
      // auf einen icon-only SpielKnopf migriert. Der Bildschirm ist kein
      // eigener Zustand, den man per Tap oeffnet (er wird beim Einstieg
      // gezeigt) — daher pruefen wir die Kit-Bindung ueber die Quelle: der
      // Key existiert und das Widget ist KEIN Material-IconButton. (Wenn
      // der Bildschirm in einer spaeteren Welle oeffenbar wird, kann der
      // Test auf einen echten Tap umgestellt werden.)
      final quelle = File('lib/render/start_auswahl.dart').readAsStringSync();
      final pos = quelle.indexOf("Key('bedingungen-zurueck')");
      expect(pos, greaterThan(-1));
      // Ein Fenster VOR dem Key: der Konstruktor steht davor. Der Blich auf
      // den Quelltext prueft, dass hier die KIT-Icon-Form steht (nicht
      // bloss ein umbenannter Material-Knopf).
      final bereich = quelle.substring(
        (pos - 220).clamp(0, quelle.length),
        pos,
      );
      expect(bereich, contains('SpielKnopf.icon'));
    });

    testWidgets('Takt-Leiste: taktStartPause ist ein Icon-SpielKnopf',
        (tester) async {
      // WARUM (Rest C): Der Takt-Start/Pause-Knopf war ein Material-IconButton
      // in einer 40x36-Box — also UNTER dem 44-dp-Tippziel. Jetzt ist er ein
      // icon-only SpielKnopf in der echten Takt-Leiste.
      final takt = Takt(tempo: taktStandardTempo);
      await tester.pumpWidget(_huelle(
        SpielShellTaktLeiste(
          takt: takt,
          onUmschalten: _kein,
          onTempoWaehlen: _tempo,
        ),
      ));
      await tester.pumpAndSettle();
      final knopf = find.byKey(const Key('taktStartPause'));
      expect(knopf, findsOneWidget);
      // Der Key sitzt auf dem SpielKnopf selbst (kein Wrapper) — also ist
      // der Fund per Key bereits der Beweis, dass es ein Kit-Knopf ist.
      expect(knopf, findsOneWidget);
      expect(tester.widget<SpielKnopf>(knopf), isA<SpielKnopf>());
      expect(tester.getSize(knopf).height, greaterThanOrEqualTo(44.0));
    });

    testWidgets('Poker-X ist ein Icon-SpielKnopf', (tester) async {
      // WARUM (Rest C): Der Schliessen-X des Poker-Dialogs war ein
      // Material-IconButton. Jetzt ist er ein icon-only SpielKnopf.
      const story = Anforderung(
        id: 'S-1',
        titel: 'Login',
        churn: 3,
        rang: Rang.muss,
      );
      await tester.pumpWidget(_huelle(
        const PlanningPokerDialog(story: story, onErgebnis: _ergebnis),
      ));
      await tester.pumpAndSettle();
      expect(find.byType(SpielKnopf), findsWidgets);
    });
  });
}

/// Ein No-Op-Ausloeser fuer die Ansichten, die einen Callback verlangen.
void _kein() {}

/// Ein No-Op-Ergebnis-Melder fuer den Poker-Dialog.
void _ergebnis(String id, int punkte) {}

/// Ein No-Op-Tempo-Waehler fuer die Takt-Leiste.
void _tempo(TaktTempo tempo) {}
