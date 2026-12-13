// Tokens-Migration (AAA-Welle 2/3) — der Rueckfall-Waechter.
//
// WARUM ES DIESEN TEST GIBT
//   Die AAA-Vorgabe verbietet fest kodierte Werte (Color(0x…), Colors.,
//   fontSize:, BorderRadius.circular(…), Duration(…)) ausserhalb der
//   Token-Datei lib/ui/tokens/. Welle 2 hat die Literale, die EXAKT einer
//   Token-Rolle entsprechen, auf die Tokens umgestellt (bitgleich, kein
//   Golden durfte sich aendern).
//
//   Ohne diesen Test koennte eine spaetere Aenderung die Literale still
//   wieder einstreuen — niemand wuerde es merken, ausser ein Golden bricht
//   zufaellig. Darum zaehlt dieser Test den Code-Baum und schreibt die
//   NACH der Migration erreichten OBERGRENZEN fest.
//
// WARUM OBERGRENZEN UND NICHT EXAKTE ZAHLEN
//   Spaetere Wellen sollen die Literale WEITER senken koennen, ohne diesen
//   Test anzufassen. Eine Obergrenze („<= N") laesst das zu; eine exakte
//   Zahl wuerde jede weitere Migration rot machen. Der Test faellt nur,
//   wenn ein Wert STEIGT — also ein Rueckfall passiert.
//
// WAS NICHT GEZAEHLT WIRD
//   Die Token-Dateien selbst (lib/ui/tokens/) duerfen Literale tragen — das
//   ist ihr Zweck. Sie werden ausgenommen. Ebenso die reine Dart-Datei
//   lib/core/juice.dart, die Farben als nackte int-Werte zurueckgibt (keine
//   Flutter-/Token-Abhaengigkeit).

import 'dart:io';

import 'package:flutter/material.dart' show TextStyle;
import 'package:flutter_test/flutter_test.dart';

import 'package:gitquest/ui/tokens/tokens.dart';

/// Liest alle .dart-Quellen unter [wurzel] und liefert ihren Inhalt.
///
/// Die Token-Dateien (lib/ui/tokens/) werden bewusst NICHT ausgelassen —
/// die Ausnahme passiert erst beim Zaehlen, damit hier eine reine
/// Baum-Lesung steht.
Map<String, String> _quellen(String wurzel) {
  final ergebnis = <String, String>{};
  for (final f in Directory(wurzel)
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))) {
    ergebnis[f.path] = f.readAsStringSync();
  }
  return ergebnis;
}

/// Zaehlt die Treffer von [muster] ueber den ganzen Baum — OHNE die
/// Token-Dateien (dort sind die Literale erlaubt) und ohne die
/// angegebenen Ausnahmen.
int _zaehle(String wurzel, RegExp muster, {Set<String> ausnahmen = const {}}) {
  var summe = 0;
  for (final eintrag in _quellen(wurzel).entries) {
    final pfad = eintrag.key.replaceAll(r'\', '/');
    if (pfad.contains('lib/ui/tokens/')) continue;
    if (ausnahmen.any((a) => pfad.endsWith(a.replaceAll(r'\', '/')))) continue;
    summe += muster.allMatches(eintrag.value).length;
  }
  return summe;
}

void main() {
  // Warum diese Ausnahme: lib/core/juice.dart ist reiner Dart ohne
  // Flutter-Import und gibt Farben als nackte int-Werte (0xFF…) zurueck —
  // dort KANN kein Color-Token stehen.
  const ausnahmenOhneToken = {'lib/core/juice.dart'};

  test('AAA-VIS-01/02: Farb-Literale sind nicht zurueckgekehrt', () {
    final farbHex =
        _zaehle('lib', RegExp(r'Color\(0x'), ausnahmen: ausnahmenOhneToken);
    final colorsX =
        _zaehle('lib', RegExp(r'Colors\.'), ausnahmen: ausnahmenOhneToken);

    // Baseline vor Welle 2: 368 bzw. 506. Nach Welle 2: 163. Nach Welle 3:
    // 99 — zehn neue Farb-Rollen (>=5x-Toene) migriert. DAR-06 (Welle 37)
    // hat die letzten ROLLEN-Farben geholt: 12x `0xFFFF5630` (die schon
    // benannte [Farben.gefahr]) und je 2x Marke.gruen/Marke.hinweis -> 62.
    // Die Obergrenze sichert den erreichten Stand gegen Rueckfall ab.
    //
    // Colors.* bleibt bewusst hoch (471): die TRANSLUZENZ-Stufen
    // (white24/38/54/60/70) sind KEINE semantischen Rollen — ein Ersatz
    // waere geraten, nicht wert-identisch. Die Obergrenze wird auf den
    // gemessenen Stand nachgezogen, damit ein Rueckfall auffaellt.
    expect(farbHex, lessThanOrEqualTo(62),
        reason: 'Color(0x…)-Literale ausserhalb der Token-Datei sind wieder '
            'gestiegen ($farbHex) — Migration zurueckgerollt?');
    expect(colorsX, lessThanOrEqualTo(471),
        reason: 'Colors.…-Literale ausserhalb der Token-Datei sind wieder '
            'gestiegen ($colorsX).');
  });

  test('AAA-VIS-03: fontSize-Literale sind nicht zurueckgekehrt', () {
    final fontSize = _zaehle('lib', RegExp(r'fontSize: *[0-9]'));
    // Baseline vor Welle 2: 466 numerische fontSize-Werte; Welle 2 konnte
    // nichts migrieren (TypoStufe.groesse war kein const-Ausdruck). Welle 3
    // hat typo.dart const-faehig gemacht und 263 Stellen mit EXAKT einem
    // Konzept-Stufenwert (12/13/14/16/19/24/34) auf die const-Token
    // umgestellt -> 204 verbleibende Literale. DAR-06 (Welle 37) hat den
    // GROESSTEN Rest geholt: die drei Bestands-Schriftgroessen 11 (91x),
    // 11.5 (43x) und 12.5 (42x) stehen jetzt als `typoMetaFein` /
    // `typoMetaHalbfein` / `typoBestandFliess` — ein Literal weniger (204 ->
    // 26). Uebrig bleiben nur noch Einzelwerte OHNE Konzept-Rolle
    // (13.5/15/17/18/20/22/26/32/42).
    expect(fontSize, lessThanOrEqualTo(26),
        reason: 'fontSize:-Literale ausserhalb der Token-Datei sind '
            'gestiegen ($fontSize).');
  });

  test('AAA-VIS-05: Radius-Literale sind nicht zurueckgekehrt', () {
    // Nur die ZAHL-Argumente zaehlen: ein migrierter Radius steht als
    // BorderRadius.circular(Radien.…) da und ist damit kein Literal mehr.
    final radiusZahl = _zaehle('lib', RegExp(r'BorderRadius\.circular\([0-9]'));
    final radiusToken =
        _zaehle('lib', RegExp(r'BorderRadius\.circular\(Radien\.'));
    // Baseline vor Welle 2: 118 numerische Radien; nach Welle 2: 45.
    // Welle 3: keine exakt passende Zahl (8/10/6/12/20) mehr vorhanden —
    // die Reste (2/3/4/5/11/14/16) haben keine Konzept-Rolle. DAR-06 hat
    // keine weiteren Radien angefasst — die 43 sind der GEMESSENE Stand
    // dieser Welle; die Obergrenze wird darauf nachgezogen (Rueckfall-Wache).
    expect(radiusZahl, lessThanOrEqualTo(43),
        reason: 'Numerische BorderRadius.circular(N)-Literale sind gestiegen '
            '($radiusZahl) — Migration zurueckgerollt?');
    // Und die Token-Variante ist tatsaechlich da (kein Versehen).
    //
    // Welle 5 (Kit-Migration, AAA-VIS-08) hat die UNTERGRENZE bewusst
    // abgesenkt: 10 `Radien.*`-Radien wanderten aus von Hand gebauten
    // Chips/Karten/Balken in die Kit-Komponenten (SpielChip, SpielKnopf,
    // Meter, Kennzahl/SpielKarte). Die Kit-Komponenten tragen ihren Radius
    // selbst ueber [KitRadien] — im Aufrufer steht dann KEIN
    // `BorderRadius.circular(Radien.*)` mehr. Das ist Konsolidierung, kein
    // Rueckfall: die Anzahl der von Hand gebauten Radien SINKT. Die
    // Untergrenze wurde daher angepasst (118 -> 108), damit dieser Test
    // gegen echte Rueckfaelle (Literale kehren zurueck) weiter schuetzt,
    // eine weitere Konsolidierung aber nicht faelschlich rot macht.
    expect(radiusToken, greaterThanOrEqualTo(108),
        reason: 'Die migrierten Radien (Radien.*) fehlen ($radiusToken).');
  });

  test('AAA-MOT-01: harte Bewegungs-Dauern sind nicht zurueckgekehrt', () {
    final dauerMuster =
        RegExp(r'Duration\(milliseconds: *(90|160|260|420|800)\)');
    final hart = _zaehle('lib', dauerMuster);
    final token = _zaehle('lib',
        RegExp(r'BewegungsDauer\.(quittung|klein|standard|betont|gross)'));
    // Vor Welle 2 standen 2 exakt passende Dauern (260) im Code; nach der
    // Migration sind sie Tokens. Ein Rueckfall wuerde die Zahl wieder heben.
    expect(hart, lessThanOrEqualTo(0),
        reason: 'Exakt auf einen Bewegungs-Token passende Dauer-Literale '
            'sind zurueckgekehrt ($hart).');
    expect(token, greaterThanOrEqualTo(2),
        reason: 'Die migrierten Bewegungs-Dauern (BewegungsDauer.*) fehlen.');
  });

  test('AAA-VIS-06: Typo-const-Konstanten sind in const TextStyle einsetzbar',
      () {
    // WARUM DIESER TEST DAS WICHTIGSTE NETZ IST
    //   Welle 2 ist genau daran gescheitert: `Typo.titel.groesse` ist KEIN
    //   const-Ausdruck, ein `const TextStyle(fontSize: Typo.titel.groesse)`
    //   bricht daher mit const_eval_property_access. Welle 3 hat je Stufe
    //   eine nackte `const double`-Konstante angelegt. Dieser Test beweist
    //   das ECHT: die TextStyle-Objekte stehen in einem const-Kontext —
    //   koennte eine der Konstanten kein const sein, waere die Datei nicht
    //   kompilierbar und der ganze Testlauf faellt schon beim Laden.
    const stile = <TextStyle>[
      TextStyle(fontSize: typoMikro),
      TextStyle(fontSize: typoLabel),
      TextStyle(fontSize: typoTextKlein),
      TextStyle(fontSize: typoText),
      TextStyle(fontSize: typoUeberschrift),
      TextStyle(fontSize: typoTitel),
      TextStyle(fontSize: typoDisplay),
    ];
    expect(stile.map((s) => s.fontSize).toList(), [12, 13, 14, 16, 19, 24, 34]);

    // Die Groessen- und Zeilenhoehen-Konstanten haben exakt die
    // Dokumentwerte (Display 34/40 … Mikro 12/16).
    expect(Typo.display.groesse, typoDisplay);
    expect(Typo.display.zeilenHoehe, typoDisplayZeile);
    expect(Typo.mikro.groesse, typoMikro);
    expect(Typo.mikro.zeilenHoehe, typoMikroZeile);
    expect(Typo.ueberschrift.groesse, typoUeberschrift);
    expect(Typo.ueberschrift.zeilenHoehe, typoUeberschriftZeile);
    expect(typoDisplay, 34);
    expect(typoTitel, 24);
    expect(typoUeberschrift, 19);
    expect(typoText, 16);
    expect(typoTextKlein, 14);
    expect(typoLabel, 13);
    expect(typoMikro, 12);
  });

  test('DAR-06: Bestands-Schriftgroessen sind const-Token und migriert', () {
    // WARUM DIESER TEST DAS WICHTIGSTE NETZ IST (wie AAA-VIS-06 oben)
    //   DAR-06 schliesst die Luecke, an der Welle 3 bewusst Halt machte:
    //   die Bestandsgroessen 11/11.5/12.5 hatten keine const-Konstante und
    //   standen daher als ~176 nackte `fontSize:`-Zahlen im Code. Dieser
    //   Test beweist BEIDES: die Konstanten sind const-faehig (sie stehen in
    //   einem const-TextStyle — sonst faellt schon das Laden), UND im Baum
    //   steht kein einziges dieser drei Literale mehr.
    const stile = <TextStyle>[
      TextStyle(fontSize: typoMetaFein),
      TextStyle(fontSize: typoMetaHalbfein),
      TextStyle(fontSize: typoBestandFliess),
    ];
    expect(stile.map((s) => s.fontSize).toList(), [11, 11.5, 12.5]);

    // Die Bestands-[TypoStufe]n beziehen ihre Groesse aus denselben
    // Konstanten — eine Quelle, kein zweites Wissen.
    expect(Typo.metaFein.groesse, typoMetaFein);
    expect(Typo.metaFein.zeilenHoehe, 14);
    expect(Typo.metaHalbfein.groesse, typoMetaHalbfein);
    expect(Typo.metaHalbfein.zeilenHoehe, 15);
    expect(Typo.bestandFliess.groesse, typoBestandFliess);
    expect(Typo.bestandFliess.zeilenHoehe, 16);

    // Und die Zahlen-Literale sind WIRKLICH weg — sonst waere die Migration
    // nur behauptet. (11.5/12.5 zuerst, damit 11 nicht in 11.5 greift.)
    final rest =
        _zaehle('lib', RegExp(r'fontSize: *(11\.5|12\.5|11)(?![.0-9])'));
    expect(rest, 0,
        reason: 'Es stehen noch $rest Literale der Bestands-Schriftgroessen '
            '(11/11.5/12.5) im Baum — bitte auf typoMetaFein/Halbfein/'
            'BestandFliess umstellen.');
  });
}
