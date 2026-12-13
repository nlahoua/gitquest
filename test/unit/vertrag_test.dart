// Tests fuer das Abrechnungsmodell (vertrag.dart).
//
// Geprueft wird, was den Spieler GELD kostet oder einbringt:
//   1. Die drei Abrechnungsarten rechnen VERSCHIEDEN.
//   2. Festpreis: Mehrarbeit bringt keinen Cent mehr — der Kern des Drucks.
//   3. Aufwand: Mehrarbeit bringt Geld, aber nur bis zum Deckel.
//   4. Mischung: Erweiterungen werden bezahlt.
//   5. Die zehn Rollen: billiger Satz ist NICHT billiger je Punkt.
//   6. Team-Kennzahlen (Leistung, Nacharbeit, EUR/Punkt).

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/vertrag.dart';

void main() {
  group('Abrechnungsart — Eigenschaften', () {
    test('Festpreis hat Festpreis-, aber keinen Aufwandsanteil', () {
      expect(Abrechnungsart.festpreis.hatFestpreisAnteil, isTrue);
      expect(Abrechnungsart.festpreis.hatAufwandsAnteil, isFalse);
    });

    test('Aufwand hat Aufwands-, aber keinen Festpreisanteil', () {
      expect(Abrechnungsart.aufwand.hatAufwandsAnteil, isTrue);
      expect(Abrechnungsart.aufwand.hatFestpreisAnteil, isFalse);
    });

    test('Mischung hat BEIDE Anteile', () {
      expect(Abrechnungsart.mischung.hatFestpreisAnteil, isTrue);
      expect(Abrechnungsart.mischung.hatAufwandsAnteil, isTrue);
    });

    test('jede Art hat Bezeichnung und Beschreibung', () {
      for (final a in Abrechnungsart.values) {
        expect(a.bezeichnung, isNotEmpty);
        expect(a.beschreibung, isNotEmpty);
      }
    });
  });

  group('Rollen — der Katalog', () {
    test('fuenfzehn Rollen, vom Praktikanten bis zu Spezialisten', () {
      // FUENFZEHN seit dem Medizinprodukt: drei neue Spezialisten
      // (Regulatory, QM, klinischer Nachweis) sind Fachrichtungen und
      // stehen deshalb am ENDE — die Karriereleiter bleibt unveraendert.
      expect(RollenKatalog.alle.length, 15);
      expect(RollenKatalog.alle.first.id, 'praktikant');
      // Der Physiker bleibt der TEUERSTE, steht aber nicht mehr allein
      // am Ende: die neuen Rollen haengen hinten dran.
      final teuerster = RollenKatalog.alle
          .reduce((a, b) => a.stundensatz >= b.stundensatz ? a : b);
      expect(teuerster.id, 'physiker');
      expect(
          RollenKatalog.alle.map((r) => r.id),
          containsAll([
            'verfahrenstechniker',
            'inbetriebnehmer',
            'regulatory',
            'qualitaetsmanagement',
            'klinischer-nachweis',
          ]));
    });

    test('Stundensaetze steigen monoton im NACHWUCHS-BAND', () {
      // Nur das Nachwuchsband ist eine Karriereleiter. Die Spezialisten
      // stehen ausserhalb: ein Architekt ist keine Stufe ueber dem Senior.
      final saetze = RollenKatalog.nachwuchs.map((r) => r.stundensatz).toList();
      for (var i = 1; i < saetze.length; i++) {
        expect(saetze[i] >= saetze[i - 1], isTrue,
            reason: 'Nachwuchs $i ist billiger als Nachwuchs ${i - 1}');
      }
    });

    test('Leistung steigt monoton im NACHWUCHS-BAND', () {
      final leistung =
          RollenKatalog.nachwuchs.map((r) => r.punkteProTag).toList();
      for (var i = 1; i < leistung.length; i++) {
        expect(leistung[i] >= leistung[i - 1], isTrue,
            reason: 'Nachwuchs $i leistet weniger als Nachwuchs ${i - 1}');
      }
    });

    test('Fehleranteil sinkt monoton im NACHWUCHS-BAND', () {
      final fehler =
          RollenKatalog.nachwuchs.map((r) => r.fehlerAnteil).toList();
      for (var i = 1; i < fehler.length; i++) {
        expect(fehler[i] <= fehler[i - 1], isTrue,
            reason: 'Nachwuchs $i macht mehr Fehler als Nachwuchs ${i - 1}');
      }
    });

    test('Spezialisten sind als solche gekennzeichnet', () {
      // GEFUNDEN (2026-09-27): Diese fuenf sind Fachrichtungen, keine
      // Karrierestufen. Wird das Kennzeichen entfernt, bricht die
      // Monotonie — und genau davor schuetzt dieser Test.
      //
      // ZEHN seit dem Medizinprodukt: Regulatory, Qualitaetsmanagement
      // und klinischer Nachweis kommen hinzu. Die Liste wird NICHT gelockert —
      // sie wird erweitert, damit ein neuer Spezialist auffaellt.
      final spez = RollenKatalog.alle.where((r) => r.istSpezialist).toList();
      expect(spez.length, 10);
      expect(spez.map((r) => r.id).toSet(), {
        'architekt',
        'testlead',
        'maschinenbau',
        'elektro',
        'physiker',
        'verfahrenstechniker',
        'inbetriebnehmer',
        'regulatory',
        'qualitaetsmanagement',
        'klinischer-nachweis',
      });
    });

    test('Nachwuchs und Spezialisten trennen sich sauber', () {
      expect(RollenKatalog.nachwuchs.length, 5);
      expect(
          RollenKatalog.alle.length,
          RollenKatalog.nachwuchs.length +
              RollenKatalog.alle.where((r) => r.istSpezialist).length);
    });

    test('jede Rolle mit Bindung ist an genau eine Projektart gebunden', () {
      // Die Aussage hat sich mit der dritten Art geaendert: es gibt nicht
      // mehr "die Maschinenbau-Rollen", sondern Rollen mit einer Bindung
      // und Rollen ohne. Wer eine Bindung setzt, muss sie auch meinen.
      final gebunden = RollenKatalog.alle
          .where((r) => r.fuerProjektart != null)
          .map((r) => r.id)
          .toSet();
      expect(gebunden, {
        'maschinenbau',
        'elektro',
        'verfahrenstechniker',
        'inbetriebnehmer',
        'regulatory',
        'qualitaetsmanagement',
        'klinischer-nachweis',
      });

      // Und der Kern: jede gebundene Rolle traegt nur in der einen Art,
      // in der anderen nicht. Eine Bindung, die nichts bewirkt, waere
      // eine Behauptung.
      for (final r
          in RollenKatalog.alle.where((r) => r.fuerProjektart != null)) {
        final art =
            Projektart.values.firstWhere((a) => a.name == r.fuerProjektart);
        expect(RollenKatalog.passtZu(r, art), isTrue);
        for (final andere in Projektart.values) {
          if (andere == art) continue;
          expect(RollenKatalog.passtZu(r, andere), isFalse,
              reason: '${r.id} darf in ${andere.name} nicht tragen');
        }
      }
    });

    test('passtZu: Maschinenbau-Rollen passen nicht in Software', () {
      final mb = RollenKatalog.nachId('maschinenbau');
      expect(RollenKatalog.passtZu(mb, Projektart.maschine), isTrue);
      expect(RollenKatalog.passtZu(mb, Projektart.software), isFalse,
          reason: 'Ein Maschinenbauer traegt in einem Software-Projekt '
              'keine Fundamente — das ist die Aussage, nicht ein Verbot');
    });

    test('passtZu: Nachwuchs passt ueberall', () {
      for (final r in RollenKatalog.nachwuchs) {
        for (final art in Projektart.values) {
          expect(RollenKatalog.passtZu(r, art), isTrue,
              reason: '${r.id} muss ueberall einsetzbar sein');
        }
      }
    });

    test('nachId findet jede Rolle, unbekannte faellt auf Default', () {
      expect(RollenKatalog.nachId('physiker').id, 'physiker');
      expect(RollenKatalog.nachId('praktikant').id, 'praktikant');
      // Unbekannt -> Default (Entwickler), damit nie null zurueckkommt.
      expect(RollenKatalog.nachId('gibtsnicht').id, 'entwickler');
    });

    test('DER KERN: billiger Satz ist nicht billiger je Punkt', () {
      // GEMESSEN (2026-09-27): der Praktikant ist je Stunde der billigste
      // (18 EUR), je geleistetem Punkt aber der TEUERSTE im Nachwuchs
      // (180 EUR/P gegen 173 EUR/P beim Entwickler). Damit ist die
      // Lektion: der Stundensatz ist kein Preis, er ist eine Falle.
      final praktikant = RollenKatalog.nachId('praktikant');
      final entwickler = RollenKatalog.nachId('entwickler');
      expect(praktikant.stundensatz < entwickler.stundensatz, isTrue,
          reason: 'Der Praktikant muss je Stunde billiger sein');
      expect(praktikant.euroProPunkt > entwickler.euroProPunkt, isTrue,
          reason: 'Der Praktikant darf je Punkt NICHT billiger sein — '
              'das ist die Lektion des Spiels');
    });

    test('der guenstigste Punkt liegt in der MITTE, nicht am Rand', () {
      // GEMESSEN (2026-09-27): Werkstudent 160 EUR/P schlaegt sowohl
      // Praktikant (180) als auch Senior (175,5). Es gibt einen Sweet
      // Spot — "so billig wie moeglich" ist genauso falsch wie
      // "so erfahren wie moeglich".
      final band = RollenKatalog.nachwuchs;
      final punkte = band.map((r) => r.euroProPunkt).toList();
      final minIndex = punkte.indexOf(punkte.reduce((a, b) => a < b ? a : b));
      expect(minIndex, greaterThan(0),
          reason: 'Das Optimum darf nicht der billigste Praktikant sein');
      expect(minIndex, lessThan(punkte.length - 1),
          reason: 'Das Optimum darf nicht der teuerste Senior sein');
    });

    test('der teuerste Satz ist nicht der teuerste Punkt', () {
      final physiker = RollenKatalog.nachId('physiker');
      final praktikant = RollenKatalog.nachId('praktikant');
      // 110/3.4 gegen 18/0.8 — der Physiker hat den hoechsten Satz UND
      // die hoechste Leistung. Beide Aussagen sind wahr und lehrreich.
      expect(physiker.stundensatz > praktikant.stundensatz, isTrue);
      expect(physiker.punkteProTag > praktikant.punkteProTag, isTrue);
    });
  });

  group('RollenKatalog — Teamkennzahlen', () {
    test('Teamleistung ist die Summe der Einzelleistungen', () {
      final team = [
        RollenKatalog.nachId('senior'),
        RollenKatalog.nachId('junior')
      ];
      expect(
        RollenKatalog.teamLeistung(team),
        closeTo(3.1 + 1.8, 0.001),
      );
    });

    test('leeres Team hat Leistung 0 und unendliche Kosten je Punkt', () {
      expect(RollenKatalog.teamLeistung(const []), 0);
      expect(RollenKatalog.teamEuroProPunkt(const []), double.infinity);
      expect(RollenKatalog.durchschnittsSatz(const []), 0);
    });

    test('Nacharbeit ist der gewichtete Fehleranteil', () {
      final team = [RollenKatalog.nachId('praktikant')];
      expect(
        RollenKatalog.teamNacharbeit(team),
        closeTo(0.18, 0.001),
      );
    });

    test('erfahreneres Team hat weniger Nacharbeit', () {
      final jung = [RollenKatalog.nachId('junior')];
      final alt = [RollenKatalog.nachId('senior')];
      expect(
        RollenKatalog.teamNacharbeit(alt) < RollenKatalog.teamNacharbeit(jung),
        isTrue,
      );
    });

    test('Startteam passt zur Projektart', () {
      final soft = RollenKatalog.startteam(Projektart.software);
      final maschine = RollenKatalog.startteam(Projektart.maschine);
      expect(soft.any((r) => r.id == 'entwickler'), isTrue);
      expect(maschine.any((r) => r.id == 'maschinenbau'), isTrue);
      expect(maschine.any((r) => r.id == 'elektro'), isTrue);
    });
  });

  group('Vertrag — Auftragswert je Abrechnungsart', () {
    Vertrag vertrag(Abrechnungsart art) => Vertrag(
          art: Projektart.software,
          abrechnung: art,
          team: [RollenKatalog.nachId('entwickler')],
        );

    test('Festpreis: MEHRarbeit aendert den Wert NICHT', () {
      final v = vertrag(Abrechnungsart.festpreis);
      final genau = v.auftragsWert(vereinbartePunkte: 50, geleistetePunkte: 50);
      final mehr = v.auftragsWert(vereinbartePunkte: 50, geleistetePunkte: 70);
      expect(mehr, genau,
          reason: 'Beim Festpreis darf Mehrarbeit keinen Cent bringen — '
              'genau daraus entsteht der Druck');
    });

    test('Festpreis: WENIGER Arbeit aendert den Wert auch nicht', () {
      final v = vertrag(Abrechnungsart.festpreis);
      final genau = v.auftragsWert(vereinbartePunkte: 50, geleistetePunkte: 50);
      final weniger =
          v.auftragsWert(vereinbartePunkte: 50, geleistetePunkte: 30);
      expect(weniger, genau,
          reason: 'Der Kunde zahlt den vereinbarten Preis, nicht die '
              'geleistete Arbeit');
    });

    test('Aufwand: mehr Arbeit bringt mehr Geld', () {
      final v = vertrag(Abrechnungsart.aufwand);
      final wenig = v.auftragsWert(vereinbartePunkte: 50, geleistetePunkte: 40);
      final viel = v.auftragsWert(vereinbartePunkte: 50, geleistetePunkte: 50);
      expect(viel > wenig, isTrue);
    });

    test('Aufwand: der Deckel greift — danach kein Euro mehr', () {
      final v = vertrag(Abrechnungsart.aufwand);
      final amDeckel =
          v.auftragsWert(vereinbartePunkte: 50, geleistetePunkte: 68);
      final darueber =
          v.auftragsWert(vereinbartePunkte: 50, geleistetePunkte: 200);
      expect(darueber, closeTo(amDeckel, 0.01),
          reason: 'Ueber dem Deckel darf der Wert nicht weiter steigen');
      expect(darueber, closeTo(v.aufwandsDeckel(50), 0.01));
    });

    test('Mischung: Erweiterungen werden bezahlt', () {
      final v = vertrag(Abrechnungsart.mischung);
      final basis = v.auftragsWert(vereinbartePunkte: 50, geleistetePunkte: 50);
      final erweitert =
          v.auftragsWert(vereinbartePunkte: 50, geleistetePunkte: 60);
      expect(erweitert > basis, isTrue,
          reason: 'Bei Mischung muss eine Erweiterung Geld bringen');
    });

    test('Mischung: weniger Arbeit senkt den Wert nicht (Festpreis-Anteil)',
        () {
      final v = vertrag(Abrechnungsart.mischung);
      final basis = v.auftragsWert(vereinbartePunkte: 50, geleistetePunkte: 50);
      final weniger =
          v.auftragsWert(vereinbartePunkte: 50, geleistetePunkte: 30);
      expect(weniger, basis);
    });

    test('nur der Festpreis-Anteil traegt das Umfangsrisiko', () {
      expect(vertrag(Abrechnungsart.festpreis).firmaTraegtRisiko, isTrue);
      expect(vertrag(Abrechnungsart.mischung).firmaTraegtRisiko, isTrue);
      expect(vertrag(Abrechnungsart.aufwand).firmaTraegtRisiko, isFalse);
    });
  });

  group('Vertrag — rechnen', () {
    final v = Vertrag(
      art: Projektart.software,
      abrechnung: Abrechnungsart.festpreis,
      team: [RollenKatalog.nachId('entwickler')],
    );

    test('Festpreis liegt ueber den reinen Personalkosten (Risiko)', () {
      final preis = v.festpreis(50);
      final kosten = v.personalkosten(50);
      expect(preis > kosten, isTrue,
          reason: 'Der Festpreis muss den Risikoaufschlag enthalten');
      expect(preis, closeTo(kosten * 1.25, 1.0));
    });

    test('groesserer Umfang kostet mehr Zeit', () {
      expect(v.tageFuer(100) > v.tageFuer(50), isTrue);
    });

    test('leeres Team: keine Leistung, keine Division durch null', () {
      const leer = Vertrag(
        art: Projektart.software,
        abrechnung: Abrechnungsart.festpreis,
        team: [],
      );
      expect(leer.punkteProTag, 0);
      expect(leer.tageFuer(50), 0);
      expect(leer.festpreis(50), 0);
    });

    test('jede Abrechnungsart liefert ein Urteil', () {
      for (final a in Abrechnungsart.values) {
        final t = Vertrag(
          art: Projektart.software,
          abrechnung: a,
          team: [RollenKatalog.nachId('senior')],
        );
        expect(t.urteil(), isNotEmpty);
      }
    });
  });
}
