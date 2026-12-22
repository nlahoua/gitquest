// SD-08: „Scope kürzen" ehrlich machen — Insolvenz-Rettung mit echter Wirkung.
//
// ABNAHME (aus SE-02): Nach „Scope kürzen" ist die Firma mindestens 5 Tage
// zahlungsfähig, sofern keine neue Huerde zuschlägt. Dieser Test belegt das
// ueber den ECHTEN Spielweg (Insolvenz-Dialog -> Rettungskarte „Scope kürzen").
//
// Warum das ein Widget-Test ist: die Rettungswahl lebt in `main.dart`
// (_insolvenzRettung) und wird ueber die Karte/den Button ausgeloest. Nur so
// ist belegt, dass der SPIELWEG wirkt — nicht bloss eine Hilfsfunktion.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/main.dart';

Widget _huelle(SpielKonfiguration k) => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: SpielShell(konfig: k),
    );

void main() {
  group('SD-08 — „Scope kürzen" macht die Rettung ehrlich', () {
    testWidgets(
        'nach der Rettung ist die Firma >= 5 Tage zahlungsfaehig '
        '(Kapital >= Tagesfixkosten * 5)', (tester) async {
      // Ausgangslage: eine Firma, die im Spiel sofort in die Insolvenz
      // laeuft. Wir starten mit sehr wenig Kapital und hohen Fixkosten —
      // der erste Tagesabschluss kippt das Eigenkapital unter 0.
      const konfig = SpielKonfiguration(
        startKapital: 300,
        projektTage: 90,
        sprintTage: 10,
        turboModus: true,
      );
      await tester.pumpWidget(_huelle(konfig));
      await tester.pumpAndSettle();

      // Bis zur Insolvenz vorruecken. Der Insolvenz-Dialog hat Vorrang und
      // blockiert den Takt; wir klicken geduldig Tag fuer Tag.
      var dialogs = 0;
      while (dialogs < 200 &&
          find.byKey(const Key('rettung-scope')).evaluate().isEmpty) {
        final naechsterTag = find.byKey(const Key('naechsterTag'));
        // Ein moeglicherweise offenes Planning beiseitelegen, sonst kommt
        // der Tag nicht weiter. UI-03: Sind bereits Ereigniskarten offen,
        // erst deren Option waehlen (ihre Barriere blockiert den Tag-Knopf).
        final zurueck = find.byKey(const Key('zurueck'));
        final ueberspringen = find.byKey(const Key('planung-ueberspringen'));
        if (zurueck.evaluate().isNotEmpty) {
          await tester.tap(zurueck.first);
          await tester.pumpAndSettle();
        } else if (ueberspringen.evaluate().isNotEmpty) {
          await tester.tap(ueberspringen.first);
          await tester.pumpAndSettle();
        } else {
          final karteOption = find.byWidgetPredicate((w) {
            final k = w.key;
            return k is ValueKey &&
                k.value is String &&
                (((k.value as String).startsWith('entscheidung-option-')) ||
                    ((k.value as String).startsWith('huerde-option-')));
          });
          if (karteOption.evaluate().isNotEmpty) {
            await tester.tap(karteOption.first, warnIfMissed: false);
            await tester.pumpAndSettle();
          } else if (naechsterTag.evaluate().isNotEmpty) {
            await tester.tap(naechsterTag, warnIfMissed: false);
            await tester.pumpAndSettle();
          } else {
            break;
          }
        }
        dialogs++;
      }
      expect(find.byKey(const Key('rettung-scope')), findsOneWidget,
          reason: 'Bei 300 EUR Startkapital muss die Insolvenz eintreten.');

      // Rettung waehlen. UI-03: Die Rettung ist eine Ereigniskarte; der
      // echte Button kann im gescrollten Karteninhalt liegen — erst
      // sichtbar scrollen.
      await tester.ensureVisible(find.byKey(const Key('rettung-scope-btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('rettung-scope-btn')),
          warnIfMissed: false);
      await tester.pumpAndSettle();

      // Der Dialog ist zu.
      expect(find.byKey(const Key('rettung-scope')), findsNothing);

      // Beleg: die Firma ist fuer >= 5 Tage zahlungsfaehig. Wir lesen den
      // echten Engine-Zustand ueber die Shell aus.
      final shell = tester.state<State<SpielShell>>(find.byType(SpielShell));
      // ignore: avoid_dynamic_calls
      final firma = (shell as dynamic).firma;
      final tagesfixkosten =
          firma.engine.b.fixkostenBei(firma.engine.s.reputation) *
              (firma.engine.projektart?.fixkostenFaktor ?? 1.0);
      final netto = tagesfixkosten - firma.engine.s.fixkostenNachlass;

      expect(netto, greaterThan(0),
          reason: 'Es muss weiterhin ein Fixkostenblock bestehen.');
      expect(firma.engine.s.eigenkapital, greaterThanOrEqualTo(netto * 5),
          reason: 'Nach der Scope-Kuerzung muss das Eigenkapital fuer '
              'mindestens 5 Tage reichen.');
    });

    testWidgets(
        '„Scope kürzen" senkt die laufenden Fixkosten sichtbar '
        'und bucht den Nachlass im Hauptbuch', (tester) async {
      const konfig = SpielKonfiguration(
        startKapital: 300,
        projektTage: 90,
        sprintTage: 10,
        turboModus: true,
      );
      await tester.pumpWidget(_huelle(konfig));
      await tester.pumpAndSettle();

      var schritte = 0;
      while (schritte < 200 &&
          find.byKey(const Key('rettung-scope')).evaluate().isEmpty) {
        final zurueck = find.byKey(const Key('zurueck'));
        final ueberspringen = find.byKey(const Key('planung-ueberspringen'));
        final naechsterTag = find.byKey(const Key('naechsterTag'));
        if (zurueck.evaluate().isNotEmpty) {
          await tester.tap(zurueck.first);
        } else if (ueberspringen.evaluate().isNotEmpty) {
          await tester.tap(ueberspringen.first);
        } else {
          // UI-03: offene Ereigniskarten zuerst beantworten.
          final karteOption = find.byWidgetPredicate((w) {
            final k = w.key;
            return k is ValueKey &&
                k.value is String &&
                (((k.value as String).startsWith('entscheidung-option-')) ||
                    ((k.value as String).startsWith('huerde-option-')));
          });
          if (karteOption.evaluate().isNotEmpty) {
            await tester.tap(karteOption.first, warnIfMissed: false);
          } else if (naechsterTag.evaluate().isNotEmpty) {
            await tester.tap(naechsterTag, warnIfMissed: false);
          } else {
            break;
          }
        }
        await tester.pumpAndSettle();
        schritte++;
      }
      expect(find.byKey(const Key('rettung-scope')), findsOneWidget);

      // Erst NACH dem Bestaetigen der Rettung pruefen — vorher ist nichts
      // passiert (der Dialog wartet auf die Wahl). UI-03: erst sichtbar
      // scrollen, dann tippen.
      await tester.ensureVisible(find.byKey(const Key('rettung-scope-btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('rettung-scope-btn')),
          warnIfMissed: false);
      await tester.pumpAndSettle();

      final shell = tester.state<State<SpielShell>>(find.byType(SpielShell));
      // ignore: avoid_dynamic_calls
      final firma = (shell as dynamic).firma;
      final nachlassNachher = firma.engine.s.fixkostenNachlass;
      expect(nachlassNachher, greaterThan(0),
          reason: 'Die Kuerzung muss die Fixkosten dauerhaft senken.');

      // Die Wirkung muss als ECHTER Betrag (nicht 0) im Hauptbuch stehen.
      final scopeBuchungen =
          firma.buchungen.where((b) => (b.cause as String).contains('Scope'));
      expect(scopeBuchungen, isNotEmpty,
          reason: 'Die Kuerzung muss im Hauptbuch stehen.');
      expect(scopeBuchungen.last.amount, greaterThan(0),
          reason: 'Es muss ein ECHTER Betrag gebucht werden, nicht 0.');

      // W4-Regression: Die gestrichenen Stories müssen im Zyklus ausgetragen
      // sein, damit die offene Backlog-Zahl im UI tatsächlich sinkt.
      // ignore: avoid_dynamic_calls
      final zyklus = (shell as dynamic).sitzung.zyklus;
      expect(zyklus.erledigt, isNotEmpty,
          reason: 'Scope kürzen muss Nicht-Fundament-Stories austragen.');
      final sprintNr = (shell as dynamic).sitzung.firma.sprint(
          // ignore: avoid_dynamic_calls
          (shell as dynamic).sitzung.tag)?.nummer ?? 1;
      final quelle = zyklus.backlogFuer(sprintNr);
      final entwurf = zyklus.entwurf(sprintNr);
      expect(entwurf.backlog.length, lessThanOrEqualTo(quelle.length),
          reason: 'Der Sprint-Entwurf muss den gekürzten Backlog führen.');
    });
  });

  group('SD-08 — Engine: Fixkosten-Nachlass wirkt in closeDay', () {
    test('der Nachlass senkt die gebuchten Tagesfixkosten', () {
      final engBrutto = EconomyEngine(const Balancing(), 10000);
      engBrutto.closeDay(1);
      final ohneNachlass = engBrutto.ledger
          .where((l) => l.art == LedgerArt.fixkosten)
          .fold<double>(0, (s, l) => s + l.amount);

      final engNachlass = EconomyEngine(const Balancing(), 10000);
      engNachlass.s.setzeFixkostenNachlass(100);
      engNachlass.closeDay(1);
      final mitNachlass = engNachlass.ledger
          .where((l) => l.art == LedgerArt.fixkosten)
          .fold<double>(0, (s, l) => s + l.amount);

      expect(mitNachlass, greaterThan(ohneNachlass),
          reason: 'Mit Nachlass faellt eine KLEINERE Ausgabe an, '
              'also ist der Betrag groesser (weniger negativ).');
    });

    test('der Nachlass kann die Fixkosten nicht ins Plus drehen', () {
      final eng = EconomyEngine(const Balancing(), 10000);
      eng.s.setzeFixkostenNachlass(999999);
      eng.closeDay(1);
      expect(eng.s.capital, lessThanOrEqualTo(10000));
      final fx = eng.ledger.where((l) => l.art == LedgerArt.fixkosten).toList();
      // Es darf keine EINNAHME aus Fixkosten geben.
      for (final l in fx) {
        expect(l.amount, lessThanOrEqualTo(0));
      }
    });

    test('negativer Nachlass wird abgewiesen', () {
      final e = EngineState();
      e.setzeFixkostenNachlass(-50);
      expect(e.fixkostenNachlass, 0);
    });
  });
}
