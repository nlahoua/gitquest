import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/feedback_regel.dart';

void main() {
  group('Feedback-/Store-Prompt, zurueckhaltend (GP-DATA-05)', () {
    test('kein Prompt im ersten Projekt', () {
      expect(
        FeedbackRegel.faellig(
          tag: 90,
          abgeschlosseneProjekte: 0,
          stimmung: 'Stabil',
          bereitsBewertet: false,
        ),
        isFalse,
      );
    });

    test('kein Prompt bei schlechter Stimmung (kein Frust-Prompt)', () {
      expect(
        FeedbackRegel.faellig(
          tag: 120,
          abgeschlosseneProjekte: 2,
          stimmung: 'Krise',
          bereitsBewertet: false,
        ),
        isFalse,
      );
    });

    test('kein Prompt, wenn schon bewertet', () {
      expect(
        FeedbackRegel.faellig(
          tag: 200,
          abgeschlosseneProjekte: 3,
          stimmung: 'Aufbruchstimmung',
          bereitsBewertet: true,
        ),
        isFalse,
      );
    });

    test('faellig nach gutem Projekt und guter Stimmung', () {
      expect(
        FeedbackRegel.faellig(
          tag: 120,
          abgeschlosseneProjekte: 1,
          stimmung: 'Stabil',
          bereitsBewertet: false,
        ),
        isTrue,
      );
    });

    test('Mindestabstand wird eingehalten', () {
      expect(
        FeedbackRegel.faellig(
          tag: 130,
          abgeschlosseneProjekte: 2,
          stimmung: 'Stabil',
          bereitsBewertet: false,
          letzterPromptTag: 110,
        ),
        isFalse,
        reason: 'nur 20 Tage seit dem letzten Prompt',
      );
      expect(
        FeedbackRegel.faellig(
          tag: 150,
          abgeschlosseneProjekte: 2,
          stimmung: 'Stabil',
          bereitsBewertet: false,
          letzterPromptTag: 110,
        ),
        isTrue,
      );
    });

    test('die Texte betteln nicht und versprechen keine Belohnung', () {
      expect(FeedbackRegel.promptText().length, greaterThan(20));
      expect(FeedbackRegel.feedbackBitte(), contains('Sag uns'));
      expect(FeedbackRegel.dankText().toLowerCase().contains('danke'), isTrue);
    });
  });
}
