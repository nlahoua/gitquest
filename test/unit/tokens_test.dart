// Tests fuer die Design-Tokens (AAA-VIS-01..06, AAA-MOT-01) und den
// Schalter "Bewegung reduzieren" (AAA-QA-01).
//
// WARUM DIESE TESTS SO AUSSEHEN
//   Die Tokens sind Zahlen und Farben — kein Verhalten. Ein Test kann sie
//   aber gegen ihre EIGENE Regel pruefen: das 4-dp-Raster muss monoton sein,
//   es muss genau fuenf Tiefen-/Bewegungs-Ebenen geben, und die Textfarbe
//   auf der Flaechenfarbe muss den WCAG-Kontrast erreichen. Damit faellt
//   auf, wenn ein spaeterer Wert die Leiter bricht oder den Kontrast
//   unterschreitet — statt dass es erst im UI auffaellt.
//
//   Fuer "Bewegung reduzieren" pruefen wir die reine Funktion [bewegungDauer]:
//   AN kappt auf <= 150 ms, AUS laesst die Dauer unveraendert. Kein Widget,
//   keine Plattform — die Mathematik ist der Beweis.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/barrierefreiheit.dart';
import 'package:gitquest/render/marke.dart';
import 'package:gitquest/ui/tokens/tokens.dart';

/// Relative Luminanz nach WCAG 2.x.
///
/// WARUM ECHT GERECHNET: Der Kontrast ist die einzige harte Zusage der
/// Farbtokens. Eine Behauptung "lesbar" ohne Rechnung waere wertlos — hier
/// steht die WCAG-Formel (sRGB -> linear -> 0.2126R+0.7152G+0.0722B).
double _luminanz(Color c) {
  double kanal(double s) =>
      s <= 0.03928 ? s / 12.92 : math.pow((s + 0.055) / 1.055, 2.4).toDouble();

  final r = kanal(c.r);
  final g = kanal(c.g);
  final b = kanal(c.b);
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

/// Kontrastverhaeltnis zweier Farben nach WCAG 2.x.
double _kontrast(Color a, Color b) {
  final la = _luminanz(a);
  final lb = _luminanz(b);
  final hell = la > lb ? la : lb;
  final dunkel = la > lb ? lb : la;
  return (hell + 0.05) / (dunkel + 0.05);
}

/// Der Marken-Akzent, damit der Test die Herkunft pruefen kann.
const Color markeAkzent = Marke.blau;

void main() {
  group('Abstaende — 4-dp-Raster', () {
    test('jede Stufe ist ein Vielfaches von 4 (das Raster)', () {
      for (final a in Abstaende.alle) {
        expect(a % 4, 0, reason: 'Abstand $a liegt nicht auf dem 4-dp-Raster.');
      }
    });

    test('die Leiter ist monoton steigend', () {
      for (var i = 1; i < Abstaende.alle.length; i++) {
        expect(Abstaende.alle[i], greaterThan(Abstaende.alle[i - 1]),
            reason: 'Die Stufen muessen streng wachsen — sonst ist die '
                'Hierarchie mehrdeutig.');
      }
    });

    test('sieben Stufen von 4 bis 48', () {
      expect(Abstaende.alle.length, 7);
      expect(Abstaende.alle.first, 4);
      expect(Abstaende.alle.last, 48);
    });
  });

  group('Tiefe — fuenf Ebenen', () {
    test('genau fuenf Ebenen', () {
      expect(Tiefe.ebenen.length, 5);
    });

    test('der Schatten waechst von hinten nach vorn (blur monoton)', () {
      // Hintergrund hat blur 0; jede hoehere Ebene darf nicht kleiner werden.
      for (var i = 1; i < Tiefe.ebenen.length; i++) {
        expect(Tiefe.ebenen[i].schatten.blurRadius,
            greaterThanOrEqualTo(Tiefe.ebenen[i - 1].schatten.blurRadius),
            reason: 'Eine hoehere Ebene muss mindestens so weich schweben '
                'wie die darunter.');
      }
    });

    test('der Hintergrund wirft keinen sichtbaren Schatten', () {
      expect(Tiefe.hintergrund.schatten.blurRadius, 0);
      expect(Tiefe.hintergrund.schatten.color.a, 0);
    });
  });

  group('Bewegung — fuenf Dauern, vier Kurven', () {
    test('genau fuenf Dauern', () {
      expect(BewegungsDauer.alle.length, 5);
    });

    test('die Dauern steigen streng', () {
      for (var i = 1; i < BewegungsDauer.alle.length; i++) {
        expect(BewegungsDauer.alle[i], greaterThan(BewegungsDauer.alle[i - 1]));
      }
    });

    test('die Spanne reicht von 90 ms bis 800 ms', () {
      expect(BewegungsDauer.alle.first.inMilliseconds, 90);
      expect(BewegungsDauer.alle.last.inMilliseconds, 800);
    });

    test('genau vier Kurven', () {
      expect(BewegungsKurve.alle.length, 4);
    });
  });

  group('Radien — Konzeptwerte', () {
    test('6/12/20/voll sind enthalten', () {
      expect(Radien.konzept, contains(6));
      expect(Radien.konzept, contains(12));
      expect(Radien.konzept, contains(20));
      expect(Radien.konzept, contains(Radien.voll));
    });

    test('die Bestands-Rollen 8 und 10 stehen bereit', () {
      expect(Radien.klein, 8);
      expect(Radien.mittel, 10);
    });
  });

  group('Farben — Rollen und Kontrast', () {
    test('Akzent, Erfolg, Warnung, Gefahr sind vier verschiedene Farben', () {
      final vier = {
        Farben.akzent,
        Farben.erfolg,
        Farben.warnung,
        Farben.gefahr,
      };
      expect(vier.length, 4,
          reason: 'Vier Semantik-Rollen duerfen nicht denselben Ton tragen — '
              'sonst ist "Gefahr" nicht von "Warnung" zu unterscheiden.');
    });

    test('die Markenfarben kommen unveraendert aus marke.dart', () {
      // Der Akzent MUSS der Marken-Akzent sein — keine erfundene Kopie.
      expect(Farben.akzent, markeAkzent);
    });

    test('Primaertext auf Flaeche 1 erreicht WCAG AA (>= 4,5:1)', () {
      final v = _kontrast(Farben.textPrimaer, Farben.flaeche1);
      expect(v, greaterThanOrEqualTo(4.5),
          reason: 'Weisser Text auf der Kartenflaeche muss lesbar sein '
              '(Kontrast war $v).');
    });

    test('Primaertext auf Flaeche 0 erreicht WCAG AA (>= 4,5:1)', () {
      final v = _kontrast(Farben.textPrimaer, Farben.flaeche0);
      expect(v, greaterThanOrEqualTo(4.5),
          reason: 'Weisser Text auf dem Hintergrund muss lesbar sein '
              '(Kontrast war $v).');
    });

    test('die Kontrastformel rechnet wirklich (Gegenprobe)', () {
      // Schwarz auf Weiss ist der kanonische Wert 21:1 — rechnet die Formel
      // falsch, faellt es hier auf, nicht erst bei einem knappen Grenzwert.
      final v = _kontrast(Colors.black, Colors.white);
      expect(v, closeTo(21.0, 0.01));
    });
  });

  group('Bewegung reduzieren (AAA-QA-01)', () {
    test('Standard ist AUS — bestehendes Verhalten bleibt', () {
      expect(bewegungReduzieren.value, isFalse);
    });

    test('AN kappt eine lange Dauer auf hoechstens 150 ms', () {
      final gekappt = bewegungDauer(
        const Duration(milliseconds: 800),
        reduziert: true,
      );
      expect(gekappt, lessThanOrEqualTo(maxBewegungReduziert));
      expect(gekappt.inMilliseconds, 150);
    });

    test('AN laesst eine ohnehin kurze Dauer unveraendert', () {
      final kurz = bewegungDauer(
        const Duration(milliseconds: 90),
        reduziert: true,
      );
      expect(kurz.inMilliseconds, 90);
    });

    test('AUS laesst die Dauer bitgleich unveraendert', () {
      const lang = Duration(milliseconds: 800);
      expect(bewegungDauer(lang, reduziert: false), lang);
    });

    test('der globale Schalter steuert die Kappung', () {
      bewegungReduzieren.value = true;
      expect(
          bewegungDauer(const Duration(milliseconds: 800)).inMilliseconds, 150);
      bewegungReduzieren.value = false;
      expect(
          bewegungDauer(const Duration(milliseconds: 800)).inMilliseconds, 800);
    });
  });
}
