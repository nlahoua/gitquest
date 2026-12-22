// DAR-03 (Review 5): DER GELDFLUSS ALS BILD — die sichtbare Grafik.
//
// WARUM EIN BILD UND KEINE ZAHLENLISTE
//   Der Kapitalfluss stand bisher nur als Zahlenblock in der Firmenakte
//   (DAR-02). Eine Liste zeigt BETRAEGE, aber nicht die BEWEGUNG: welche
//   Quelle traegt wie viel, und frisst der Abfluss den Zufluss? Diese
//   Sicht zeichnet beides nebeneinander — links was hereinkommt, rechts was
//   hinausgeht, dazwischen der Saldo.
//
// KEIN ZWEITES WISSEN: die Sicht rechnet NICHTS. Sie zeichnet nur, was
//   [Geldfluss] aus dem Hauptbuch abgeleitet hat (Zu-/Abfluesse, Anteile,
//   Kasse). Kein Zufall, kein DateTime.now (SIM-01) — das Bild ist eine
//   reine Funktion der Daten: zweimal dieselbe Partie, zweimal dasselbe Bild.
//
// OHNE FARBE LESBAR: die Balken tragen ihre Gruppe und ihren Betrag als
//   Text; die Vorlesehilfe bekommt den ganzen Satz über [Geldfluss.beschreibung].

import 'package:flutter/material.dart';

import '../core/geldfluss.dart';
import '../ui/format.dart';
import '../ui/tokens/tokens.dart';
import 'marke.dart';

/// Das Geldfluss-Bild: zwei gestapelte Balkensaetze (Zufluss gruen, Abfluss
/// rot) um eine Mittelachse, darunter die Legende je Gruppe und der Saldo.
class GeldflussBild extends StatelessWidget {
  final Geldfluss fluss;

  const GeldflussBild({super.key, required this.fluss});

  static String eur(double v) => formatGeld(v);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: fluss.beschreibung,
      child: Container(
        key: const Key('geldfluss-bild'),
        padding: const EdgeInsets.all(Abstaende.m),
        decoration: BoxDecoration(
          color: Marke.kartenFlaeche,
          borderRadius: BorderRadius.circular(Radien.mittel_),
          border: Border.all(color: Marke.rahmenKarte),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Geldfluss',
              style: TextStyle(
                color: Farben.textPrimaer,
                fontSize: typoMikro,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            const Text(
              'Woher das Geld kommt – wohin es geht',
              style:
                  TextStyle(color: Farben.textGedaempft, fontSize: typoMikro),
            ),
            const SizedBox(height: Abstaende.s),
            if (fluss.leer)
              const _LeerHinweis()
            else
              SizedBox(
                height: 120,
                width: double.infinity,
                child: CustomPaint(
                  key: const Key('geldfluss-grafik'),
                  painter: _GeldflussMaler(fluss),
                ),
              ),
            const SizedBox(height: Abstaende.s),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                    child: _Legende(
                        titel: 'Zuflüsse',
                        posten: fluss.zufluesse,
                        schluessel: 'zu')),
                const SizedBox(width: Abstaende.m),
                Expanded(
                    child: _Legende(
                        titel: 'Abflüsse',
                        posten: fluss.abfluesse,
                        schluessel: 'ab')),
              ],
            ),
            const SizedBox(height: Abstaende.s),
            _SaldoZeile(fluss: fluss),
          ],
        ),
      ),
    );
  }
}

/// Der ehrliche Leerzustand: kein Geld geflossen.
class _LeerHinweis extends StatelessWidget {
  const _LeerHinweis();

  @override
  Widget build(BuildContext context) => Container(
        key: const Key('geldfluss-leer'),
        height: 120,
        alignment: Alignment.center,
        child: const Text(
          'Noch kein Geldfluss – es wurde weder eingenommen noch ausgegeben.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Farben.textGedaempft, fontSize: typoMikro),
        ),
      );
}

/// Eine Seite als Legende: je Gruppe eine Zeile mit Farbe, Name und Betrag.
class _Legende extends StatelessWidget {
  final String titel;
  final List<GeldflussPosten> posten;
  final String schluessel;

  const _Legende({
    required this.titel,
    required this.posten,
    required this.schluessel,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titel,
          style: const TextStyle(
            color: Farben.textGedaempft,
            fontSize: typoMikro,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (posten.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Text('–',
                style: TextStyle(
                    color: Farben.textGedaempft, fontSize: typoMikro)),
          ),
        for (var i = 0; i < posten.length; i++)
          Padding(
            key: Key('geldfluss-$schluessel-$i'),
            padding: const EdgeInsets.symmetric(vertical: 1),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _farbe(posten[i].ein),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: Abstaende.xs),
                Expanded(
                  child: Text(
                    posten[i].gruppe,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Farben.textSekundaer, fontSize: typoMikro),
                  ),
                ),
                const SizedBox(width: Abstaende.xs),
                Text(
                  GeldflussBild.eur(posten[i].betrag),
                  style: TextStyle(
                    color: _farbe(posten[i].ein),
                    fontSize: typoMikro,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Die Saldo-Zeile: unterm Strich plus der Kassenstand von ... bis.
class _SaldoZeile extends StatelessWidget {
  final Geldfluss fluss;

  const _SaldoZeile({required this.fluss});

  @override
  Widget build(BuildContext context) {
    final farbe = fluss.defizit
        ? Farben.gefahr
        : fluss.ueberschuss
            ? Farben.erfolgText
            : Farben.textSekundaer;
    final icon = fluss.ueberschuss
        ? Icons.arrow_upward
        : fluss.defizit
            ? Icons.arrow_downward
            : Icons.drag_handle;
    return Row(
      children: [
        Text(
          'Saldo ',
          key: const Key('geldfluss-saldo'),
          style: TextStyle(
              color: farbe, fontSize: typoMikro, fontWeight: FontWeight.w700),
        ),
        Icon(icon, size: 13, color: farbe),
        const SizedBox(width: 2),
        Text(
          '${fluss.saldo >= 0 ? '+' : '−'}${GeldflussBild.eur(fluss.saldo.abs())}',
          style: TextStyle(
              color: farbe, fontSize: typoMikro, fontWeight: FontWeight.w700),
        ),
        const Spacer(),
        Text(
          'Kasse ${GeldflussBild.eur(fluss.kasseStart)} → '
          '${GeldflussBild.eur(fluss.kasseEnde)}',
          key: const Key('geldfluss-kasse'),
          style:
              const TextStyle(color: Farben.textGedaempft, fontSize: typoMikro),
        ),
      ],
    );
  }
}

/// Die Farbe einer Seite: Zufluss gruen, Abfluss rot — dieselbe Sprache wie
/// die uebrigen Geld-Anzeigen.
Color _farbe(bool ein) => ein ? Farben.erfolgText : Farben.gefahr;

/// Zeichnet die zwei gestapelten Balkensaetze um die Mittelachse. Die
/// Geometrie ist eine reine Funktion der Anteile — kein Zufall, keine Zeit.
class _GeldflussMaler extends CustomPainter {
  final Geldfluss fluss;

  const _GeldflussMaler(this.fluss);

  @override
  void paint(Canvas canvas, Size size) {
    final boden = size.height - 2;
    final maxH = size.height - 8;
    const balkenBreite = 16.0;
    const rand = 2.0;
    const linksX = rand;
    final rechtsX = size.width - rand - balkenBreite;
    final mitteX = size.width / 2;

    // Die Mittelachse (die Kasse) als duenne Linie.
    canvas.drawLine(
      Offset(mitteX, 2),
      Offset(mitteX, boden),
      Paint()
        ..color = Marke.rahmenKarte
        ..strokeWidth = 1.2,
    );

    _seite(canvas,
        posten: fluss.zufluesse,
        x: linksX,
        breite: balkenBreite,
        boden: boden,
        maxH: maxH,
        ein: true,
        mitteX: mitteX);
    _seite(canvas,
        posten: fluss.abfluesse,
        x: rechtsX,
        breite: balkenBreite,
        boden: boden,
        maxH: maxH,
        ein: false,
        mitteX: mitteX);

    // Der Saldo als Pfeil an der Achse: nach oben (Ueberschuss) oder nach
    // unten (Defizit). Ausgeglichen: ein kurzer Querstrich.
    final yMitte = boden - maxH * (fluss.zuflussGesamt / fluss.skala);
    _saldoPfeil(canvas, Offset(mitteX, yMitte));
  }

  /// EIN Balkensatz: von unten nach oben gestapelt, je Segment ein Pfeil zur
  /// Mittelachse (Zufluss: von links nach innen, Abfluss: von innen nach rechts).
  void _seite(
    Canvas canvas, {
    required List<GeldflussPosten> posten,
    required double x,
    required double breite,
    required double boden,
    required double maxH,
    required bool ein,
    required double mitteX,
  }) {
    var y = boden;
    for (var i = 0; i < posten.length; i++) {
      final hoehe = posten[i].anteil * maxH;
      if (hoehe <= 0) continue;
      final farbe =
          _farbe(ein).withValues(alpha: (0.9 - i * 0.12).clamp(0.45, 0.9));
      final rect = Rect.fromLTWH(x, y - hoehe, breite, hoehe);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(2)),
        Paint()..color = farbe,
      );
      // Der Flusspfeil auf halber Segmenthoehe zur Achse hin.
      final pfeilY = y - hoehe / 2;
      final von =
          ein ? Offset(x + breite + 1, pfeilY) : Offset(mitteX + 1, pfeilY);
      final bis = ein ? Offset(mitteX - 1, pfeilY) : Offset(x - 1, pfeilY);
      _pfeil(canvas, von, bis, _farbe(ein).withValues(alpha: 0.55));
      y -= hoehe;
    }
  }

  /// Ein duenner Flusspfeil von [von] nach [bis] (waagerecht).
  void _pfeil(Canvas canvas, Offset von, Offset bis, Color farbe) {
    final paint = Paint()
      ..color = farbe
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(von, bis, paint);
    final richtung = bis.dx >= von.dx ? 1.0 : -1.0;
    final spitze = Path()
      ..moveTo(bis.dx, bis.dy)
      ..lineTo(bis.dx - 4 * richtung, bis.dy - 3)
      ..lineTo(bis.dx - 4 * richtung, bis.dy + 3)
      ..close();
    canvas.drawPath(spitze, Paint()..color = farbe);
  }

  /// Der Saldo-Pfeil an der Achse.
  void _saldoPfeil(Canvas canvas, Offset y) {
    final farbe = fluss.defizit
        ? Farben.gefahr
        : fluss.ueberschuss
            ? Farben.erfolgText
            : Farben.textGedaempft;
    final paint = Paint()
      ..color = farbe
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    if (fluss.ausgeglichen) {
      canvas.drawLine(Offset(y.dx - 5, y.dy), Offset(y.dx + 5, y.dy), paint);
      return;
    }
    final nachOben = fluss.ueberschuss;
    final spitzeY = nachOben ? y.dy - 7 : y.dy + 7;
    canvas.drawLine(Offset(y.dx, y.dy), Offset(y.dx, spitzeY), paint);
    final richtung = nachOben ? -1.0 : 1.0;
    final kopf = Path()
      ..moveTo(y.dx, spitzeY)
      ..lineTo(y.dx - 4, spitzeY - 5 * richtung)
      ..lineTo(y.dx + 4, spitzeY - 5 * richtung)
      ..close();
    canvas.drawPath(kopf, Paint()..color = farbe);
  }

  @override
  bool shouldRepaint(_GeldflussMaler old) =>
      old.fluss.zufluesse != fluss.zufluesse ||
      old.fluss.abfluesse != fluss.abfluesse ||
      old.fluss.kasseEnde != fluss.kasseEnde;
}
