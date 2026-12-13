// UI-10 — Heller Modus und Systemschrift.
//
// WAS HIER FESTGEHALTEN WIRD — und warum:
//   1. Es gibt einen HELLEN und einen DUNKLEN Marken-Theme (System folgt).
//   2. Die Marken-AKZENTE bleiben in beiden Themes erhalten (die Marke
//      wird nicht zerstoert).
//   3. Die Systemschrift folgt der Systemeinstellung BIS 130 % — darueber
//      wird gedeckelt, darunter unveraendert.
//
// Reiner Flutter-Unit-Test, keine Netz-/Geraeteabhaengigkeit.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/render/marke.dart';
import 'package:gitquest/render/theme.dart';

void main() {
  group('UI-10 — die beiden Marken-Themes', () {
    test('es gibt ein helles und ein dunkles Theme', () {
      final hell = markenThemeHell();
      final dunkel = markenThemeDunkel();
      expect(hell.brightness, Brightness.light);
      expect(dunkel.brightness, Brightness.dark);
      // Der helle Modus ist WIRKLICH hell (nicht nur ein Label).
      expect(hell.scaffoldBackgroundColor, Marke.hintergrundHell);
      expect(dunkel.scaffoldBackgroundColor, Marke.hintergrund);
    });

    test('die Marken-Akzente bleiben in beiden Themes erhalten', () {
      // Der helle Modus darf die Marke nicht in Standard-Toene umfaerben.
      final hell = markenThemeHell();
      expect(hell.colorScheme.primary, Marke.blau);
      expect(hell.colorScheme.secondary, Marke.gruen);
    });

    test('heller und dunkler Hintergrund sind verschieden', () {
      expect(Marke.hintergrundHell, isNot(Marke.hintergrund));
      // Hell liegt heller als der dunkle Grund (Helligkeit vergleichen).
      expect(Marke.hintergrundHell.computeLuminance(),
          greaterThan(Marke.hintergrund.computeLuminance()));
    });
  });

  group('UI-10 — Systemschrift bis 130 %', () {
    test('unter dem Deckel bleibt die Skalierung unveraendert', () {
      // System z. B. 1.0 oder 1.2 — wird durchgereicht.
      expect(gedeckelteTextskala(const TextScaler.linear(1.0)).scale(10), 10);
      expect(gedeckelteTextskala(const TextScaler.linear(1.2)).scale(10), 12);
    });

    test('exakt 130 % ist erlaubt', () {
      expect(gedeckelteTextskala(const TextScaler.linear(1.3)).scale(10), 13);
    });

    test('ueber 130 % wird auf den Deckel begrenzt', () {
      final gross = gedeckelteTextskala(const TextScaler.linear(2.0));
      expect(gross.scale(10), closeTo(13.0, 1e-9));
      // Auch ein sehr grosser Faktor bleibt am Deckel stehen.
      expect(gedeckelteTextskala(const TextScaler.linear(5.0)).scale(100),
          closeTo(130.0, 1e-9));
    });

    test('auch eine kleinere Systemschrift (0.8) bleibt erhalten', () {
      // Wir deckeln nur NACH OBEN — nach unten gibt es keine Grenze.
      expect(gedeckelteTextskala(const TextScaler.linear(0.8)).scale(10), 8);
    });

    test('der Deckel ist 1.3', () {
      expect(maxTextskala, 1.3);
    });
  });
}
