// Tests fuer UI-09 — die Feedback-Schicht (Ton und Haptik).
//
// WARUM DIESE TESTS SO AUSSEHEN
//   Ein Test darf KEINEN echten Ton spielen (kein Geraet, keine Plattform,
//   kein Zufall — SIM-01). Deshalb prueft der Test den KANAL, nicht das
//   Geraet: das stille Doppel [StillerFeedbackKanal] zaehlt die Aufrufe,
//   und der Test belegt, dass jeder Ausloeser die RICHTIGE Methode ruft.
//
//   Fuer den [SystemFeedbackKanal] pruefen wir nur, dass die Schalter
//   wirken (Ton aus / Haptik aus) und dass `mitSchaltern` unveraenderlich
//   einen neuen Kanal liefert — die tatsaechliche Ausgabe uebernimmt
//   Flutter und wird hier bewusst nicht angefasst.

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/feedback_kanal.dart';

void main() {
  group('UI-09 — der stille Kanal zaehlt die Aufrufe', () {
    test('jeder Ausloeser ruft genau seine Methode', () {
      final f = StillerFeedbackKanal();

      f.situationErschienen();
      f.insolvenz();
      f.sterneFeier();
      f.entscheidungBestaetigt();
      f.tagAbgeschlossen();

      expect(f.aufrufe, [
        FeedbackEreignis.situation,
        FeedbackEreignis.insolvenz,
        FeedbackEreignis.sterneFeier,
        FeedbackEreignis.entscheidungBestaetigt,
        FeedbackEreignis.tagAbgeschlossen,
      ]);
    });

    test('ausloesen() uebersetzt das Enum in die richtige Methode', () {
      final f = StillerFeedbackKanal();
      f.ausloesen(FeedbackEreignis.sterneFeier);
      f.ausloesen(FeedbackEreignis.tagAbgeschlossen);
      expect(f.aufrufe, [
        FeedbackEreignis.sterneFeier,
        FeedbackEreignis.tagAbgeschlossen,
      ]);
    });
  });

  group('UI-09 — der System-Kanal traegt die Schalter', () {
    test('Default: Ton und Haptik sind AN', () {
      const f = SystemFeedbackKanal();
      expect(f.tonAktiv, isTrue);
      expect(f.haptikAktiv, isTrue);
    });

    test('mitSchaltern() liefert einen NEUEN Kanal (unveraenderlich)', () {
      const f = SystemFeedbackKanal();
      final aus = f.mitSchaltern(ton: false, haptik: false);
      // Der alte Kanal bleibt unberuehrt …
      expect(f.tonAktiv, isTrue);
      expect(f.haptikAktiv, isTrue);
      // … der neue traegt die Schalter.
      expect(aus.tonAktiv, isFalse);
      expect(aus.haptikAktiv, isFalse);
      // Nur einer gesetzt: der andere behaelt seinen Wert.
      final halb = f.mitSchaltern(ton: false);
      expect(halb.tonAktiv, isFalse);
      expect(halb.haptikAktiv, isTrue);
    });

    test('abgeschalteter Kanal bleibt ohne Wirkung, ohne zu werfen', () {
      // Wir rufen alle Ausloeser mit BEIDEN Schaltern aus. Es darf nicht
      // werfen und keine Plattform brauchen — die Methoden kehren einfach
      // zurueck. Das ist der Beweis, dass die Abschaltung greift, ohne dass
      // der Aufrufer etwas wissen muss.
      const f = SystemFeedbackKanal(tonAktiv: false, haptikAktiv: false);
      expect(() {
        f.situationErschienen();
        f.insolvenz();
        f.sterneFeier();
        f.entscheidungBestaetigt();
        f.tagAbgeschlossen();
        f.ausloesen(FeedbackEreignis.situation);
      }, returnsNormally);
    });
  });
}
