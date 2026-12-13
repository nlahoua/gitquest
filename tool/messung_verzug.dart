// ignore_for_file: avoid_print
// MESSUNG: Wie weit waechst die Projektperiode bei projektTage=40 und 90?
// Der Widget-Test klickt max. 200-mal und erwartet "Release steht!".
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/huerden.dart';

int lauf(int geplant) {
  final e = EconomyEngine(const Balancing(), 20000, geplant);
  int t = 0;
  while (t < 5000 && e.s.projektTage > t) {
    t++;
    for (final h in HuerdenGenerator.fuer(t, projektTage: e.s.projektTage)) {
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
  return t;
}

void main() {
  lauf(40);
  lauf(90);
  lauf(60);
}
