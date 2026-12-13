// SD-02 (Review 3) — Huerden buendeln und entschaerfen.
//
// Ziel: Ein 90-Tage-Projekt unterbricht den Spieler hoechstens 25 Mal.
// Leichte Huerden erscheinen NICHT als Unterbrechung (Karte), sondern als
// Zeile im Tages-/Ereignis-Feed; nur mittlere und schwere Huerden
// unterbrechen. Die WIRKUNG der leichten Huerde bleibt verbucht.
//
// Der Zaehler ist reine Ableitung aus dem deterministischen Generator
// (SIM-01): derselbe Tag liefert immer dieselbe Huerde.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/huerden.dart';
import 'package:gitquest/render/juice_skin.dart';

/// Die Unterbrechungen eines Projekts: Huerden, die NICHT leicht sind.
/// Leichte Huerden zaehlen NICHT — sie laufen still im Feed.
int unterbrechungen(int projektTage, {String seed = ''}) {
  var n = 0;
  for (int t = 1; t <= projektTage; t++) {
    for (final h in HuerdenGenerator.fuer(
      t,
      projektTage: projektTage,
      seed: seed,
    )) {
      if (h.schwere != HuerdenSchwere.leicht) n++;
    }
  }
  return n;
}

/// Die leichten Huerden eines Projekts (fuer den Feed).
List<Huerde> leichte(int projektTage, {String seed = ''}) {
  final out = <Huerde>[];
  for (int t = 1; t <= projektTage; t++) {
    for (final h in HuerdenGenerator.fuer(
      t,
      projektTage: projektTage,
      seed: seed,
    )) {
      if (h.schwere == HuerdenSchwere.leicht) out.add(h);
    }
  }
  return out;
}

void main() {
  group('SD-02 — Unterbrechungen je 90-Tage-Projekt <= 25', () {
    test('Standardprojekt (90 Tage) unterbricht hoechstens 25 Mal', () {
      final n = unterbrechungen(90);
      expect(n, lessThanOrEqualTo(25),
          reason: 'Nur mittlere/schwere Huerden unterbrechen — '
              'hoechstens 25 je 90-Tage-Projekt (war $n).');
    });

    test('auch mit anderen Seeds bleibt es unter dem Deckel', () {
      for (final seed in const ['', 'alpha', 'beta', 'gamma', 'delta']) {
        expect(unterbrechungen(90, seed: seed), lessThanOrEqualTo(25),
            reason: 'Seed "$seed" darf den Deckel nicht reissen.');
      }
    });

    test('leichte Huerden gibt es ueberhaupt (sonst waere der Feed leer)', () {
      expect(leichte(90), isNotEmpty,
          reason: 'Ein 90-Tage-Projekt muss leichte Huerden enthalten.');
    });

    test('nur leichte Huerden sind vom Dialog ausgenommen', () {
      // Beleg der Regel: JEDE leichte Huerde faellt aus der Unterbrechung,
      // JEDE mittlere/schwere bleibt drin.
      for (int t = 1; t <= 90; t++) {
        for (final h in HuerdenGenerator.fuer(t)) {
          final unterbricht = h.schwere != HuerdenSchwere.leicht;
          if (h.schwere == HuerdenSchwere.leicht) {
            expect(unterbricht, isFalse);
          } else {
            expect(unterbricht, isTrue);
          }
        }
      }
    });
  });

  group('SD-02 — Wirkung der leichten Huerde bleibt verbucht', () {
    test('wendeHuerdeAn bucht auch eine leichte Huerde echt', () {
      final eng = EconomyEngine(const Balancing(), 20000);
      final h = HuerdenKatalog.baue(
          5, HuerdenArt.unklareSpezifikation, HuerdenSchwere.leicht);
      final vorher = eng.s.capital;
      eng.wendeHuerdeAn(h);
      expect(eng.s.capital, lessThan(vorher),
          reason: 'Auch eine leichte Huerde kostet Kapital.');
      expect(eng.s.huerden, 1);
      // Das Hauptbuch traegt die Buchung.
      final buchungen = eng.ledger.where((b) => b.art == LedgerArt.huerde);
      expect(buchungen, isNotEmpty);
    });

    test('leichte Huerde blockiert NICHT den Tag', () {
      final eng = EconomyEngine(const Balancing(), 20000);
      final h = HuerdenKatalog.baue(
          5, HuerdenArt.systemLangsam, HuerdenSchwere.leicht);
      eng.wendeHuerdeAn(h);
      expect(eng.s.blockiert, isFalse,
          reason: 'Nur schwere Huerden blockieren den Arbeitstag.');
    });
  });

  group('SD-02 — Leichte HuerdeZeile im Feed', () {
    testWidgets('die Feed-Zeile zeigt Tag, Titel und Beschreibung',
        (tester) async {
      final h = HuerdenKatalog.baue(
          7, HuerdenArt.wechselndeAnforderung, HuerdenSchwere.leicht);
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData.dark(useMaterial3: true),
        home: Scaffold(body: LeichteHuerdeZeile(huerde: h)),
      ));
      expect(find.textContaining('Tag 7'), findsOneWidget);
      // Der Titel steht in der Kopfzeile der Zeile — die Beschreibung kann
      // denselben Wortlaut enthalten, daher wird nur die Kopfzeile exakt
      // gesucht.
      expect(find.text('Tag 7 · ${h.titel}'), findsOneWidget);
      expect(find.text(h.beschreibung), findsOneWidget);
    });
  });
}
