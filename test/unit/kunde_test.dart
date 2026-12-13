// Tests fuer den Kunden-Auftrag (kunde.dart).
//
// WAS HIER GEPRUEFT WIRD — und warum:
// Der Kunde ist die einzige Instanz im Spiel, die GELD verspricht und
// Termine setzt. Wenn diese Zusagen nicht stimmen, ist jede Spiel-
// entscheidung Zufall. Deshalb pruefen diese Tests die KETTE:
//
//   Forderung -> Item -> Voraussetzung -> Punktzahl -> Termin
//
// Ein Bruch an einer Stelle macht die Planung beliebig. Der wichtigste
// Test ist [notwendigeItems]: GEMESSEN (2026-09-27) deckte der Auftrag
// nur 47 von 95 Punkten ab, weil die Fundamente (architektur, ui-geruest)
// in KEINER Forderung standen. Der Kunde sagt "anmelden", nicht
// "Architektur" — und trotzdem haengt alles daran.

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/kunde.dart';
// BacklogQuelle waehlt den Backlog je Projektart (Software ODER Maschine).
// Ohne diesen Import prueft der Test nur die halbe Welt.
import 'package:gitquest/core/maschinen_backlog.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/vertrag.dart';

void main() {
  group('Forderung — der Kunde spricht in Nutzen, nicht in Technik', () {
    test('jede Forderung nennt ihren Kundenwortlaut und ihre Begruendung', () {
      for (final art in Projektart.values) {
        final a = Kunde.fuer(art, art.empfohleneTage);
        for (final f in a.forderungen) {
          expect(f.kundenWort, isNotEmpty,
              reason: 'Forderung ${f.id} hat kein Kundenwort');
          expect(f.begruendung, isNotEmpty,
              reason: 'Forderung ${f.id} ist nicht begruendet');
          expect(f.erfuelltDurch, isNotEmpty,
              reason: 'Forderung ${f.id} zeigt auf keine Arbeit');
        }
      }
    });

    test('jede referenzierte Item-ID existiert wirklich im Backlog', () {
      // Ein Tippfehler hier waere unsichtbar: die Forderung waere
      // unerfuellbar, und der Spieler wuerde es erst am Termin merken.
      for (final art in Projektart.values) {
        final a = Kunde.fuer(art, art.empfohleneTage);
        for (final f in a.forderungen) {
          for (final id in f.erfuelltDurch) {
            expect(BacklogQuelle.finde(art, id), isNotNull,
                reason: 'Forderung ${f.id} nennt "$id" — '
                    'existiert im Backlog nicht');
          }
        }
      }
    });

    test('forderungenMitArbeit wirft Forderungen ohne Items raus', () {
      final a = Kunde.fuer(Projektart.software, 90);
      expect(a.forderungenMitArbeit.length, a.forderungen.length,
          reason: 'Software-Forderungen muessen alle Arbeit haben');
    });
  });

  group('Auftrag — die Voraussetzungs-Kette (Kernfund)', () {
    late Auftrag software;
    late Auftrag maschine;

    setUp(() {
      software = Kunde.fuer(Projektart.software, 90);
      maschine = Kunde.fuer(Projektart.maschine, 120);
    });

    test('notwendigeItems enthaelt die Fundamente, die nie bestellt werden',
        () {
      // DER TEST, DER DEN BUG GEFANGEN HAETTE.
      final noetig = software.notwendigeItems;
      expect(noetig.contains('architektur'), isTrue,
          reason: 'Architektur ist Fundament jeder Funktion und muss '
              'zum Auftrag gehoeren, auch wenn kein Kunde sie bestellt');
      expect(noetig.contains('ui-geruest'), isTrue,
          reason: 'Ohne UI-Geruest ist keine Oberflaeche lieferbar');
      expect(software.punkteMitVoraussetzungen,
          greaterThan(software.auftragsPunkte),
          reason: 'Mit Voraussetzungen MUSS mehr herauskommen als ohne');
    });

    test('stilleGrundlagen sind genau die unbestellten Items', () {
      final still = software.stilleGrundlagen;
      // Die Fundamente stehen in keiner Forderung — deshalb sind sie still.
      expect(still.contains('architektur'), isTrue);
      expect(still.contains('ui-geruest'), isTrue);
      // Und sie sind NICHT doppelt: ein Item, das eine Forderung nennt,
      // ist keine stille Grundlage.
      for (final f in software.forderungenMitArbeit) {
        for (final id in f.erfuelltDurch) {
          expect(still.contains(id), isFalse,
              reason: '$id wird bestellt und ist damit nicht still');
        }
      }
    });

    test('die Deckung ist nach dem Fix deutlich ueber der Haelfte', () {
      // GEMESSEN vor dem Fix: 47/95 = 49%. Danach: 63/95 = 66%.
      // Der Test haelt die UNTERGRENZE fest, nicht den Tageswert — er
      // soll einen Rueckfall fangen, nicht jede Kalibrierung blockieren.
      expect(software.deckung, greaterThan(0.6),
          reason: 'Der Auftrag muss den Grossteil des Backlogs binden — '
              'sonst ist Arbeit fuer die Termine folgenlos. '
              'Aktuell: ${(software.deckung * 100).toStringAsFixed(0)}%');
    });

    test('die Voraussetzungen sind fuer die Maschine TRANSITIV geschlossen',
        () {
      // KORREKTUR EINES EIGENEN TESTFEHLERS (2026-09-27):
      // Hier stand vorher `greaterThan(maschine.auftragsPunkte)` — und
      // fiel rot, weil Maschine 88 = 88 ist. Ich hielt das fuer einen
      // Bug im Backlog. GEMESSEN war das Gegenteil der Fall: das
      // Maschinen-Backlog IST bereits transitiv geschlossen. Die vier
      // Muss-Forderungen nennen alle vier Wurzeln (chassis, elektronik,
      // aktorik, steuerung), und JEDES weitere Item haengt an einer
      // davon. Es gibt also nichts Stillschweigendes mitzubringen —
      // deshalb ist 'gleich' hier das RICHTIGE Ergebnis, nicht mehr.
      //
      // Die richtige Aussage lautet daher >=, und der scharfe Test ist
      // nicht der Vergleich der Summen, sondern die Kette selbst.
      expect(maschine.punkteMitVoraussetzungen,
          greaterThanOrEqualTo(maschine.auftragsPunkte));

      // Der scharfe Test: ist ein Item im Auftrag, sind es seine
      // Voraussetzungen auch. Sonst waere die Auftragssumme zu klein und
      // der Termin unhaltbar.
      final noetig = maschine.notwendigeItems;
      for (final id in noetig) {
        final a = BacklogQuelle.finde(Projektart.maschine, id);
        if (a == null) continue;
        for (final v in a.voraussetzungen) {
          expect(noetig.contains(v), isTrue,
              reason: '$id ist im Auftrag, seine Voraussetzung "$v" '
                  'aber nicht — der Termin waere unhaltbar');
        }
      }
    });

    test('verlangtePunkte <= punkteMitVoraussetzungen', () {
      // Muss-Rang ist eine Teilmenge von allem Verlangten.
      expect(software.verlangtePunkte,
          lessThanOrEqualTo(software.punkteMitVoraussetzungen));
      expect(maschine.verlangtePunkte,
          lessThanOrEqualTo(maschine.punkteMitVoraussetzungen));
    });

    test('unverlangtePunkte ist der Rest zum Gesamtbacklog', () {
      final gesamt = BacklogQuelle.gesamtPunkte(Projektart.software);
      expect(software.unverlangtePunkte,
          gesamt - software.punkteMitVoraussetzungen);
      expect(software.unverlangtePunkte, greaterThan(0),
          reason: 'Es MUSS unverlangte Arbeit geben — sonst waere '
              'Planung kein Verzicht, sondern nur Abarbeiten');
    });

    test('Ballast zaehlt nicht in den Auftrag', () {
      expect(software.notwendigeItems.contains('emojis'), isFalse,
          reason: 'Ballast ist Projektschmuck und gehoert nicht dazu');
    });
  });

  group('Meilensteine — Termine sind Zusagen, keine Wuensche', () {
    test('die drei Termine liegen innerhalb der Projektperiode', () {
      for (final art in Projektart.values) {
        final tage = art.empfohleneTage;
        final a = Kunde.fuer(art, tage);
        expect(a.meilensteine.length, 3);
        for (final m in a.meilensteine) {
          expect(m.tag, greaterThan(0));
          expect(m.tag, lessThanOrEqualTo(tage),
              reason: 'Ein Termin nach Projektende ist kein Termin');
        }
      }
    });

    test('die Termine sind aufsteigend — kein Termin vor dem anderen', () {
      for (final art in Projektart.values) {
        final a = Kunde.fuer(art, art.empfohleneTage);
        for (var i = 1; i < a.meilensteine.length; i++) {
          expect(a.meilensteine[i].tag, greaterThan(a.meilensteine[i - 1].tag),
              reason: 'Termin $i liegt vor Termin ${i - 1}');
        }
      }
    });

    test('der Endtermin ist die geplante Periode', () {
      final a = Kunde.fuer(Projektart.software, 90);
      expect(a.endTag, 90);
      expect(a.wunschEndTag, 90);
    });

    test('jeder Meilenstein liefert Items, die es gibt', () {
      for (final art in Projektart.values) {
        final a = Kunde.fuer(art, art.empfohleneTage);
        for (final m in a.meilensteine) {
          expect(m.liefert, isNotEmpty);
          for (final id in m.liefert) {
            expect(BacklogQuelle.finde(art, id), isNotNull,
                reason: 'Meilenstein "${m.titel}" liefert "$id" — '
                    'existiert nicht');
          }
        }
      }
    });

    test('frisch gebaut ist nichts verschoben — der Rabatt ist null', () {
      final a = Kunde.fuer(Projektart.software, 90);
      for (final m in a.meilensteine) {
        expect(m.wurdeVerschoben, isFalse);
        expect(m.zugestaendnisRabatt, 0);
        expect(Terminverhandlung.gesamtRabatt(a), 0);
      }
    });

    test('punkte() eines Meilensteins zaehlt nur echte Items', () {
      final a = Kunde.fuer(Projektart.software, 90);
      for (final m in a.meilensteine) {
        expect(m.punkte(Projektart.software), greaterThan(0));
      }
    });
  });

  group('Terminverhandlung — Zeit kostet Geld', () {
    test('der Endtermin ist unverhandelbar', () {
      // Sonst koennte der Spieler das Projekt beliebig strecken und der
      // Druck waere weg. Der Endtermin ist das Versprechen.
      final a = Kunde.fuer(Projektart.software, 90);
      final verschoben =
          Terminverhandlung.verschiebe(a, a.meilensteine.length - 1, 20);
      expect(verschoben.endTag, a.endTag,
          reason: 'Der Endtermin darf sich NICHT verschieben lassen');
    });

    test('ein Zwischentermin laesst sich verschieben', () {
      final a = Kunde.fuer(Projektart.software, 90);
      final neu = Terminverhandlung.verschiebe(a, 0, 10);
      expect(neu.meilensteine[0].tag, a.meilensteine[0].tag + 10);
      expect(neu.meilensteine[0].wurdeVerschoben, isTrue);
      // Der Wunsch bleibt stehen — der Abstand IST das Zugestaendnis.
      expect(neu.meilensteine[0].wunschTag, a.meilensteine[0].wunschTag);
    });

    test('Verschieben kostet Rabatt, nicht Freiheit', () {
      final a = Kunde.fuer(Projektart.software, 90);
      final neu = Terminverhandlung.verschiebe(a, 0, 10);
      expect(Terminverhandlung.gesamtRabatt(neu), greaterThan(0));
      expect(Terminverhandlung.rabattFaktor(neu), lessThan(1.0));
    });

    test('der Rabatt ist gedeckelt — Verhandeln ist nie ruinierend', () {
      final a = Kunde.fuer(Projektart.software, 90);
      // Absurd weit schieben: der Rabatt darf nicht ins Unendliche.
      var neu = a;
      for (var i = 0; i < 10; i++) {
        neu = Terminverhandlung.verschiebe(neu, 0, 20);
      }
      expect(Terminverhandlung.rabattFaktor(neu), greaterThanOrEqualTo(0.6),
          reason: 'Der Rabatt muss bei 40% gedeckelt sein');
    });

    test('null Tage aendern nichts', () {
      final a = Kunde.fuer(Projektart.software, 90);
      final neu = Terminverhandlung.verschiebe(a, 0, 0);
      expect(Terminverhandlung.gesamtRabatt(neu), 0);
      expect(neu.meilensteine[0].tag, a.meilensteine[0].tag);
    });

    test('ein ungueltiger Index aendert nichts (kein Absturz)', () {
      final a = Kunde.fuer(Projektart.software, 90);
      expect(Terminverhandlung.verschiebe(a, -1, 5).endTag, a.endTag);
      expect(Terminverhandlung.verschiebe(a, 99, 5).endTag, a.endTag);
    });
  });

  group('Auftragswert — der Kunde zahlt, aber welcher Kurs?', () {
    test('das Verhandeln schmaelert den Auftragswert direkt', () {
      final a = Kunde.fuer(Projektart.software, 90);
      final ohne = Terminverhandlung.auftragsWert(Projektart.software, a);
      final neu = Terminverhandlung.verschiebe(a, 0, 10);
      final mit = Terminverhandlung.auftragsWert(Projektart.software, neu);
      expect(mit, lessThan(ohne),
          reason: 'Ein gratis Verhandeln waere ein Knopf ohne Wirkung');
    });

    test('die Maschine bringt mehr — gerechnet, nicht behauptet', () {
      // Derselbe Aufwand, ein groesserer Auftrag: der Ertragsfaktor.
      const basis = 100.0;
      expect(ProjektartWerte.ertrag(Projektart.maschine, basis),
          greaterThan(ProjektartWerte.ertrag(Projektart.software, basis)));
    });
  });

  group('Vertrag x Kunde — die Abrechnungsarten im Ernstfall', () {
    // Ein festes Team, damit die Art der einzige Unterschied ist.
    final team = [
      RollenKatalog.nachId('senior'),
      RollenKatalog.nachId('entwickler')
    ];
    Vertrag vertrag(Abrechnungsart art) =>
        Vertrag(art: Projektart.software, abrechnung: art, team: team);

    test(
        'Festpreis: Mehrarbeit bringt dem Kunden nichts extra — sie kostet nur',
        () {
      final v = vertrag(Abrechnungsart.festpreis);
      final weniger =
          v.auftragsWert(vereinbartePunkte: 60, geleistetePunkte: 60);
      final mehr = v.auftragsWert(vereinbartePunkte: 60, geleistetePunkte: 80);
      expect(mehr, weniger,
          reason: 'Beim Festpreis steht der Preis — genau daraus '
              'entsteht der Druck, den Umfang richtig zu schaetzen');
    });

    test('Aufwand: mehr Arbeit bringt mehr Geld, aber nur bis zum Deckel', () {
      final v = vertrag(Abrechnungsart.aufwand);
      final weniger =
          v.auftragsWert(vereinbartePunkte: 60, geleistetePunkte: 40);
      final genau = v.auftragsWert(vereinbartePunkte: 60, geleistetePunkte: 60);
      final mehr = v.auftragsWert(vereinbartePunkte: 60, geleistetePunkte: 80);
      expect(genau, greaterThan(weniger), reason: 'Fleiss muss sich auszahlen');
      expect(mehr, greaterThan(genau));
      // Aber die Obergrenze steht.
      final grenze = v.aufwandsDeckel(60);
      for (final p in [60, 100, 500, 5000]) {
        expect(v.auftragsWert(vereinbartePunkte: 60, geleistetePunkte: p),
            lessThanOrEqualTo(grenze + 0.01),
            reason: 'Der Deckel muss halten, auch bei $p Punkten');
      }
    });

    test('Mischung: der vereinbarte Teil steht, Erweiterungen zahlen sich aus',
        () {
      final v = vertrag(Abrechnungsart.mischung);
      final basis = v.auftragsWert(vereinbartePunkte: 60, geleistetePunkte: 60);
      final mehr = v.auftragsWert(vereinbartePunkte: 60, geleistetePunkte: 80);
      expect(mehr, greaterThan(basis),
          reason: 'Was der Kunde NACHTRAEGLICH will, ist Geld');
      // Und eine Unterschreitung wird nicht bestraft.
      final weniger =
          v.auftragsWert(vereinbartePunkte: 60, geleistetePunkte: 40);
      expect(weniger, basis,
          reason: 'Der vereinbarte Auftrag steht, auch wenn weniger '
              'geliefert wurde — sonst waere der Festpreis-Anteil keiner');
    });

    test('nur Festpreis-Anteile tragen das Umfangsrisiko der Firma', () {
      expect(vertrag(Abrechnungsart.festpreis).firmaTraegtRisiko, isTrue);
      expect(vertrag(Abrechnungsart.mischung).firmaTraegtRisiko, isTrue);
      expect(vertrag(Abrechnungsart.aufwand).firmaTraegtRisiko, isFalse);
    });

    test('jedes Vertragsurteil erklaert die Folge fuer den Spieler', () {
      for (final art in Abrechnungsart.values) {
        final urteil = vertrag(art).urteil();
        expect(urteil, isNotEmpty);
        expect(urteil.length, greaterThan(40),
            reason: 'Ein Urteil ist mehr als ein Wort');
      }
    });
  });

  group('MeilensteinBefund — gerissen heisst nicht verloren', () {
    test('ein gehaltener Meilenstein kostet nichts', () {
      final a = Kunde.fuer(Projektart.software, 90);
      const befund = MeilensteinBefund(
          meilenstein: Meilenstein(
            tag: 45,
            titel: 'Demo',
            liefert: [],
            wunschTag: 45,
          ),
          gehalten: true);
      expect(befund.strafe, 0);
      expect(befund.reputationsVerlust, 0);
      expect(befund.fehlend, isEmpty);
      expect(befund.gehalten, isTrue);
      // Der Auftrag bleibt bestehen — das Spiel endet nicht am Termin.
      expect(a.endTag, 90);
    });

    test('ein gerissener Meilenstein nennt, was fehlt', () {
      const befund = MeilensteinBefund(
        meilenstein: Meilenstein(
          tag: 45,
          titel: 'Demo',
          liefert: ['auth-flow'],
          wunschTag: 45,
        ),
        gehalten: false,
        fehlend: ['auth-flow'],
        strafe: 1200,
        reputationsVerlust: 0.1,
      );
      expect(befund.fehlend, contains('auth-flow'));
      expect(befund.strafe, greaterThan(0));
      expect(befund.gehalten, isFalse);
    });
  });

  group('Gegenmassnahme — Vorschlaege, keine Befehle', () {
    test('der Netto-Nutzen ist Rettung minus Kosten', () {
      const g = Gegenmassnahme(
        kunde: 'Kunde',
        massnahme: 'Umfang schneiden',
        begruendung: 'Die Suchfunktion ist nicht lebenswichtig.',
        rettetEur: 4000,
        kostetEur: 500,
      );
      expect(g.netto, 3500);
    });

    test('eine Massnahme ohne Kosten hat vollen Nutzen', () {
      const g = Gegenmassnahme(
        kunde: 'Kunde',
        massnahme: 'Termin verschieben',
        begruendung: 'Wir brauchen zwei Wochen.',
        rettetEur: 2500,
      );
      expect(g.kostetEur, 0);
      expect(g.netto, 2500);
    });
  });
}
