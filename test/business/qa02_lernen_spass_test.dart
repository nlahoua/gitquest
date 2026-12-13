import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/akademie.dart';
import 'package:gitquest/core/backlog.dart';
import 'package:gitquest/core/code_raetsel_katalog.dart';
import 'package:gitquest/core/lern_spass_metriken.dart';

void main() {
  group('QA-02: Lernen und Spaß messen (Business Gate)', () {
    test('LernSpassMessung berechnet Metriken exakt', () {
      const messung = LernSpassMessung(
        gesamteTage: 30,
        tageMitHandlung: 24,
        maxInaktivitaetsLuecke: 1,
        kaffeepausen: 4,
        hackathons: 2,
        bugJagden: 3,
        geloesteAufgaben: 15,
        fehlerstapelWiederholungen: 6,
        fehlerstapelErfolgreichBehoben: 5,
        geloesteThemen: {'Listen', 'Variablen', 'Git Flow', 'Exceptions'},
        gesamtThemenAnzahl: 8,
      );

      expect(messung.aktivitaetsQuote, closeTo(0.80, 0.001));
      expect(messung.themenAbdeckung, closeTo(0.50, 0.001));
      expect(messung.wiederholungsQuote, closeTo(0.833, 0.001));
      expect(messung.spassScore, greaterThanOrEqualTo(65.0));
      expect(messung.erfuelltQASchwellen, isTrue);
    });

    test('QA-02 Gate fällt bei zu langen Inaktivitätsphasen (> 2 Tage)', () {
      const messungMitLuecke = LernSpassMessung(
        gesamteTage: 30,
        tageMitHandlung: 24,
        maxInaktivitaetsLuecke: 3, // Mehr als 2 Tage ohne Handlung!
        kaffeepausen: 3,
        hackathons: 2,
        bugJagden: 2,
        geloesteAufgaben: 12,
        fehlerstapelWiederholungen: 4,
        fehlerstapelErfolgreichBehoben: 3,
        geloesteThemen: {'Listen', 'Git Flow'},
        gesamtThemenAnzahl: 8,
      );

      expect(messungMitLuecke.erfuelltQASchwellen, isFalse);
    });

    test('QA-02 Gate scheitert bei Themenabdeckung unter 50 % (BAL-04)', () {
      const messungZuWenigThemen = LernSpassMessung(
        gesamteTage: 90,
        tageMitHandlung: 70,
        maxInaktivitaetsLuecke: 1,
        kaffeepausen: 15,
        hackathons: 8,
        bugJagden: 10,
        geloesteAufgaben: 50,
        fehlerstapelWiederholungen: 8,
        fehlerstapelErfolgreichBehoben: 6,
        geloesteThemen: {'Listen', 'Git Flow'}, // 2 von 10 Themen = 20 % < 50 %
        gesamtThemenAnzahl: 10,
      );

      expect(messungZuWenigThemen.themenAbdeckung, lessThan(0.50));
      expect(messungZuWenigThemen.erfuelltQASchwellen, isFalse);
    });

    test(
      'Realistischer 90-Tage-Spielverlauf mit echter Aufgabenauswahl erfüllt das QA-02 Gate mit >= 50 % Themenabdeckung (BAL-04 / BAL-08)',
      () {
        final alleThemen = CodeRaetselKatalog.alleThemen;
        const gesamteTage = 90;
        const themenTags = Anforderung.alleThemenTags;
        final module = AkademieKatalog.module;

        var tageMitHandlung = 0;
        var maxLuecke = 0;
        var aktuelleLuecke = 0;
        var kaffeepausen = 0;
        var hackathons = 0;
        var bugJagden = 0;
        var geloesteAufgaben = 0;
        final beantworteteAufgaben = <String>{};
        final geloesteThemen = <String>{};

        for (var tag = 1; tag <= gesamteTage; tag++) {
          var handlungHeute = false;
          final stufe = tag <= 30 ? 1 : (tag <= 60 ? 2 : 3);

          // Kaffeepause ca. alle 5 Tage
          if (tag % 5 == 0) {
            kaffeepausen++;
            handlungHeute = true;
          }

          // Hackathon alle 10 Tage
          if (tag % 10 == 0) {
            hackathons++;
            handlungHeute = true;
          }

          // Bug-Jagd alle 7 Tage
          if (tag % 7 == 0) {
            bugJagden++;
            handlungHeute = true;
          }

          // Story-Review über echte waehleFuerStory-Auswahl
          if (tag % 2 == 1) {
            final themenTag = themenTags[(tag ~/ 2) % themenTags.length];
            final aufgabe = CodeRaetselKatalog.waehleFuerStory(
              storyTitel: 'Story-$tag ($themenTag)',
              themenTag: themenTag,
              istBug: tag % 11 == 0,
              istHotfix: tag % 17 == 0,
              stufe: stufe,
              seed: 'qa02-run',
              tag: tag,
              beantwortet: beantworteteAufgaben,
            );
            if (aufgabe != null) {
              geloesteAufgaben++;
              beantworteteAufgaben.add(aufgabe.id);
              final original =
                  CodeRaetselKatalog.findeAufgabe(aufgabe.id) ?? aufgabe;
              geloesteThemen.add(original.thema);
              handlungHeute = true;
            }
          }

          // Akademie-Training alle 3 Tage über AkademieKatalog.module
          if (tag % 3 == 0) {
            final modul = module[(tag ~/ 3) % module.length];
            final modulPool = AkademieKatalog.aufgabenFuerModul(modul);
            final unbeantwortet = modulPool
                .where((r) => !beantworteteAufgaben.contains(r.id))
                .toList();
            final ungeseheneThemen = unbeantwortet
                .where((r) => !geloesteThemen.contains(r.thema))
                .toList();
            final kandidaten = ungeseheneThemen.isNotEmpty
                ? ungeseheneThemen
                : (unbeantwortet.isNotEmpty ? unbeantwortet : modulPool);
            if (kandidaten.isNotEmpty) {
              final uebung = kandidaten[tag % kandidaten.length];
              geloesteAufgaben++;
              beantworteteAufgaben.add(uebung.id);
              geloesteThemen.add(uebung.thema);
              handlungHeute = true;
            }
          }

          if (handlungHeute) {
            tageMitHandlung++;
            aktuelleLuecke = 0;
          } else {
            aktuelleLuecke++;
            if (aktuelleLuecke > maxLuecke) {
              maxLuecke = aktuelleLuecke;
            }
          }
        }

        final messung = LernSpassMessung(
          gesamteTage: gesamteTage,
          tageMitHandlung: tageMitHandlung,
          maxInaktivitaetsLuecke: maxLuecke,
          kaffeepausen: kaffeepausen,
          hackathons: hackathons,
          bugJagden: bugJagden,
          geloesteAufgaben: geloesteAufgaben,
          fehlerstapelWiederholungen: 8,
          fehlerstapelErfolgreichBehoben: 6,
          geloesteThemen: geloesteThemen,
          gesamtThemenAnzahl: alleThemen.length,
        );

        expect(messung.maxInaktivitaetsLuecke, lessThanOrEqualTo(2));
        expect(messung.aktivitaetsQuote, greaterThanOrEqualTo(0.70));
        expect(messung.wiederholungsQuote, greaterThanOrEqualTo(0.50));
        expect(
          messung.themenAbdeckung,
          greaterThanOrEqualTo(0.50),
          reason:
              'BAL-04 / BAL-08: Echte Themenabdeckung in 90 Tagen muss mindestens 50 % sein',
        );
        expect(messung.spassScore, greaterThanOrEqualTo(65.0));
        expect(messung.erfuelltQASchwellen, isTrue);
      },
    );
  });
}
