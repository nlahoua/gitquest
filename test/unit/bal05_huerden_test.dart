// BAL-05: Ereignisse wiederholen sich nicht im Takt — Unit-Tests.
//
// Anforderungen:
// 1. Mindestens 3 Textvarianten je Hürden-Art.
// 2. Leichte Hürden haben eine Abklingzeit von mindestens 10 Tagen je Art über 90 Tage.
// 3. Eine Hürde, die der Spieler schon kennt, erscheint verkürzt („Wieder ... – −0,5 Tage“).

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/huerden.dart';

void main() {
  group('BAL-05 — Hürden-Abklingzeit & Textvarianten', () {
    test('jede Hürden-Art besitzt mindestens 3 Textvarianten', () {
      for (final art in HuerdenArt.values) {
        final varianten = HuerdenKatalog.texte(art);
        expect(
          varianten.length,
          greaterThanOrEqualTo(3),
          reason: 'HürdenArt ${art.name} hat weniger als 3 Textvarianten',
        );

        // Alle Varianten müssen eindeutige Titel besitzen
        final titel = varianten.map((v) => v.titel).toSet();
        expect(titel.length, varianten.length,
            reason: 'HürdenArt ${art.name} enthält doppelte Titel');
      }
    });

    test(
        'über 90 Tage tritt keine leichte Hürde gleicher Art im Abstand unter 10 Tagen auf',
        () {
      final seeds = ['', 'seed1', 'test42', 'partie-alpha', 'random-99'];

      for (final seed in seeds) {
        final letzteTageLeicht = <HuerdenArt, int>{};

        for (var tag = 1; tag <= 90; tag++) {
          final huerden = HuerdenGenerator.fuer(
            tag,
            projektTage: 90,
            geplanteTage: 90,
            seed: seed,
          );

          for (final h in huerden) {
            if (h.schwere == HuerdenSchwere.leicht) {
              if (letzteTageLeicht.containsKey(h.art)) {
                final abstand = tag - letzteTageLeicht[h.art]!;
                expect(
                  abstand,
                  greaterThanOrEqualTo(10),
                  reason:
                      'Seed "$seed": Leichte Hürde ${h.art.name} an Tag $tag '
                      'erschien bereits an Tag ${letzteTageLeicht[h.art]} (Abstand: $abstand < 10 Tage)',
                );
              }
              letzteTageLeicht[h.art] = tag;
            }
          }
        }
      }
    });

    test(
        'bereits bekannte Hürden erscheinen verkürzt mit "Wieder ... – −0,5 Tage"',
        () {
      final vorkommenZaehler = <HuerdenArt, int>{};

      for (var tag = 1; tag <= 90; tag++) {
        final huerden =
            HuerdenGenerator.fuer(tag, projektTage: 90, geplanteTage: 90);
        for (final h in huerden) {
          final altVorkommen = vorkommenZaehler[h.art] ?? 0;
          vorkommenZaehler[h.art] = altVorkommen + 1;

          if (altVorkommen > 0) {
            expect(
              h.titel,
              startsWith('Wieder: '),
              reason:
                  'Hürde ${h.art.name} an Tag $tag (Vorkommen ${altVorkommen + 1}) muss mit "Wieder: " beginnen',
            );
            expect(
              h.titel,
              contains('−0,5 Tage'),
              reason:
                  'Verkürzte Hürde ${h.art.name} muss Verzugshinweis "−0,5 Tage" enthalten',
            );
          }
        }
      }
    });
  });
}
