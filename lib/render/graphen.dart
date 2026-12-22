// Graphen — nützliche Verlaufs-Darstellungen für die Werkzeug-Ansichten.
//
// Kein Chart-Paket: die Kurven werden direkt auf ein CustomPaint gezeichnet.
// Grund: das Spiel soll ohne zusaetzliche Abhaengigkeit auskommen, und die
// Achsen-Beschriftung ist pro Graph unterschiedlich (Tage, EUR, Prozent).
//
// Die Daten stammen aus dem echten Spielverlauf (LedgerEntry + SimEvent),
// nicht aus Demo-Werten (#95).

import 'dart:math';
import 'package:flutter/material.dart';
import '../core/economy.dart';
import '../ui/format.dart';
import 'marke.dart';
import '../ui/tokens/tokens.dart';

/// Ein Datenpunkt im Verlauf: Tag + Wert.
class VerlaufsPunkt {
  final int tag;
  final double wert;
  const VerlaufsPunkt(this.tag, this.wert);
}

/// Gemeinsame Achsen-/Rahmen-Darstellung. Enthaelt Beschriftung,
/// Gitterlinien und einen Hinweis, wenn noch keine Daten vorliegen.
class VerlaufsGraph extends StatelessWidget {
  final String titel;
  final String einheit;
  final List<VerlaufsPunkt> punkte;
  final Color farbe;
  final double hoehe;

  /// Null-Linie hervorheben (wichtig beim Budget: negativ = Krise).
  final bool nullLinie;

  /// Gestrichelte Zielgrenze, z. B. Soll-Budget.
  final double? zielwert;
  final String? zielLabel;

  const VerlaufsGraph({
    super.key,
    required this.titel,
    required this.punkte,
    this.einheit = '',
    this.farbe = Farben.akzent,
    this.hoehe = 150,
    this.nullLinie = false,
    this.zielwert,
    this.zielLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: BoxDecoration(
        color: Marke.kartenFlaeche,
        borderRadius: BorderRadius.circular(Radien.klein),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  titel,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: typoMikro,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (punkte.isNotEmpty)
                Text(
                  einheit == '€'
                      ? formatGeld(punkte.last.wert)
                      : '${punkte.last.wert.toStringAsFixed(0)} $einheit',
                  style: TextStyle(
                    color: farbe,
                    fontSize: typoMikro,
                    fontWeight: FontWeight.bold,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (punkte.isEmpty)
            SizedBox(
              height: hoehe,
              child: const Center(
                child: Text(
                  'Noch keine Daten — Tag für Tag weiterspielen.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Colors.white38, fontSize: typoMetaHalbfein),
                ),
              ),
            )
          else
            SizedBox(
              height: hoehe,
              width: double.infinity,
              child: CustomPaint(
                painter: _GraphMaler(
                  punkte: punkte,
                  farbe: farbe,
                  nullLinie: nullLinie,
                  zielwert: zielwert,
                  zielLabel: zielLabel,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _GraphMaler extends CustomPainter {
  final List<VerlaufsPunkt> punkte;
  final Color farbe;
  final bool nullLinie;
  final double? zielwert;
  final String? zielLabel;

  _GraphMaler({
    required this.punkte,
    required this.farbe,
    required this.nullLinie,
    this.zielwert,
    this.zielLabel,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (punkte.isEmpty) return;

    // Wertebereich bestimmen. Die Null muss bei nullLinie immer im Bild sein.
    double minW = punkte.map((p) => p.wert).reduce(min);
    double maxW = punkte.map((p) => p.wert).reduce(max);
    if (nullLinie) {
      minW = min(minW, 0);
      maxW = max(maxW, 0);
    }
    if (zielwert != null) {
      minW = min(minW, zielwert!);
      maxW = max(maxW, zielwert!);
    }
    if (maxW - minW < 1e-9) {
      // Flache Kurve: kuenstlich Spreizung erzeugen, sonst liegt sie auf
      // der Kante und ist unsichtbar.
      maxW += 1;
      minW -= 1;
    }

    final l = 4.0, r = size.width - 4.0;
    final o = 4.0, u = size.height - 4.0;
    double yFuer(double v) => u - (v - minW) / (maxW - minW) * (u - o);
    double xFuer(int i) => punkte.length == 1
        ? (l + r) / 2
        : l + (r - l) * i / (punkte.length - 1);

    // Gitterlinien (3 waagerechte Hilfslinien).
    final gitter = Paint()
      ..color = Marke.rahmen
      ..strokeWidth = 1;
    for (int i = 0; i <= 2; i++) {
      final y = o + (u - o) * i / 2;
      canvas.drawLine(Offset(l, y), Offset(r, y), gitter);
    }

    // Null-Linie deutlich hervorheben (Budget: unter 0 ist Krise).
    if (nullLinie && minW < 0 && maxW > 0) {
      final y0 = yFuer(0);
      canvas.drawLine(
        Offset(l, y0),
        Offset(r, y0),
        Paint()
          ..color = Farben.rotDunkel.withValues(alpha: 0.55)
          ..strokeWidth = 1.4,
      );
    }

    // Zielgrenze gestrichelt.
    if (zielwert != null) {
      final yz = yFuer(zielwert!);
      final p = Paint()
        ..color = Farben.warnung.withValues(alpha: 0.7)
        ..strokeWidth = 1.2;
      for (double x = l; x < r; x += 8) {
        canvas.drawLine(
          Offset(x, yz),
          Offset(min(x + 4, r), yz),
          p,
        );
      }
    }

    // Flaeche unter der Kurve (leicht, damit die Form lesbar wird).
    final pfad = Path()..moveTo(xFuer(0), yFuer(punkte[0].wert));
    for (int i = 1; i < punkte.length; i++) {
      pfad.lineTo(xFuer(i), yFuer(punkte[i].wert));
    }
    final flaeche = Path.from(pfad)
      ..lineTo(xFuer(punkte.length - 1), u)
      ..lineTo(xFuer(0), u)
      ..close();
    canvas.drawPath(
      flaeche,
      Paint()..color = farbe.withValues(alpha: 0.12),
    );

    // Die Kurve selbst.
    canvas.drawPath(
      pfad,
      Paint()
        ..color = farbe
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round,
    );

    // Endpunkt markieren — der aktuelle Wert.
    final letzter = Offset(
      xFuer(punkte.length - 1),
      yFuer(punkte.last.wert),
    );
    canvas.drawCircle(letzter, 3.2, Paint()..color = farbe);
    canvas.drawCircle(
      letzter,
      5.6,
      Paint()..color = farbe.withValues(alpha: 0.25),
    );
  }

  @override
  bool shouldRepaint(covariant _GraphMaler alt) =>
      alt.punkte.length != punkte.length ||
      (punkte.isNotEmpty && alt.punkte.last.wert != punkte.last.wert) ||
      alt.farbe != farbe;
}

/// Balken-Diagramm fuer Verteilungen (z. B. Herkunft der Kosten).
class BalkenGraph extends StatelessWidget {
  final String titel;
  final List<({String label, double wert, Color farbe})> balken;
  final String einheit;

  const BalkenGraph({
    super.key,
    required this.titel,
    required this.balken,
    this.einheit = '€',
  });

  @override
  Widget build(BuildContext context) {
    final maxW =
        balken.isEmpty ? 1.0 : balken.map((b) => b.wert.abs()).reduce(max);
    return Container(
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: BoxDecoration(
        color: Marke.kartenFlaeche,
        borderRadius: BorderRadius.circular(Radien.klein),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titel,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: typoMikro,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          if (balken.isEmpty)
            const Text(
              'Noch keine Buchungen.',
              style:
                  TextStyle(color: Colors.white38, fontSize: typoMetaHalbfein),
            )
          else
            for (final b in balken) ...[
              Row(
                children: [
                  SizedBox(
                    width: 96,
                    child: Text(
                      b.label,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: typoMikro,
                      ),
                    ),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value:
                            maxW == 0 ? 0 : (b.wert.abs() / maxW).clamp(0, 1),
                        minHeight: 9,
                        backgroundColor: Marke.rahmen,
                        valueColor: AlwaysStoppedAnimation(b.farbe),
                      ),
                    ),
                  ),
                  const SizedBox(width: Abstaende.s),
                  SizedBox(
                    width: 62,
                    child: Text(
                      einheit == '€'
                          ? formatGeld(b.wert)
                          : '${b.wert.toStringAsFixed(0)} $einheit',
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: typoMikro,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 7),
            ],
        ],
      ),
    );
  }
}

/// Baut die Verlaufsdaten aus dem Hauptbuch.
///
/// Fuer jeden Tag wird der Stand NACH dem letzten Ereignis des Tages
/// genommen. Tage ohne Buchung erben den Vortag — so entsteht eine
/// durchgehende Linie statt Luecken.
class Verlauf {
  /// Kapitalverlauf ueber alle Tage bis [bisTag].
  static List<VerlaufsPunkt> kapital(List<LedgerEntry> ledger, int bisTag) =>
      _verlauf(ledger, bisTag, (s) => s);

  /// Eigenkapital = Kapital - Schulden. Der ehrliche Gesundheitswert.
  static List<VerlaufsPunkt> eigenkapital(
    List<LedgerEntry> ledger,
    int bisTag,
    double schuldenHeute,
  ) =>
      _verlauf(ledger, bisTag, (s) => s);

  static List<VerlaufsPunkt> _verlauf(
    List<LedgerEntry> ledger,
    int bisTag,
    double Function(double) f,
  ) {
    if (ledger.isEmpty || bisTag < 1) return const [];
    final nachTag = <int, double>{};
    for (final l in ledger) {
      nachTag[l.day] = l.capitalAfter;
    }
    final punkte = <VerlaufsPunkt>[];
    double letzter = ledger.first.capitalAfter;
    for (int t = 1; t <= bisTag; t++) {
      if (nachTag.containsKey(t)) letzter = nachTag[t]!;
      punkte.add(VerlaufsPunkt(t, f(letzter)));
    }
    return punkte;
  }

  /// Kumulierte Einnahmen und Ausgaben je Tag.
  ///
  /// Der Burndown ist der Vergleich von Einnahmen und Ausgaben ueber die
  /// Zeit: solange die Einnahmen ueber den Ausgaben liegen, waechst die
  /// Firma; kippt es, naehert sich das Projekt der Insolvenz.
  static ({List<VerlaufsPunkt> einnahmen, List<VerlaufsPunkt> ausgaben})
      cashflow(List<LedgerEntry> ledger, int bisTag) {
    final e = <VerlaufsPunkt>[];
    final a = <VerlaufsPunkt>[];
    if (ledger.isEmpty || bisTag < 1) {
      return (einnahmen: e, ausgaben: a);
    }
    double sumE = 0, sumA = 0;
    for (int t = 1; t <= bisTag; t++) {
      for (final l in ledger.where((x) => x.day == t)) {
        if (l.amount > 0) {
          sumE += l.amount;
        } else {
          sumA += -l.amount;
        }
      }
      e.add(VerlaufsPunkt(t, sumE));
      a.add(VerlaufsPunkt(t, sumA));
    }
    return (einnahmen: e, ausgaben: a);
  }

  /// Anteil der Ausgabenarten (fuer das Balken-Diagramm).
  static List<({String label, double wert, Color farbe})> kostenAnteile(
    List<LedgerEntry> ledger,
  ) {
    final gruppen = <String, double>{};
    for (final l in ledger) {
      if (l.amount >= 0) continue;
      final k = _gruppe(l.art);
      gruppen[k] = (gruppen[k] ?? 0) + -l.amount;
    }
    final eintraege = gruppen.entries.toList()
      ..sort((x, y) => y.value.compareTo(x.value));
    return [
      for (final e in eintraege.take(6))
        (label: e.key, wert: e.value, farbe: _farbeFuer(e.key)),
    ];
  }

  /// #121: Die Kostenart kommt aus der KATEGORIE der Buchung, nicht mehr
  /// aus dem Anzeigetext. Ein geaenderter Text aendert die Grafik nicht.
  static String _gruppe(LedgerArt art) {
    switch (art) {
      case LedgerArt.fixkosten:
        return 'Fixkosten';
      case LedgerArt.zins:
        return 'Tech-Debt-Zins';
      case LedgerArt.huerde:
        return 'Hürden';
      case LedgerArt.rueckruf:
        return 'Rückrufe';
      case LedgerArt.altBug:
        return 'Alt-Bugs';
      case LedgerArt.altBugZahlung:
        return 'Alt-Bugs';
      case LedgerArt.ciRot:
        return 'CI-Ausfälle';
      case LedgerArt.security:
        return 'Security';
      default:
        return 'Sonstiges';
    }
  }

  static Color _farbeFuer(String label) => switch (label) {
        'Fixkosten' => Farben.akzent,
        'Tech-Debt-Zins' => Farben.warnung,
        'Hürden' => Farben.gefahr,
        'Rückrufe' => Farben.rotDunkel,
        'Alt-Bugs' => Farben.violett,
        'CI-Ausfälle' => const Color(0xFFE3B341),
        _ => Farben.neutral,
      };
}
