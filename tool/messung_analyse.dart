// ignore_for_file: avoid_print
// WO genau entsteht der Verzug? Huerden zaehlen und Verlaengerung summieren.
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/huerden.dart';

void analyse(int geplant) {
  final e = EconomyEngine(const Balancing(), 20000, geplant);
  int t = 0;
  final nach = <String, int>{};
  int tageSumme = 0;
  while (t < 5000 && e.s.projektTage > t) {
    t++;
    for (final h in HuerdenGenerator.fuer(t,
        projektTage: e.s.projektTage, geplanteTage: geplant)) {
      final v = e.verlaengerungFuer(h);
      nach[h.schwere.name] = (nach[h.schwere.name] ?? 0) + 1;
      tageSumme += v;
      e.wendeHuerdeAn(h);
      e.verlaengereRelease(h);
    }
    e.closeDay(t);
    e.huerdenTagAbschluss();
  }
  final gesamt = nach.values.fold(0, (a, b) => a + b);
  print('geplant=$geplant erreicht=$t huerden=$gesamt '
      'leicht=${nach['leicht'] ?? 0} mittel=${nach['mittel'] ?? 0} '
      'schwer=${nach['schwer'] ?? 0} verl_summe=$tageSumme '
      'kapital=${e.s.capital.toStringAsFixed(0)}');
}

void main() {
  for (final g in [40, 60, 90]) {
    analyse(g);
  }
}
