// ignore_for_file: avoid_print
// Wo genau kippt es? Und liegt es an der neuen schweren Huerde an Tag 8
// oder an der generellen Last? Beides getrennt messen.
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/huerden.dart';

double lauf({required bool mitSchwer8, required bool mitHuerden}) {
  final e = EconomyEngine(const Balancing(), 20000);
  for (int t = 1; t <= 90; t++) {
    if (mitHuerden) {
      for (final h in HuerdenGenerator.fuer(t)) {
        if (!mitSchwer8 && h.day == 8) continue; // Tag 8 ausblenden
        e.wendeHuerdeAn(h);
      }
    }
    e.apply(SimEvent(t, EventType.featureMerged, 'Feature $t', 2));
    e.closeDay(t);
    e.huerdenTagAbschluss();
  }
  return e.s.capital;
}

void main() {
  print(
      'ohne Huerden          : ${lauf(mitSchwer8: false, mitHuerden: false).toStringAsFixed(0)}');
  print(
      'mit Huerden, ohne T8  : ${lauf(mitSchwer8: false, mitHuerden: true).toStringAsFixed(0)}');
  print(
      'mit Huerden inkl. T8  : ${lauf(mitSchwer8: true, mitHuerden: true).toStringAsFixed(0)}');
  // Und: wie hoch ist die Gesamtlast der Huerden im Quartal?
  final e2 = EconomyEngine(const Balancing(), 20000);
  double summe = 0;
  for (int t = 1; t <= 90; t++) {
    for (final h in HuerdenGenerator.fuer(t)) {
      summe += e2.huerdenKostenFuer(h);
    }
  }
  print(
      'Huerden-Kosten gesamt (Tag 1..90, bei Startqualitaet): ${summe.toStringAsFixed(0)} EUR');
}
