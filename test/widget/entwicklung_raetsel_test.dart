// VER-01: Das Raetsel-Sheet ist an die Engine angeschlossen — eine richtige
// Antwort bucht den Bonus, eine falsche nichts, und ein beantwortetes Raetsel
// bleibt geschlossen. Stufe und Bonus kommen aus dem echten Spielzustand.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/code_raetsel_katalog.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/render/tool_skin_2.dart';

import 'package:gitquest/core/code_review.dart';

Firma _firmaMitMerge() {
  final eng = EconomyEngine();
  eng.apply(const SimEvent(1, EventType.featureMerged, 'Auth-Flow', 3));
  return Firma('Testfirma', eng, dayOf90: 3);
}

/// Baut die gemischte Fassung des Raetsels, das der Skin bei diesem Stand
/// anbietet — so tippt der Test garantiert die richtige Antwort an.
({int richtig, double bonus, String id}) _erwartung(Firma f, String seed) {
  final anfrage = ermittleOffeneReviewAnfrage(
    gemergtePrs: f.gemergtePrs,
    aktuellerTag: f.dayOf90,
    sprintTage: f.sprintLaenge,
    seed: seed,
    stufe: f.raetselStufe,
    tagesPersonalkosten: f.tagesPersonalkosten,
    beantworteteRaetsel: f.beantworteteRaetsel.toSet(),
    erledigteAnfrageTage: f.erledigteReviewTage.toSet(),
  )!;
  final r = anfrage.raetsel;
  final idx = CodeRaetselKatalog.alle.indexWhere((x) => x.id == r.id);
  final gemischt = r.gemischt(seed: seed, zielPosition: idx < 0 ? 0 : idx % 4);
  return (richtig: gemischt.richtig, bonus: 250.0, id: r.id);
}

Widget _huelle(EntwicklungSkin skin) => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: Scaffold(body: skin),
    );

void main() {
  testWidgets(
      'richtige Antwort hebt Qualität, verhindert Bug und bucht Review (SP-02)',
      (tester) async {
    final firma = _firmaMitMerge();
    final kasseVorher = firma.kapital;
    final qualitaetVorher = firma.qualitaet;
    final erwartet = _erwartung(firma, 'spiel');

    await tester.pumpWidget(_huelle(EntwicklungSkin(
      firma: firma,
      untertab: 'codeReview',
      seed: 'spiel',
      tag: 3,
      onRaetselBeantwortet: (id, gewaehlt, richtig, bonus) {
        firma.engine.beantworteRaetsel(
          raetselId: id,
          gewaehlt: gewaehlt,
          richtig: richtig,
          bonus: bonus,
          tag: 3,
          titel: 'Auth-Flow',
        );
      },
    )));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('code-review-anfrage')), findsOneWidget);

    // Raetsel oeffnen und richtig antworten.
    await tester.tap(find.text('Öffnen'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('raetsel-option-${erwartet.richtig}')));
    await tester.pump();

    // SP-02: Keine direkte Kassenänderung, aber Qualität steigt und Bug wird verhindert.
    expect(firma.kapital, kasseVorher,
        reason: 'Kein direkter Bargeldzufluss durch Review (SP-02).');
    expect(firma.qualitaet, greaterThan(qualitaetVorher),
        reason: 'Qualität muss durch gelöstes Review steigen.');
    expect(firma.verhindertePrBugs, contains('Auth-Flow'),
        reason: 'PR-Bug muss als verhindert registriert werden.');
    expect(
      firma.buchungen.any((b) => b.art == LedgerArt.review),
      isTrue,
      reason: 'Review-Eintrag im Hauptbuch vorhanden',
    );
    expect(firma.beantworteteRaetsel, contains(erwartet.id));
  });

  testWidgets('falsche Antwort bucht nichts und laesst die Kasse unveraendert',
      (tester) async {
    final firma = _firmaMitMerge();
    final kasseVorher = firma.kapital;
    final erwartet = _erwartung(firma, 'spiel');

    await tester.pumpWidget(_huelle(EntwicklungSkin(
      firma: firma,
      untertab: 'codeReview',
      seed: 'spiel',
      tag: 3,
      onRaetselBeantwortet: (id, gewaehlt, richtig, bonus) {
        firma.engine.beantworteRaetsel(
          raetselId: id,
          gewaehlt: gewaehlt,
          richtig: richtig,
          bonus: bonus,
          tag: 3,
          titel: 'Auth-Flow',
        );
      },
    )));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Öffnen'));
    await tester.pumpAndSettle();
    // Eine falsche Option waehlen (nicht `richtig`).
    final falsch = (erwartet.richtig + 1) % 4;
    await tester.tap(find.byKey(Key('raetsel-option-$falsch')));
    await tester.pump();

    expect(
      firma.buchungen.any((b) => b.art == LedgerArt.reviewBonus),
      isFalse,
      reason: 'falsche Antwort darf keinen Bonus buchen',
    );
    expect(firma.kapital, kasseVorher);
    // Die Antwort zaehlt als beantwortet (ein Versuch), aber nicht geloest.
    expect(firma.beantworteteRaetsel, contains(erwartet.id));
    expect(firma.geloesteRaetsel, isNot(contains(erwartet.id)));
  });

  testWidgets('nach der Antwort ist dasselbe Raetsel nicht mehr offen',
      (tester) async {
    final firma = _firmaMitMerge();
    final erwartet = _erwartung(firma, 'spiel');

    await tester.pumpWidget(_huelle(EntwicklungSkin(
      firma: firma,
      untertab: 'codeReview',
      seed: 'spiel',
      tag: 3,
      onRaetselBeantwortet: (id, gewaehlt, richtig, bonus) {
        firma.engine.beantworteRaetsel(
          raetselId: id,
          gewaehlt: gewaehlt,
          richtig: richtig,
          bonus: bonus,
          tag: 3,
          titel: 'Auth-Flow',
        );
      },
    )));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Öffnen'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('raetsel-option-${erwartet.richtig}')));
    await tester.pump();

    // Dasselbe Raetsel wird beim naechsten Waehlen uebersprungen.
    final letzterMerge = firma.gemergtePrs.last.day;
    final nxt = CodeRaetselKatalog.waehleFuerStory(
      storyTitel: firma.gemergtePrs.last.title,
      stufe: firma.raetselStufe,
      seed: 'spiel',
      tag: letzterMerge,
      beantwortet: firma.beantworteteRaetsel.toSet(),
    )!;
    expect(nxt.id, isNot(erwartet.id));
  });

  test(
      'drei richtige Antworten heben die Stufe auf 2, wenn alle Themen gesehen sind',
      () {
    final stufe = RaetselStufe(1);
    for (var i = 0; i < 3; i++) {
      stufe.meldeAntwort(
        richtig: true,
        sprint: 0,
        alleThemenGesehen: true,
      );
    }
    expect(stufe.stufe, 2);
  });
}
