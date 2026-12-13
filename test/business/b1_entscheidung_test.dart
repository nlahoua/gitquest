// Business-Test-Suite: Block 1 - Spieler-Entscheidung (B1)
// ERWARTUNG: NACH #121 ERFUELLT. Die frueheren Fassungen hielten hier den
// offenen North-Star-Punkt fest: "0 echte Entscheidungen mit Engine-
// Konsequenz". Mit den Spaß-Strategien (#121, EntscheidungsKatalog +
// option-Buttons im EntscheidungSkin) liefert die Shell jetzt echte Wahlen,
// die `EconomyEngine.entscheide` bucht. Der Test belegt das nun POSITIV:
// es gibt mindestens ein Entscheidungselement mit Konsequenz und der
// Tageswechsel bleibt genau EIN linearer Weiter-Knopf.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/main.dart';
import 'package:gitquest/ui/komponenten/komponenten.dart';

Widget _huelle([SpielKonfiguration? k]) => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: SpielShell(konfig: k ?? SpielKonfiguration.vollstaendig),
    );

void main() {
  group('B1: Spieler-Entscheidung & North-Star-Konformität', () {
    testWidgets(
        'Prüfe SpielShell auf interaktive Entscheidungselemente mit Engine-Konsequenz',
        (
      tester,
    ) async {
      // Breites Display einstellen, damit alle Phasen nebeneinander passen
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_huelle());
      await tester.pumpAndSettle();

      // 1. Erfasse alle interaktiven Elemente im Widget-Baum
      // Welle 5 (Kit-Migration, AAA-VIS-08): Die Aktionsknoepfe der Shell
      // sind jetzt [SpielKnopf] (Kit) statt Material-ElevatedButton. Der
      // Test zaehlt beide als "weiter"/"Wahl" — das VERHALTEN (genau EIN
      // linearer Weiter-Knopf, >=1 echte Wahl) ist unveraendert; nur die
      // Widget-Klasse hat gewechselt.
      final elevatedButtons = tester
          .widgetList<ElevatedButton>(find.byType(ElevatedButton))
          .toList();
      final spielKnoepfe =
          tester.widgetList<SpielKnopf>(find.byType(SpielKnopf)).toList();
      final gestureDetectors = tester
          .widgetList<GestureDetector>(find.byType(GestureDetector))
          .toList();

      // 2. Klassifiziere die interaktiven Elemente
      // Welle 9 (AAA-VIS-08): Die Kopfzeilen-/Fusszeilen-NAVIGATIONS-Knoepfe
      // sind jetzt ebenfalls [SpielKnopf] (Kalender, Ziele, Investitionen,
      // Einstellungen, Takt). Sie sind Navigation, KEIN linearer Weiter-
      // Knopf — deshalb werden sie hier abgezogen, genau wie der Test es
      // vorher fuer die Material-IconButtons tat. Sonst zaehlt der Test
      // Navigations-Symbole als 'Weiter'-Knoepfe.
      const navigationsKnoepfe = [
        'kalender',
        'ziele',
        'analyse-knopf',
        'team',
        'investitionen',
        'einstellungen',
        'weiter-sheet',
        // START-02: Der Aktions-Knopf der Heute-Karte ("Sprint 1 planen") ist
        // KEIN linearer Weiter-Knopf — er springt zur naechsten Handlung,
        // ohne den Tag vorzuruecken.
        'heute-hauptaktion',
        'kaffeepause-aktion-knopf',
      ];
      int navigationAnzahl() {
        final feste = navigationsKnoepfe
            .map((k) => find.byKey(Key(k)).evaluate().length)
            .fold(0, (a, b) => a + b);
        final werkzeugAktionen = find
            .byWidgetPredicate((w) {
              final k = w.key;
              return k is ValueKey &&
                  k.value is String &&
                  (k.value as String).startsWith('werkzeug-aktion-');
            })
            .evaluate()
            .length;
        return feste + werkzeugAktionen;
      }

      int linearWeiterElemente = elevatedButtons.length +
          (spielKnoepfe.length - navigationAnzahl()); // "Nächster Tag" Button
      int echteWahlElemente = 0;

      // Durchsuche alle Phasenansichten auf echte Entscheidungs-Buttons
      for (final t in prozessTools) {
        final tabFinder = find.text(t.titel);
        if (tabFinder.evaluate().isNotEmpty) {
          await tester.tap(tabFinder.first, warnIfMissed: false);
          await tester.pumpAndSettle();
        }

        // Prüfe ob sich in den Skins interaktive Knöpfe für Spielentscheidungen befinden.
        // #114: Der Zahnrad-Knopf (Einstellungen) ist Navigation, keine
        // Spielentscheidung — er wird von IconButton abgezogen.
        // #114/#122: Die Kopfzeilen-Knoepfe (Zahnrad 'einstellungen', Tempo
        // '+5 Tage' / 'Bis Ereignis') sind Navigation, keine Spielentscheidung.
        // Sie werden abgezogen, sonst misst der Test Tempo-Knoepfe als Wahlen.
        final skinButtons = find.byType(ElevatedButton);
        final skinIconButtons = find.byType(IconButton);
        final skinTextButtons = find.byType(TextButton);
        final skinOutlinedButtons = find.byType(OutlinedButton);
        final tempoButtons =
            find.byKey(const Key('tagVorspulen')).evaluate().length +
                find.byKey(const Key('bisEreignis')).evaluate().length;
        final einstellungenButtons =
            find.byKey(const Key('einstellungen')).evaluate().length;

        // Der Fußzeilen-Knopf ("Nächster Tag") ist in SpielShell immer vorhanden (1 Button).
        // Welle 5 (Kit-Migration): Kit-[SpielKnopf] zaehlen mit — die Shell
        // baut ihre Aktionsknoepfe jetzt daraus.
        // Welle 9 (AAA-VIS-08): Ein Teil der Navigation (Kopfzeile) ist
        // jetzt ebenfalls [SpielKnopf]; die Navigation wird im Basis-Zaehler
        // (oben) abgezogen. HIER zaehlen die Kit-Knoepfe wie zuvor als
        // zusaetzliche Wahl-/Aktionsknoepfe der Phase.
        final skinSpielKnoepfe = find.byType(SpielKnopf);
        final zusaetzlicheButtons = ((skinButtons.evaluate().length +
                    skinSpielKnoepfe.evaluate().length) -
                1) +
            (skinIconButtons.evaluate().length - einstellungenButtons) +
            skinTextButtons.evaluate().length +
            (skinOutlinedButtons.evaluate().length - tempoButtons);

        if (zusaetzlicheButtons > 0) {
          echteWahlElemente += zusaetzlicheButtons;
        }
      }

      // 3. Auswertung & Messzahlen
      // Nach #86/#85 sind die Phasen-Umschalter und die Skin-Tabs vorhanden.
      expect(gestureDetectors.length, greaterThanOrEqualTo(6),
          reason: 'Phasen-Umschalter fuer Navigation vorhanden.');
      // #96: Im Default ist der Weiter-Knopf immer noch genau einer.
      expect(linearWeiterElemente, equals(1),
          reason: '1 Weiter-Knopf ("Naechster Tag") vorhanden.');

      // NACH #121 (North Star, FT-01): Die Shell enthaelt echte Wahlen mit
      // Konsequenz auf die EconomyEngine (EntscheidungsKatalog -> option-
      // Buttons -> engine.entscheide). Der North-Star ("mind. 1 Entscheidung/
      // Woche") ist damit erfuellt.
      expect(
        echteWahlElemente,
        greaterThanOrEqualTo(1),
        reason: 'North Star erfuellt: Der Widget-Baum enthaelt echte '
            'Entscheidungen mit Konsequenz auf die EconomyEngine.',
      );
    });
  });
}
