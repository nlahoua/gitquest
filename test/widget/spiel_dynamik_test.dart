// Tests fuer die Spiel-Dynamik-Mechaniken (lib/core/spiel_dynamik.dart).
//
// Reines Dart — dieselben Faelle laufen auch headless im Guard
// (tool/dynamik_guard_check.dart). Abgedeckt: Deadline (12), Rivale (13),
// Vorwarn-Ticker (14), Meta-Loop (15), Repo-Adapter (16).

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/spiel_dynamik.dart';

void main() {
  group('12 Frist-Entscheidungen', () {
    test('Frist zaehlt Resttage und laeuft ab', () {
      const fe = FristEntscheidung(
          id: 'merge-5',
          gestelltTag: 5,
          fristTag: 6,
          defaultOptionId: 'aussitzen');
      expect(fe.restTage(5), 1);
      expect(fe.dringend(5), isTrue);
      expect(fe.abgelaufen(6), isFalse);
      expect(fe.abgelaufen(7), isTrue);
    });

    test('Verwaltung meldet abgelaufene und entfernt beantwortete', () {
      final f = EntscheidungsFristen()
        ..stelle(const FristEntscheidung(
            id: 'a', gestelltTag: 1, fristTag: 2, defaultOptionId: 'x'))
        ..stelle(const FristEntscheidung(
            id: 'b', gestelltTag: 1, fristTag: 9, defaultOptionId: 'y'));
      expect(f.offen.length, 2);
      expect(f.heuteAbgelaufen(3).length, 1);
      expect(f.beantworte('a'), isTrue);
      expect(f.offen.length, 1);
      expect(f.beantworte('a'), isFalse);
    });
  });

  group('13 Rivale / Bestenliste', () {
    const rivale = Rivale(
        name: 'Konkurrenz GmbH', startKapital: 10000, wachstumProTag: 200);

    test('Rivale waechst linear', () {
      expect(rivale.kapitalAn(0), 10000);
      expect(rivale.kapitalAn(10), 12000);
      expect(rivale.verlauf(5).length, 6);
    });

    test('Bestenliste ordnet Spieler vs. Rivale', () {
      expect(
          Bestenliste.vergleiche(spieler: 13000, rivale: rivale, tag: 10).platz,
          1);
      final hinten =
          Bestenliste.vergleiche(spieler: 9000, rivale: rivale, tag: 10);
      expect(hinten.platz, 2);
      expect(hinten.rueckstand, -3000);
    });
  });

  group('14 Vorwarnung', () {
    const vw = Vorwarnung(
        titel: 'Grosskunde',
        beschreibung: 'Grosskunde droht abzuspringen',
        ausloeseTag: 20,
        warnungAbTag: 17);

    test('warnt nur im Vorlauf-Fenster', () {
      expect(vw.warnt(16), isFalse);
      expect(vw.warnt(17), isTrue);
      expect(vw.warnt(20), isFalse);
    });

    test('Ticker-Text nennt die Resttage', () {
      expect(vw.tageBis(17), 3);
      expect(vw.tickerText(17), contains('noch 3 Tage'));
      expect(vw.tickerText(16), isNull);
    });
  });

  group('15 Meta-Loop', () {
    test('Punkte sammeln und Upgrade freischalten', () {
      final speicher = DynamikSpeicherImSpeicher();
      final meta = MetaLoop(speicher)..gutschreiben(40);
      expect(meta.punkte, 40);
      final polster =
          MetaLoop.standard().firstWhere((f) => f.id == 'startkapital-plus');
      expect(meta.schalteFrei(polster), isTrue);
      expect(meta.punkte, 10);
      expect(meta.istFrei('startkapital-plus'), isTrue);
      expect(meta.schalteFrei(polster), isFalse); // kein Doppelkauf
      expect(speicher.lese(), isNotNull);
    });

    test('zu teures Upgrade wird abgelehnt', () {
      final meta = MetaLoop(DynamikSpeicherImSpeicher())..gutschreiben(10);
      final teuer =
          MetaLoop.standard().firstWhere((f) => f.id == 'kein-altbug');
      expect(meta.schalteFrei(teuer), isFalse);
    });
  });

  group('16 Repo-Adapter', () {
    const quelle = FesteRepoQuelle([
      RepoPullRequest(
          nummer: 3,
          titel: 'feat(c): neu',
          reviewKommentare: 4,
          aenderungen: 400,
          merged: true,
          reverted: false),
      RepoPullRequest(
          nummer: 2,
          titel: 'fix(b): bug',
          reviewKommentare: 1,
          aenderungen: 50,
          merged: true,
          reverted: false),
      RepoPullRequest(
          nummer: 1,
          titel: 'chore(a): aufraeumen',
          reviewKommentare: 0,
          aenderungen: 10,
          merged: false,
          reverted: false),
    ]);

    test('spieljahr dreht die Reihenfolge auf aeltester-zuerst', () {
      final jahr = const RepoAdapter(quelle).spieljahr();
      expect(jahr.length, 3);
      expect(jahr.first.pr.nummer, 1);
      expect(jahr.last.pr.nummer, 3);
    });

    test('Schwierigkeit spiegelt Kommentare und Diffgroesse', () {
      final prs = quelle.letztePrs();
      expect(RepoAdapter.schwieriqkeit(prs.first),
          greaterThan(RepoAdapter.schwieriqkeit(prs.last)));
    });
  });
}
