import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/akademie.dart';
import 'package:gitquest/core/code_raetsel.dart';
import 'package:gitquest/render/akademie_ansicht.dart';
import 'package:gitquest/render/code_review_sheet.dart';
import 'package:gitquest/render/menue_seiten.dart';
import 'package:gitquest/spiel/spieler_profil.dart';

void main() {
  group('TR-09: Trainermodus für Schulungen - Widget Tests', () {
    testWidgets(
        'EinstellungenSeite schaltet Trainermodus mit Rückfrage um und AkademieAnsicht zeigt Banner',
        (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final profil = SpielerProfil(
        akademie: const LernpfadFortschritt(aktuelleStufe: 1),
      );
      final einst = ProfilEinstellungSpeicher(profil, onGeaendert: () {});

      await tester.pumpWidget(
        MaterialApp(
          home: AkademieAnsicht(
            initialerFortschritt: profil.akademie,
          ),
        ),
      );

      // Initial: Banner nicht sichtbar, kein Schalter in der Akademie-Kopfzeile (VK-19)
      expect(find.byKey(const Key('akademie-trainer-banner')), findsNothing);
      expect(find.byKey(const Key('akademie-trainermodus-schalter')),
          findsNothing);

      // In den Einstellungen den Trainermodus-Schalter tippen -> Bestaetigungsdialog
      await tester.pumpWidget(
        MaterialApp(
          home: EinstellungenSeite(einstellungen: einst),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
          find.byKey(const Key('einstellungen-trainermodus-schalter')));
      await tester.pumpAndSettle();
      await tester
          .tap(find.byKey(const Key('einstellungen-trainermodus-schalter')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('trainermodus-bestaetigen-dialog')),
          findsOneWidget);
      await tester.tap(find.byKey(const Key('trainermodus-bestaetigen')));
      await tester.pumpAndSettle();
      expect(profil.akademie.trainermodusAktiv, isTrue);

      // Jetzt ist der Banner in der Akademie sichtbar
      await tester.pumpWidget(
        MaterialApp(
          home: AkademieAnsicht(
            initialerFortschritt: profil.akademie,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('akademie-trainer-banner')), findsOneWidget);
      expect(find.text('Trainermodus aktiv'), findsOneWidget);
      expect(
          find.textContaining('Alle 7 Module freigeschaltet'), findsOneWidget);

      // Erneuter Klick in den Einstellungen fragt nach und deaktiviert ihn wieder
      await tester.pumpWidget(
        MaterialApp(
          home: EinstellungenSeite(einstellungen: einst),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(
          find.byKey(const Key('einstellungen-trainermodus-schalter')));
      await tester.pumpAndSettle();
      await tester
          .tap(find.byKey(const Key('einstellungen-trainermodus-schalter')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('trainermodus-bestaetigen')));
      await tester.pumpAndSettle();
      expect(profil.akademie.trainermodusAktiv, isFalse);
    });

    testWidgets('RaetselSheet zeigt im Trainermodus Musterlösung und Didaktik',
        (tester) async {
      const raetsel = CodeRaetsel(
        id: 'TRAIN-01',
        sprache: RaetselSprache.dart,
        stufe: 2,
        typ: RaetselTyp.ausgabe,
        thema: 'Logik',
        frage: 'Was liefert x?',
        code: ['final x = 42;'],
        optionen: ['42', '0', 'null', '-1'],
        richtig: 0,
        erklaerung: '42 ist die Antwort.',
        fehlschluss: {
          1: '0 wäre der Defaultwert bei C, nicht bei Dart.',
          2: 'null ist in Dart ohne Nullable nicht möglich.',
        },
      );

      // 1. Ohne Trainermodus: kein Trainer-Knopf
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: RaetselSheet(
              raetsel: raetsel,
              bonusBetrag: 0,
              prTitel: 'Schulung #1',
              trainermodus: false,
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('trainer-loesung-knopf')), findsNothing);

      // 2. Mit Trainermodus: Trainer-Knopf sichtbar
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: RaetselSheet(
              raetsel: raetsel,
              bonusBetrag: 0,
              prTitel: 'Schulung #1',
              trainermodus: true,
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('trainer-loesung-knopf')), findsOneWidget);
      expect(find.text('Musterlösung zeigen'), findsOneWidget);
      expect(find.byKey(const Key('trainer-loesung-bereich')), findsNothing);

      // Klick auf Musterlösung aufdecken
      await tester.tap(find.byKey(const Key('trainer-loesung-knopf')));
      await tester.pumpAndSettle();

      // Musterlösung und Didaktik sind sichtbar
      expect(find.byKey(const Key('trainer-loesung-bereich')), findsOneWidget);
      expect(find.text('Musterlösung: 42'), findsOneWidget);
      expect(find.text('Erklärung: 42 ist die Antwort.'), findsOneWidget);
      expect(
          find.textContaining('0 wäre der Defaultwert bei C'), findsOneWidget);
      expect(find.textContaining('null ist in Dart'), findsOneWidget);
    });
  });
}
