// DAR-03 (Review 5): Der Geldfluss als BILD — sichtbar und lesbar.
//
// Die Abnahme verlangt, dass der Kapitalfluss nicht nur als Zahlenblock
// dasteht, sondern als BILD: was hereinkommt, was hinausgeht, was unter dem
// Strich bleibt. Dieser Test prueft die Grafik (Keys + Texte) und den Einbau
// in die Firmenakte.
//
// Kein Golden: geprueft wird Verhalten, nicht Pixel.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/finanz_cockpit.dart';
import 'package:gitquest/core/firmenakte.dart';
import 'package:gitquest/core/geldfluss.dart';
import 'package:gitquest/render/firmenakte_sicht.dart';
import 'package:gitquest/render/geldfluss_bild.dart';

/// Ein Balancing ohne laufende Kosten — nur die gepruefte Buchung zaehlt.
const b = Balancing(tagesFixkosten: 0, mieteProTag: 0);

Widget _huelle(Widget kind) => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: Scaffold(body: SingleChildScrollView(child: kind)),
    );

EconomyEngine _mitFluss() {
  final eng = EconomyEngine(b, 20000, 90);
  eng.apply(const SimEvent(1, EventType.featureMerged, 'F', 3)); // Zufluss
  eng.buche(2, 'Miete', 'Miete', -300, LedgerArt.miete); // Abfluss
  return eng;
}

void main() {
  group('DAR-03 — das Geldfluss-Bild', () {
    testWidgets('zeigt Zufluss, Abfluss, Saldo und Kasse', (tester) async {
      final eng = _mitFluss();
      final fluss = Geldfluss.aus(Firmenakte.aus(
        buchungen: eng.ledger,
        kasse: eng.s.capital,
        ergebnis: eng.s.ergebnisAus(eng.ledger),
        startKapital: 20000,
      ));

      await tester.pumpWidget(_huelle(GeldflussBild(fluss: fluss)));

      expect(find.byKey(const Key('geldfluss-bild')), findsOneWidget);
      expect(find.byKey(const Key('geldfluss-grafik')), findsOneWidget);
      expect(find.byKey(const Key('geldfluss-saldo')), findsOneWidget);
      expect(find.byKey(const Key('geldfluss-kasse')), findsOneWidget);

      // Beide Seiten tragen ihre Gruppen als Text (ohne Lesen der Farbe).
      expect(find.textContaining('Merges'), findsWidgets);
      expect(find.textContaining('Miete'), findsWidgets);
      expect(find.text('Zuflüsse'), findsOneWidget);
      expect(find.text('Abflüsse'), findsOneWidget);
      // Der Ueberschuss ist ohne Text erkennbar (Material-Icon-Pfeil) — hier ist er da.
      expect(find.textContaining('Saldo '), findsOneWidget);
      expect(find.byIcon(Icons.arrow_upward), findsOneWidget);
    });

    testWidgets('ohne Fluss zeigt es den ehrlichen Leerzustand',
        (tester) async {
      final eng = EconomyEngine(b, 20000, 90);
      final fluss = Geldfluss.aus(Firmenakte.aus(
        buchungen: eng.ledger,
        kasse: eng.s.capital,
        ergebnis: eng.s.ergebnisAus(eng.ledger),
        startKapital: 20000,
      ));

      await tester.pumpWidget(_huelle(GeldflussBild(fluss: fluss)));

      expect(find.byKey(const Key('geldfluss-leer')), findsOneWidget);
      expect(find.byKey(const Key('geldfluss-grafik')), findsNothing);
    });

    testWidgets('die Firmenakte zeigt das Bild (DAR-01/DAR-02 bleiben)',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final eng = _mitFluss();
      final akte = Firmenakte.aus(
        buchungen: eng.ledger,
        kasse: eng.s.capital,
        ergebnis: eng.s.ergebnisAus(eng.ledger),
        startKapital: 20000,
      );
      final cockpit = FinanzCockpit.aus(
        buchungen: eng.ledger,
        kasse: eng.s.capital,
        tag: 2,
      );

      await tester.pumpWidget(MaterialApp(
        theme: ThemeData.dark(useMaterial3: true),
        home: Scaffold(
            body: FirmenakteSicht(akte: akte, cockpit: cockpit, tage: 2)),
      ));

      expect(find.byKey(const Key('firmenakte-sicht')), findsOneWidget);
      expect(find.byKey(const Key('geldfluss-bild')), findsOneWidget);
      // Der Zahlenblock bleibt daneben stehen (kein Ersatz, eine Ergaenzung).
      expect(find.byKey(const Key('firmenakte-kapitalfluss')), findsOneWidget);
    });
  });
}
