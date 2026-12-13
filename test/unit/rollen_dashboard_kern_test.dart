// Unit-Tests für das Rollen- und Perspektiven-Dashboard (Review 14):
// DSH-01..DSH-08, ROL-01..ROL-06, AFG-01..AFG-06.
//
// Prüft den reinen Dart-Kern ohne Flutter-Widgets:
// - KennzahlKatalog (DSH-01: 37 Kennzahlen, Reputation != Stimmung),
// - PerspektivenKatalog (ROL-01: 14 Rollen über 3 Ebenen, 3–6 Kennzahlen),
// - ROL-03: 100 Tage mit derselben Aktionsfolge in CEO, CFO, CTO, PO und
//   Entwickler/in liefern bitgleichen Endzustand (Kapital, Qualität, Ruf,
//   Bugs, Tech-Debt, Hauptbuch),
// - LagebildRechner (DSH-02, DSH-04, DSH-05, DSH-06: <= 6 Kennzahlen,
//   stabile Reihenfolge innerhalb eines Tages, globale Warnsignale),
// - Situative Aufgaben & Eskalation (AFG-01..AFG-06: 10 Signale, <= 3 sichtbar,
//   Eskalation auf die nächste Ebene, „Offen im Team"-Übersicht),
// - ROL-04 / ROL-05 / ROL-06: Rollenkarten, Lernziel-Zuordnung, Tutorial-Kapitel,
//   Persistenz in Spielstand v5 und Einstellungen.

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/heute.dart';
import 'package:gitquest/core/kennzahlen.dart';
import 'package:gitquest/core/lagebild.dart';
import 'package:gitquest/core/lernziele.dart';
import 'package:gitquest/core/perspektive.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/scrum.dart';
import 'package:gitquest/core/spielstand.dart';
import 'package:gitquest/render/kennzahl_info.dart';
import 'package:gitquest/render/settings_skin.dart';
import 'package:gitquest/render/tutorial_inhalt.dart';

Firma _baueFirma({
  double startKapital = 25000,
  int geplanteTage = 100,
  Projektart projektart = Projektart.software,
}) {
  return Firma(
    'PerspektivTest GmbH',
    EconomyEngine(
      const Balancing(),
      startKapital,
      geplanteTage,
      projektart,
    ),
    projektart: projektart,
    startKapital: startKapital,
    scrum: ScrumPlan.fuer(geplanteTage, sprintTage: 10),
  );
}

void main() {
  group('DSH-01: KennzahlKatalog & Trennung Reputation vs. Stimmung', () {
    test('Jede Kennzahl im Katalog hat Name, Einheit, Was, Wie und Warum', () {
      expect(KennzahlKatalog.alle.length, greaterThanOrEqualTo(37));
      for (final k in KennzahlKatalog.alle.values) {
        expect(k.id, isNotEmpty);
        expect(k.name, isNotEmpty);
        expect(k.kurzname, isNotEmpty);
        expect(k.einheit, isA<String>());
        expect(k.was, isNotEmpty, reason: '${k.id}: was fehlt');
        expect(k.wie, isNotEmpty, reason: '${k.id}: wie fehlt');
        expect(k.warum, isNotEmpty, reason: '${k.id}: warum fehlt');
        expect(KennzahlInfo.fuer(k.id), isNotNull,
            reason: '${k.id} muss über KennzahlInfo.fuer auflösbar sein');
      }
    });

    test('Reputation (Ruf) und Team-Stimmung sind strikt getrennte Einträge',
        () {
      final rep = KennzahlKatalog.fuer('reputation')!;
      final stimmung = KennzahlKatalog.fuer('stimmung')!;
      expect(rep.id, isNot(equals(stimmung.id)));
      expect(rep.name, contains('Reputation'));
      expect(stimmung.name, contains('Stimmung'));
      expect(rep.was, isNot(equals(stimmung.was)));
    });
  });

  group('ROL-01 & ROL-04: PerspektivenKatalog (14 Rollen über 3 Ebenen)', () {
    test(
        'Alle 14 Rollen sind vollständig definiert mit 3–6 gültigen Kennzahlen',
        () {
      expect(PerspektivenKatalog.alle.length, 14);
      expect(PerspektivenKatalog.v1Rollen.length, 6);

      final ebenen = {for (final p in PerspektivenKatalog.alle) p.ebene};
      expect(ebenen, containsAll(RollenEbene.values));

      for (final p in PerspektivenKatalog.alle) {
        expect(p.name, isNotEmpty);
        expect(p.kuerzel, isNotEmpty);
        expect(p.kernfrage, endsWith('?'));
        expect(p.kennzahlIds.length, inInclusiveRange(3, 6),
            reason: '${p.rolle}: muss 3–6 Kennzahlen haben');
        for (final id in p.kennzahlIds) {
          expect(KennzahlKatalog.fuer(id), isNotNull,
              reason: '${p.rolle}: Kennzahl $id fehlt in KennzahlKatalog');
        }
        expect(p.aufgabenArten, isNotEmpty);
        expect(p.bevorzugteBereiche, isNotEmpty);
        expect(p.bevorzugtePhasen.length, 6);
        expect(p.rollenKarte.verantwortung, isNotEmpty);
        expect(p.rollenKarte.woraufSieAchtet.length, greaterThanOrEqualTo(3));
        expect(p.rollenKarte.typischeEntscheidungen.length,
            greaterThanOrEqualTo(3));
      }
    });

    test(
        'F&E-Leitung tauscht Kennzahlen passend zur Projektart (Maschine/Medizin)',
        () {
      final fe = PerspektivenKatalog.fuer(SpielerRolle.feLeitung);
      final sw = fe.kennzahlenFuerProjektart(Projektart.software);
      final hw = fe.kennzahlenFuerProjektart(Projektart.maschine);
      final med = fe.kennzahlenFuerProjektart(Projektart.medizinprodukt);

      expect(sw, contains('roadmap_fundament'));
      expect(hw, contains('hardware_meilensteine'));
      expect(med, contains('zulassung_stand'));
    });

    test('Jedes Lernziel im LernzielKatalog ist einer Rolle zugeordnet', () {
      for (final lz in LernzielKatalog.alle) {
        final rolle = PerspektivenKatalog.rolleFuerLernziel(lz.id);
        expect(SpielerRolle.values, contains(rolle));
      }
    });
  });

  group('ROL-03: 100 Tage bitgleicher Determinismus über Rollen hinweg', () {
    test(
        '100 Tage mit derselben Aktionsfolge liefern in CEO, CFO, COO, CTO, PO und Dev bitgleichen Zustand',
        () {
      Map<String, Object> simuliere100Tage(SpielerRolle startRolle) {
        final firma = _baueFirma(startKapital: 30000, geplanteTage: 100);
        var aktiveRolle = startRolle;

        for (var tag = 1; tag <= 100; tag++) {
          // Rollenwechsel und Lagebild-Abfragen mitten im Lauf dürfen die
          // Simulations-Engine in keiner Weise verändern.
          if (tag % 7 == 0) {
            aktiveRolle = SpielerRolle
                .values[(aktiveRolle.index + 1) % SpielerRolle.values.length];
          }
          final snap = LagebildRechner.berechne(
            rolle: aktiveRolle,
            firma: firma,
            tagOverride: tag,
          );
          expect(snap.kennzahlen.length, lessThanOrEqualTo(6));

          final aufgaben = aufgabenFuerRolle(
            firma,
            aktiveRolle: aktiveRolle,
            offeneEntscheidung: false,
            tag: tag,
          );
          expect(aufgaben.sichtbar.length, lessThanOrEqualTo(3));

          // Gleiche deterministische Tages-Ereignisse
          if (tag % 4 == 0) {
            firma.engine.apply(
              SimEvent(tag, EventType.featureMerged, 'Feature-$tag', 3),
            );
          }
          if (tag % 11 == 0) {
            firma.engine.apply(
              SimEvent(tag, EventType.bugAged, 'Bug-$tag', 1),
            );
          }
          firma.engine.closeDay(tag);
        }

        return {
          'capital': firma.kapital,
          'quality': firma.qualitaet,
          'reputation': firma.reputation,
          'openBugs': firma.offeneBugs,
          'techDebt': firma.techDebt,
          'firmenwert': firma.firmenwert,
          'ledgerCount': firma.buchungen.length,
          'ledgerSum': firma.buchungen.fold<double>(0, (s, b) => s + b.amount),
        };
      }

      final referenzCeo = simuliere100Tage(SpielerRolle.ceo);
      for (final r in [
        SpielerRolle.cfo,
        SpielerRolle.coo,
        SpielerRolle.cto,
        SpielerRolle.productOwner,
        SpielerRolle.entwickler,
        SpielerRolle.junior,
      ]) {
        final ergebnis = simuliere100Tage(r);
        expect(ergebnis, equals(referenzCeo),
            reason:
                'ROL-03: Rolle $r muss nach 100 Tagen bitgleich zu CEO enden');
      }
    });
  });

  group('DSH-02, DSH-04, DSH-05, DSH-06: LagebildRechner & Warnsignale', () {
    test(
        'Jede der 14 Rollen liefert <= 6 Kennzahlen mit Semantik-Label und Ziel',
        () {
      final firma = _baueFirma();
      for (final rolle in SpielerRolle.values) {
        final snap = LagebildRechner.berechne(
          rolle: rolle,
          firma: firma,
          tagOverride: 12,
        );
        expect(snap.rolle, rolle);
        expect(snap.kernfrage, isNotEmpty);
        expect(snap.kernfrageAntwort, isNotEmpty);
        expect(snap.kopfKennzahlText, isNotEmpty);
        expect(snap.kennzahlen.length, inInclusiveRange(3, 6));
        for (final k in snap.kennzahlen) {
          expect(k.semantikLabel, contains(k.definition.name));
          expect(k.semantikLabel, contains(k.ampel.label));
          expect(k.zielText, isNotEmpty);
        }
      }
    });

    test(
        'DSH-04: Kritische Kennzahlen stehen beim Tageswechsel vorn; innerhalb desselben Tages bleibt die Reihenfolge stabil',
        () {
      final firma = _baueFirma();
      // Mache CI rot -> ci_status ist kritisch bei CTO (normal an Position 4)
      firma.engine.s.setzeFuerEngine(ciGreen: false);
      final snapSortiert = LagebildRechner.berechne(
        rolle: SpielerRolle.cto,
        firma: firma,
        tagOverride: 5,
      );
      expect(snapSortiert.kennzahlen.first.id, 'ci_status');
      expect(snapSortiert.kennzahlen.first.ampel, AmpelStufe.kritisch);

      // Feste Reihenfolge innerhalb desselben Tages übergeben
      const festeIds = [
        'qualitaet',
        'tech_debt',
        'offene_bugs',
        'ci_status',
        'reverts',
        'review_quote',
      ];
      final snapStabil = LagebildRechner.berechne(
        rolle: SpielerRolle.cto,
        firma: firma,
        tagOverride: 5,
        festeReihenfolgeIds: festeIds,
      );
      expect(snapStabil.reihenfolgeIds, equals(festeIds));
    });

    test(
        'DSH-04: Globale Warnsignale erscheinen bei Runway < 5, roter CI und Verzug in jeder Rolle mit Hinweis auf zuständige Rolle',
        () {
      final firma = _baueFirma(startKapital: 300);
      firma.engine.s.setzeFuerEngine(
        capital: 300,
        ciGreen: false,
        releaseVerzug: 12,
      );
      for (final r in [
        SpielerRolle.ceo,
        SpielerRolle.cfo,
        SpielerRolle.entwickler,
        SpielerRolle.junior,
      ]) {
        final snap = LagebildRechner.berechne(
          rolle: r,
          firma: firma,
          tagOverride: 4,
        );
        expect(snap.warnsignale, isNotEmpty);
        expect(
          snap.warnsignale.any((w) => w.zustaendigeRolle == SpielerRolle.cfo),
          isTrue,
        );
        expect(
          snap.warnsignale.any((w) => w.zustaendigeRolle == SpielerRolle.cto),
          isTrue,
        );
      }
    });
  });

  group('AFG-01..AFG-06: Situative Aufgaben, Eskalation & Offen im Team', () {
    test(
        'AFG-02: Situative Signale erzeugen passende Aufgaben mit Ursache/Folge',
        () {
      final firma = _baueFirma(
        projektart: Projektart.medizinprodukt,
      );
      firma.engine.s.setzeFuerEngine(
        techDebt: 2200,
        openBugs: 4,
        quality: 60,
      );
      final signale = situativeSignalAufgaben(
        firma,
        tag: 5,
        sprintAuslastung: 1.15,
        zulassungOffen: true,
        tagesaufgabeOffen: true,
      );
      final gefundeneSignale = signale.map((s) => s.signal).toSet();
      expect(
          gefundeneSignale,
          containsAll([
            SituativesSignal.techDebtUeberSchwelle,
            SituativesSignal.bugAelterAlsSchwelle,
            SituativesSignal.auslastungUeber100,
            SituativesSignal.zulassungsMeilenstein,
            SituativesSignal.aufgabeDesTagesOffen,
          ]));
      for (final s in signale) {
        expect(s.ursache, isNotEmpty);
        expect(s.folgeBeimIgnorieren, isNotEmpty);
        expect(s.fristTage, greaterThan(0));
      }
    });

    test(
        'AFG-04 & AFG-05: Eskalation hebt Aufgabe auf nächste Ebene; sichtbare Aufgaben sind auf <= 3 gedeckelt',
        () {
      final firma = _baueFirma();
      firma.engine.s.setzeFuerEngine(
        techDebt: 2600,
        openBugs: 4,
        ciGreen: false,
        reverted: 1,
        capital: 400,
      );

      final auswahl = aufgabenFuerRolle(
        firma,
        aktiveRolle: SpielerRolle.ceo,
        offeneEntscheidung: true,
        entscheidungsTitel: 'Architektur-Wahl',
        tag: 6,
        sprintNichtGeplant: true,
        sprintAuslastung: 1.2,
        tagesaufgabeOffen: true,
        ungelostSeitTagen: const {
          'pipeline': 3,
          'techDebtUeberSchwelle': 4,
        },
      );

      expect(auswahl.sichtbar.length, lessThanOrEqualTo(3));
      expect(auswahl.weitereAnzahl, greaterThan(0));
      expect(
        auswahl.alleAufgaben.any((s) => s.eskaliert),
        isTrue,
        reason: 'Überfällige Aufgaben müssen als eskaliert markiert sein',
      );

      final uebersicht = offenImTeamUebersicht(auswahl.alleAufgaben);
      expect(uebersicht.length, 14);
      expect(uebersicht[SpielerRolle.cto]!.offen, greaterThan(0));
    });
  });

  group('ROL-05 & ROL-06: Tutorial-Kapitel und Persistenz (Spielstand v5)', () {
    test('ROL-05: TutorialInhalt liefert das Rollenkapitel an erster Stelle',
        () {
      for (final r in PerspektivenKatalog.v1Rollen) {
        final liste = TutorialInhalt.kapitelFuerRolle(r.rolle);
        expect(liste.first.id, 'rolle-${r.rolle.name}');
        expect(liste.first.titel, contains(r.name));
        expect(liste.first.schritte.length, 3);
      }
    });

    test(
        'ROL-06: Spielstand v5 und EinstellungImSpeicher sichern aktiveRolle und geseheneRollenKarten',
        () async {
      final speicher = EinstellungImSpeicher();
      expect(await speicher.liesBevorzugteRolle(), isNull);
      await speicher.schreibBevorzugteRolle(SpielerRolle.cto.name);
      expect(await speicher.liesBevorzugteRolle(), 'cto');

      await speicher.schreibGeseheneRollenKarten(['ceo', 'cto']);
      expect(await speicher.liesGeseheneRollenKarten(), equals(['ceo', 'cto']));

      final stand = Spielstand.fromJson(const {
        'version': 5,
        'tag': 10,
        'aktiveRolle': 'productOwner',
        'geseheneRollenKarten': ['ceo', 'productOwner'],
      });
      expect(stand.aktiveRolle, 'productOwner');
      expect(stand.geseheneRollenKarten, containsAll(['ceo', 'productOwner']));
    });
  });
}
