// ignore_for_file: avoid_print
// MESSUNG nach Fix 1A: Dichte haengt an den GEPLANTEN Tagen.
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/huerden.dart';

void lauf(int geplant) {
  final e = EconomyEngine(const Balancing(), 20000, geplant);
  int t = 0;
  while (t < 5000 && e.s.projektTage > t) {
    t++;
    for (final h in HuerdenGenerator.fuer(t,
        projektTage: e.s.projektTage, geplanteTage: geplant)) {
      e.wendeHuerdeAn(h);
      e.verlaengereRelease(h);
    }
    e.apply(SimEvent(t, EventType.featureMerged, 'F$t', 2));
    e.closeDay(t);
    e.huerdenTagAbschluss();
  }
  print('geplant=$geplant  erreicht=$t  periode=${e.s.projektTage} '
      'verzug=${e.s.releaseVerzug} kapital=${e.s.capital.toStringAsFixed(0)} '
      'insolvent=${e.s.insolvent}');
}

void main() {
  lauf(40);
  lauf(60);
  lauf(90);
}
