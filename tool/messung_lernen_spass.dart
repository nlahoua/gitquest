// QA-02 / BAL-08: Lernen und Spaß messen — Auswertungs-Tool für CI und Kalibrierung.
// Nutzt die echte Aufgabenauswahl (CodeRaetselKatalog.waehleFuerStory und
// AkademieKatalog.module) statt Modulo-Aufzählung.
import 'package:gitquest/core/akademie.dart';
import 'package:gitquest/core/backlog.dart';
import 'package:gitquest/core/code_raetsel_katalog.dart';
import 'package:gitquest/core/lern_spass_metriken.dart';

void main() {
  print('===============================================================');
  print('  QA-02: Messung von Lernfortschritt, Wiederholung und Spaß    ');
  print('===============================================================');

  final alleThemen = CodeRaetselKatalog.alleThemen;
  const gesamteTage = 90;
  const themenTags = Anforderung.alleThemenTags;
  final module = AkademieKatalog.module;

  // BAL-04 / BAL-08: Simulation eines realistischen "geübten" Durchlaufs über 90 Tage
  // mit echter Aufgabenauswahl über Story-Reviews und Akademie-Module.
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

    // Sprint-Events (Planning / Hackathon alle 10 Tage)
    if (tag % 10 == 0) {
      hackathons++;
      handlungHeute = true;
    }

    // Bug-Jagd ca. alle 7 Tage
    if (tag % 7 == 0) {
      bugJagden++;
      handlungHeute = true;
    }

    // Story-Review an ungeraden Tagen über echte waehleFuerStory-Auswahl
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
        final original = CodeRaetselKatalog.findeAufgabe(aufgabe.id) ?? aufgabe;
        geloesteThemen.add(original.thema);
        handlungHeute = true;
      }
    }

    // Akademie-Training alle 3 Tage über AkademieKatalog.module
    if (tag % 3 == 0) {
      final modul = module[(tag ~/ 3) % module.length];
      final modulPool = AkademieKatalog.aufgabenFuerModul(modul);
      final unbeantwortet =
          modulPool.where((r) => !beantworteteAufgaben.contains(r.id)).toList();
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

  print('Simulierte Spieltage:        ${messung.gesamteTage}');
  print(
      'Tage mit konkreter Handlung: ${messung.tageMitHandlung} (${(messung.aktivitaetsQuote * 100).toStringAsFixed(1)} %)');
  print(
      'Maximale Inaktivitäts-Lücke: ${messung.maxInaktivitaetsLuecke} Tag(e) (Schwelle: <= 2)');
  print('Kaffeepausen absolviert:     ${messung.kaffeepausen}');
  print('Hackathons veranstaltet:     ${messung.hackathons}');
  print('Bug-Jagden durchgeführt:     ${messung.bugJagden}');
  print(
      'Aufgaben gelöst:             ${messung.geloesteAufgaben} (${beantworteteAufgaben.length} eindeutige IDs)');
  print(
      'Themen abgedeckt:            ${messung.geloesteThemen.length} von ${messung.gesamtThemenAnzahl} (${(messung.themenAbdeckung * 100).toStringAsFixed(1)} %)');
  print(
      'Wiederholungsquote:          ${(messung.wiederholungsQuote * 100).toStringAsFixed(1)} % (${messung.fehlerstapelErfolgreichBehoben}/${messung.fehlerstapelWiederholungen})');
  print(
      'Spaß- & Dynamik-Score:       ${messung.spassScore.toStringAsFixed(1)} / 100');
  print('---------------------------------------------------------------');
  print(
      'QA-02 Gate-Ergebnis:         ${messung.erfuelltQASchwellen ? "PASS (ERFÜLLT)" : "FAIL (NICHT ERFÜLLT)"}');
  print('===============================================================');
}
