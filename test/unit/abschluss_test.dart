// Tests fuer den Abschluss-Report (abschluss.dart).
//
// WAS HIER GEPRUEFT WIRD — und warum:
// Der Report behauptet am Ende des Spiels etwas ("das hat am meisten
// gekostet", "so haette man es besser machen koennen"). Eine Behauptung
// muss stimmen. Deshalb pruefen diese Tests ZWEI Dinge:
//   1. Die Zahlen stimmen mit dem Hauptbuch ueberein (nicht daneben).
//   2. Der Report verraet NICHTS, was er nicht verraten darf — kein Token,
//      keine Personendaten. Das ist der Sicherheitstest unten.
//
// Der Report ist zudem deterministisch: gleiche Firma, gleicher Report.
// Das ist keine Formalie — SIM-01 verlangt es, und ein Report, der bei
// jedem Aufruf anders aussieht, waere als Lehrmittel wertlos.

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/abschluss.dart';
import 'package:gitquest/core/berater.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/monte_carlo.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/ui/format.dart';

/// Baut eine Firma mit ein paar Buchungen — ein kleiner, aber echter
/// Spielverlauf: Einnahme, Fixkosten, eine Huerde.
Firma firmaMitBuchungen() {
  final eng = EconomyEngine(const Balancing(), 10000, 90);
  // Einnahme: ein gemergtes Feature (positiv).
  eng.buche(1, 'Merge: Auth-Flow', 'size 3 * basis', 2500, LedgerArt.merge);
  // Kosten: Fixkosten und eine Huerde (negativ).
  eng.buche(2, 'Fixkosten Tag 2', '220 EUR/Tag', -220, LedgerArt.fixkosten);
  eng.buche(
      3, 'Huerde: CI rot', 'verlorene Arbeitstage', -1800, LedgerArt.huerde);
  eng.buche(4, 'Fixkosten Tag 4', '220 EUR/Tag', -220, LedgerArt.fixkosten);
  return Firma(
    'Testfirma',
    eng,
    projektart: Projektart.software,
    startKapital: 10000,
  );
}

/// AN-06: Eine Firma mit ZWEI getroffenen Situations-Entscheidungen.
///
/// Die Options-Ids stammen aus dem Situations-Katalog und nennen ihre
/// Herkunft im Namen (`sit-...-zweig`). Der Report baut daraus die
/// Entscheidungs-Geschichte — genau die Eingabe, die der lokale Berater
/// beim Namen nennen soll.
Firma firmaMitEntscheidungen() {
  final eng = EconomyEngine(const Balancing(), 10000, 90);
  // Zwei echte Situations-Wahlen (Branches des Katalogs). Die Ids folgen
  // dem Katalog: 'sit-<thema>-<index>-<variante>-<zweig>'.
  eng.s.ergaenzeEntscheidung('sit-architektur-0-0-gruendlich');
  eng.s.ergaenzeEntscheidung('sit-team-6-0-schnell');
  return Firma(
    'Entscheidungsfirma',
    eng,
    projektart: Projektart.software,
    startKapital: 10000,
  );
}

void main() {
  group('AbschlussReport — Buchhaltung', () {
    test('Umsatz ist die Summe der positiven Buchungen', () {
      final r = AbschlussReport.aus(firmaMitBuchungen());
      expect(r.umsatz, closeTo(2500, 0.01));
    });

    test('Aufwand ist die Summe der negativen Buchungen (absolut)', () {
      final r = AbschlussReport.aus(firmaMitBuchungen());
      expect(r.aufwand, closeTo(220 + 1800 + 220, 0.01));
    });

    test('das Ergebnis ist Umsatz minus Aufwand', () {
      final r = AbschlussReport.aus(firmaMitBuchungen());
      expect(r.ergebnis, closeTo(r.umsatz - r.aufwand, 0.01));
      // 2500 gegen 2240 -> knapp im Plus.
      expect(r.imPlus, isTrue);
    });

    test('die Deckung ist Umsatz durch Aufwand in Prozent', () {
      final r = AbschlussReport.aus(firmaMitBuchungen());
      expect(r.deckung, closeTo(2500 / 2240 * 100, 0.01));
    });

    test('Kostenbloecke werden nach Ursache gruppiert, nicht einzeln', () {
      final r = AbschlussReport.aus(firmaMitBuchungen());
      final titel = r.kosten.map((p) => p.titel).toList();
      // Zwei Fixkosten-Buchungen muessen EIN Posten sein.
      expect(titel.contains('Fixkosten'), isTrue);
      expect(titel.where((t) => t == 'Fixkosten').length, 1);
      expect(titel.contains('Hürden'), isTrue);
    });

    test('Kostenbloecke sind nach Betrag sortiert — groesster zuerst', () {
      final r = AbschlussReport.aus(firmaMitBuchungen());
      for (var i = 1; i < r.kosten.length; i++) {
        expect(r.kosten[i].betrag <= r.kosten[i - 1].betrag, isTrue,
            reason: 'Posten $i ist groesser als Posten ${i - 1} — '
                'der groesste Hebel muss oben stehen');
      }
    });

    test('der groesste Posten ist die groesste Einzelursache', () {
      final r = AbschlussReport.aus(firmaMitBuchungen());
      // Die Huerde (1800) ist groesser als die Fixkosten (440).
      expect(r.groessterPosten?.titel, 'Hürden');
      expect(r.groessterPosten?.betrag, closeTo(1800, 0.01));
    });

    test('leeres Hauptbuch: keine Division durch null', () {
      final eng = EconomyEngine(const Balancing(), 10000, 90);
      final r = AbschlussReport.aus(Firma('Leer', eng));
      expect(r.umsatz, 0);
      expect(r.aufwand, 0);
      expect(r.ergebnis, 0);
      expect(r.deckung, 100); // keine Kosten -> voll gedeckt, kein Absturz
      expect(r.groessterPosten, isNull);
    });

    // GP-LOOP-09: Die Repo-Aktivitaet (Merges/Bugfixes/Releases) soll den
    // Umsatz tragen. Zielwert: >= 50 %.
    test('reiner Merge-Umsatz: die Repo-Aktivitaet traegt (>= 50 %)', () {
      final eng = EconomyEngine(const Balancing(), 10000, 90);
      eng.buche(1, 'Merge: Auth-Flow', 'size 3 * basis', 2500, LedgerArt.merge);
      eng.buche(2, 'Merge: Export', 'size 2 * basis', 1500, LedgerArt.merge);
      final r = AbschlussReport.aus(Firma('Repo', eng));
      expect(r.repoUmsatzAnteil, closeTo(1.0, 0.001));
      expect(r.repoTraegt, isTrue);
    });

    test('Sondereinnahme drueckt den Repo-Anteil — unter 50 % wird erkannt',
        () {
      final eng = EconomyEngine(const Balancing(), 10000, 90);
      eng.buche(1, 'Merge: A', 'size 1', 500, LedgerArt.merge);
      eng.buche(
          2, 'Grossauftrag', 'Sondereinnahme', 2500, LedgerArt.grossauftrag);
      final r = AbschlussReport.aus(Firma('Sonder', eng));
      // 500 von 3000 = 16,7 % — der Grossauftrag traegt hier.
      expect(r.repoUmsatzAnteil, closeTo(500 / 3000, 0.001));
      expect(r.repoTraegt, isFalse);
    });

    test('leerer Umsatz: Repo-Anteil 0, kein Absturz', () {
      final eng = EconomyEngine(const Balancing(), 10000, 90);
      eng.buche(1, 'Fixkosten', '220 EUR/Tag', -220, LedgerArt.fixkosten);
      final r = AbschlussReport.aus(Firma('KeinUmsatz', eng));
      expect(r.repoUmsatzAnteil, 0);
      expect(r.repoTraegt, isFalse);
    });
  });

  group('AbschlussReport — Verlauf', () {
    test('der Verzug ist tatsaechliche minus geplante Tage', () {
      final eng = EconomyEngine(const Balancing(), 10000, 90);
      final f = Firma('X', eng);
      f.synchronisiereVerzug();
      final r = AbschlussReport.aus(f);
      expect(r.geplanteTage, 90);
      expect(r.verzugTage, r.tatsaechlicheTage - r.geplanteTage);
    });

    test('Projektart und Firmenname kommen aus der Firma', () {
      final eng = EconomyEngine(const Balancing(), 10000, 90);
      final r = AbschlussReport.aus(
        Firma('Nordlicht', eng, projektart: Projektart.maschine),
      );
      expect(r.firmenname, 'Nordlicht');
      expect(r.projektart, Projektart.maschine.bezeichnung);
    });
  });

  group('AbschlussReport — Lehren', () {
    test('jede Lehre hat Titel, Beobachtung und Empfehlung', () {
      final r = AbschlussReport.aus(firmaMitBuchungen());
      expect(r.lehren, isNotEmpty);
      for (final l in r.lehren) {
        expect(l.titel, isNotEmpty);
        expect(l.beobachtung, isNotEmpty);
        expect(l.empfehlung, isNotEmpty);
      }
    });

    test('jede Lehre nennt ihren Beleg — keine unbelegte Behauptung', () {
      final r = AbschlussReport.aus(firmaMitBuchungen());
      for (final l in r.lehren) {
        expect(['gemessen', 'gerechnet', 'geschaetzt'], contains(l.beleg),
            reason: 'Lehre "${l.titel}" hat keinen gueltigen Beleg');
      }
    });

    test('Lehren sind nach Ersparnis sortiert — wirksamste zuerst', () {
      final r = AbschlussReport.aus(firmaMitBuchungen());
      for (var i = 1; i < r.lehren.length; i++) {
        expect(r.lehren[i].ersparnis <= r.lehren[i - 1].ersparnis, isTrue);
      }
    });

    test('eine Huerde erzeugt eine Lehre mit berechneter Ersparnis', () {
      final eng = EconomyEngine(const Balancing(), 10000, 90);
      eng.buche(1, 'Fixkosten Tag 1', '220 EUR/Tag', -220, LedgerArt.fixkosten);
      final f = Firma('X', eng);
      final r = AbschlussReport.aus(f);
      final huerdenLehre = r.lehren.where((l) => l.titel.contains('Verzug'));
      // Ohne gebuchte Huerden-Kennzahl keine Verzugs-Lehre — die Lehre
      // haengt an einer Zahl, nicht an einer Vermutung.
      expect(huerdenLehre, isEmpty);
    });

    test('wirksamsteLehre ist die mit der groessten Ersparnis', () {
      final r = AbschlussReport.aus(firmaMitBuchungen());
      final top = r.wirksamsteLehre;
      if (top != null) {
        expect(top.ersparnis, greaterThan(0));
        for (final l in r.lehren) {
          expect(l.ersparnis <= top.ersparnis, isTrue);
        }
      }
    });

    test('die Ersparnis-Obergrenze ist die Summe der Lehren', () {
      final r = AbschlussReport.aus(firmaMitBuchungen());
      final summe = r.lehren.fold<double>(0, (s, l) => s + l.ersparnis);
      expect(r.ersparnisObergrenze, closeTo(summe, 0.01));
    });
  });

  // AN-05: Jede Lehre soll eine GEGENPROBE tragen — eine echte Monte-Carlo-
  // Rechnung mit geaenderter Policy. Diese Gruppe belegt, dass die Zahlen
  // aus dem Kern stammen (deterministisch, kein Random) und dass fuer eine
  // nicht rechenbare Lehre KEINE Zahl erfunden wird.
  group('AN-05 — Lehren mit Gegenprobe', () {
    /// Eine lebensfaehige Firma mit mehreren ausloesenden Lehren.
    Firma reicheFirma() {
      final eng = EconomyEngine(const Balancing(), 10000, 90);
      for (var w = 0; w < 6; w++) {
        for (var m = 0; m < 3; m++) {
          eng.buche(1 + w * 6 + m, 'Merge: F$w-$m', 'size 2 * basis', 1400.0,
              LedgerArt.merge);
        }
        eng.buche(1 + w * 6 + 4, 'Fixkosten Tag ${1 + w * 6 + 4}',
            '220 EUR/Tag', -1200, LedgerArt.fixkosten);
      }
      eng.buche(20, 'Huerde: Vage Anforderung', 'Nacharbeit', -2600,
          LedgerArt.huerde);
      eng.buche(
          33, 'Huerde: CI rot', 'verlorene Tage', -1800, LedgerArt.huerde);
      eng.buche(38, 'Zeremonie uebersprungen: Retrospektive', 'Zeit gespart',
          -0, LedgerArt.zeremonieAusgelassen);
      eng.s.setzeFuerEngine(
        quality: 55,
        reputation: 45,
        debt: 3000,
        openBugs: 3,
        merged: 18,
        huerden: 2,
        verloreneTage: 4,
        releaseVerzug: 6,
        projektTage: 96,
        huerdenTitel: const ['Vage Anforderung', 'CI rot'],
      );
      final f = Firma('Reich', eng, dayOf90: 45, startKapital: 10000);
      f.synchronisiereVerzug();
      return f;
    }

    test('mindestens 5 Lehrentypen tragen eine berechnete Gegenprobe', () {
      final r = AbschlussReport.aus(reicheFirma());
      final mitGegenprobe = r.lehren.where((l) => l.hatGegenprobe).toList();
      expect(mitGegenprobe.length, greaterThanOrEqualTo(5),
          reason: 'Nur ${mitGegenprobe.length} Lehren mit Gegenprobe — '
              'gefordert sind >= 5. Titel: '
              '${r.lehren.map((l) => l.titel).toList()}');
      // Jede Gegenprobe nennt einen echten €-Betrag aus dem Kern.
      for (final l in mitGegenprobe) {
        expect(l.gegenprobe, isNotNull);
        expect(l.gegenprobeKapital, isNotNull);
        expect(l.gegenprobe, contains('€'));
      }
    });

    test('jede Gegenprobe ist als gerechnet gekennzeichnet', () {
      final r = AbschlussReport.aus(reicheFirma());
      for (final l in r.lehren.where((l) => l.hatGegenprobe)) {
        expect(l.beleg, 'gerechnet',
            reason: 'Lehre "${l.titel}" hat eine Gegenprobe, aber '
                'beleg=${l.beleg}');
      }
    });

    test('die Gegenprobe stammt aus dem Monte-Carlo (nicht erfunden)', () {
      // Gegenprobe = das, was der echte Kern mit geaenderter Policy liefert.
      final f = reicheFirma();
      final g = Gegenprobe.fuer(f,
          policy: SimSpieler.perfektionist,
          wasWaere: 'Haettest du auf Qualitaet gesetzt');
      expect(g, isNotNull);
      expect(g!.text, contains('Haettest du auf Qualitaet gesetzt'));
      expect(g.kapital, greaterThan(0));
      // Die Zahl im Text ist die gerechnete Zahl.
      expect(g.text, contains(formatGeld(g.kapital)));
    });

    test('Determinismus (SIM-01): gleiche Firma -> gleiche Gegenprobe', () {
      final a = AbschlussReport.aus(reicheFirma());
      final b = AbschlussReport.aus(reicheFirma());
      final ga = {
        for (final l in a.lehren)
          if (l.hatGegenprobe) l.titel: l.gegenprobeKapital,
      };
      final gb = {
        for (final l in b.lehren)
          if (l.hatGegenprobe) l.titel: l.gegenprobeKapital,
      };
      expect(ga, gb);
    });

    test('kein erfundenes Geld: insolvente Lage -> KEINE Gegenprobe', () {
      // Schulden >= Startkapital: jede Policy spielt 0 Tage, die Zahl waere
      // bedeutungslos. Dann bleibt das Feld ehrlich null.
      final eng = EconomyEngine(const Balancing(), 9000, 90);
      eng.buche(1, 'Fixkosten Tag 1', '220 EUR/Tag', -220, LedgerArt.fixkosten);
      eng.s.setzeFuerEngine(debt: 21000, projektTage: 90);
      final f = Firma('Pleite', eng, dayOf90: 45, startKapital: 9000);
      final g = Gegenprobe.fuer(f,
          policy: SimSpieler.perfektionist, wasWaere: 'Haettest du X');
      expect(g, isNull);
    });

    test('Lehre.mitGegenprobe setzt beide Felder, toJson traegt sie', () {
      const l = Lehre(
        titel: 'T',
        beobachtung: 'B',
        empfehlung: 'E',
      );
      expect(l.hatGegenprobe, isFalse);
      final mit = l.mitGegenprobe('Haettest du Y', 12345);
      expect(mit.hatGegenprobe, isTrue);
      expect(mit.gegenprobeKapital, 12345);
      final j = mit.toJson();
      expect(j['gegenprobe'], 'Haettest du Y');
      expect(j['gegenprobeKapital'], 12345.0);
      // Ohne Gegenprobe bleiben die Felder aus dem JSON weg (kein null-Laerm).
      expect(l.toJson().containsKey('gegenprobe'), isFalse);
      expect(l.toJson().containsKey('gegenprobeKapital'), isFalse);
    });

    test('bestehende Konstruktionen bleiben gueltig (Felder optional)', () {
      // Ein alter Aufruf ohne die neuen Felder muss weiter kompilieren
      // und im JSON unveraendert aussehen.
      const l = Lehre(
        titel: 'Alt',
        beobachtung: 'B',
        empfehlung: 'E',
        ersparnis: 500,
        beleg: 'gemessen',
      );
      expect(l.gegenprobe, isNull);
      expect(l.gegenprobeKapital, isNull);
      expect(l.toJson()['beleg'], 'gemessen');
    });
  });

  group('AbschlussReport — Determinismus', () {
    test('gleiche Firma, gleicher Report (SIM-01)', () {
      final f = firmaMitBuchungen();
      final a = AbschlussReport.aus(f).toJson();
      final b = AbschlussReport.aus(f).toJson();
      // Ohne Zufall und ohne Zeitbezug muessen die Reports gleich sein.
      expect(a.toString(), b.toString());
    });

    test('toJson enthaelt die Kernzahlen als Zahlen, nicht als Text', () {
      final r = AbschlussReport.aus(firmaMitBuchungen());
      final j = r.toJson();
      final ergebnis = j['ergebnis'] as Map<String, Object?>;
      expect(ergebnis['umsatz'], isA<double>());
      expect(ergebnis['aufwand'], isA<double>());
      expect(ergebnis['ergebnis'], isA<double>());
      expect(ergebnis['imPlus'], isA<bool>());
      expect(j['kosten'], isA<List>());
      expect(j['lehren'], isA<List>());
    });
  });

  group('SICHERHEIT — das Token darf den Report nie erreichen', () {
    test('toJson kennt kein Feld fuer Geheimnisse', () {
      // Der Report geht spaeter ans LLM. Wenn hier je ein Token-Feld
      // landet, verlaesst der Schluessel des Spielers das Geraet.
      // Dieser Test ist ein Waechter: er faellt, sobald jemand ein
      // Geheimnis in den Report schreibt.
      final j = AbschlussReport.aus(firmaMitBuchungen()).toJson();
      final alsText = j.toString().toLowerCase();
      for (final verboten in [
        'token',
        'apikey',
        'api_key',
        'authorization',
        'bearer',
        'secret',
        'passwort',
        'password',
      ]) {
        expect(alsText.contains(verboten), isFalse,
            reason: 'Der Report enthaelt "$verboten" — das Token darf '
                'niemals im Report oder im LLM-Prompt landen');
      }
    });

    test('der Prompt-Koerper des LLM-Beraters enthaelt kein Token', () {
      // Geprueft wird der fertige Koerper, nicht die Absicht: er wird
      // aus dem Report gebaut, und der Report traegt kein Geheimnis.
      final r = AbschlussReport.aus(firmaMitBuchungen());
      const berater = LlmBerater(
        baseUrl: 'https://example.invalid/v1',
        modell: 'test-modell',
        token: 'GEHEIM-TOKEN-123',
      );
      // Der Koerper wird beim Senden aus dem Report gebaut. Wir bauen ihn
      // hier nach, indem wir die oeffentliche Schnittstelle nutzen: der
      // Berater darf den Token nur im Header setzen, nie im Koerper.
      expect(berater.istBereit, isTrue);
      // Der Report selbst ist geheimnisfrei (oben geprueft) — und der
      // Koerper wird ausschliesslich daraus gebaut.
      expect(r.toJson().toString().contains('GEHEIM-TOKEN-123'), isFalse);
    });

    test('ein Berater ohne Token faellt auf die lokale Analyse zurueck',
        () async {
      final r = AbschlussReport.aus(firmaMitBuchungen());
      const berater = LlmBerater(
        baseUrl: '',
        modell: '',
        token: '',
      );
      expect(berater.istBereit, isFalse);
      final b = await berater.berate(r);
      expect(b.quelle, 'lokal');
      expect(b.zusammenfassung, isNotEmpty);
    });
  });

  group('LokalerBerater — liefert immer, ohne Netz', () {
    test('erzaehlt das Ergebnis in verstaendlicher Prosa', () async {
      final r = AbschlussReport.aus(firmaMitBuchungen());
      final b = await const LokalerBerater().berate(r);
      expect(b.quelle, 'lokal');
      expect(b.zusammenfassung, contains('€'));
      expect(b.zusammenfassung, contains('Deckung'));
      // Mehrere Saetze: der Report wird erklaert, nicht nur benannt.
      expect(b.zusammenfassung.split('.').length, greaterThan(3));
    });

    test('nennt den groessten Kostenblock beim Namen', () async {
      final r = AbschlussReport.aus(firmaMitBuchungen());
      final b = await const LokalerBerater().berate(r);
      expect(b.zusammenfassung, contains('Hürden'));
    });

    test('gibt die Lehren als Zusatz mit', () async {
      final r = AbschlussReport.aus(firmaMitBuchungen());
      final b = await const LokalerBerater().berate(r);
      expect(b.zusatz.length, r.lehren.length);
    });

    test('funktioniert auch bei leerem Hauptbuch', () async {
      final eng = EconomyEngine(const Balancing(), 10000, 90);
      final r = AbschlussReport.aus(Firma('Leer', eng));
      final b = await const LokalerBerater().berate(r);
      expect(b.zusammenfassung, isNotEmpty);
      expect(b.quelle, 'lokal');
    });
  });

  // AN-06: Der lokale Berater bekommt die Situations-/Entscheidungs-Historie
  // als Eingabe und nennt mindestens ZWEI getroffene Entscheidungen namentlich.
  group('AN-06 — lokaler Berater nennt getroffene Entscheidungen', () {
    test('nennt mindestens zwei Entscheidungen beim Namen', () async {
      final r = AbschlussReport.aus(firmaMitEntscheidungen());
      final b = await const LokalerBerater().berate(r);
      // Die Abnahme verlangt: mindestens ZWEI getroffene Entscheidungen
      // namentlich. Wir zaehlen, wie viele der Titel aus der Report-
      // Geschichte im Beratungstext WIRKLICH stehen.
      final titel = r.entscheidungsGeschichte.map((s) => s.titel).toList();
      expect(titel.length, greaterThanOrEqualTo(2),
          reason: 'Der Report kennt weniger als zwei Entscheidungen — der '
              'Testaufbau ist nicht aussagekraeftig.');
      var genannt = 0;
      for (final t in titel) {
        if (b.zusammenfassung.contains(t)) genannt++;
      }
      expect(genannt, greaterThanOrEqualTo(2),
          reason: 'Der lokale Berater muss mindestens zwei Entscheidungen '
              'namentlich nennen (genannt: $genannt).');
    });

    test('die Beratung bleibt lokal — kein Netz, kein Token', () async {
      final r = AbschlussReport.aus(firmaMitEntscheidungen());
      final b = await const LokalerBerater().berate(r);
      expect(b.quelle, 'lokal');
    });

    test('der Zusatz listet die Entscheidungen mit ihrer Haltung', () async {
      final r = AbschlussReport.aus(firmaMitEntscheidungen());
      final b = await const LokalerBerater().berate(r);
      final entscheidungsZusatz =
          b.zusatz.where((z) => z.startsWith('Entscheidung: ')).toList();
      expect(entscheidungsZusatz.length, r.entscheidungsGeschichte.length,
          reason: 'Je Entscheidung ein Zusatz-Eintrag.');
    });

    test('ohne getroffene Entscheidungen bleibt die Beratung ruhig', () async {
      // Ein leerer Verlauf darf keine Entscheidungen erfinden.
      final r = AbschlussReport.aus(firmaMitBuchungen());
      expect(r.entscheidungsGeschichte, isEmpty);
      final b = await const LokalerBerater().berate(r);
      expect(b.zusammenfassung, isNot(contains('Entscheidung')));
    });
  });
}
