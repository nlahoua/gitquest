// ignore_for_file: avoid_print
// MESSUNG: Treiben die Huerden die Firma in die Insolvenz?
// Der Test "mit Einnahmen ueberlebt die Firma trotz Huerden" ist gebrochen.
// Ursache klaeren, nicht Test anpassen.
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/huerden.dart';

void main() {
  for (final schwerSchwelle in ['8 (neu)']) {
    final e = EconomyEngine(const Balancing(), 20000);
    for (int t = 1; t <= 90; t++) {
      for (final h in HuerdenGenerator.fuer(t)) {
        e.wendeHuerdeAn(h);
      }
      e.apply(SimEvent(t, EventType.featureMerged, 'Feature $t', 2));
      e.closeDay(t);
      e.huerdenTagAbschluss();
      if (t <= 30 && (t % 5 == 0 || t == 8)) {
        print('T$t: kapital=${e.s.capital.toStringAsFixed(0)} '
            'huerden=${e.s.huerden} verloren=${e.s.verloreneTage} '
            'qualitaet=${e.s.quality.toStringAsFixed(1)} '
            'insolvent=${e.s.insolvent}');
      }
    }
    print('ENDE $schwerSchwelle: kapital=${e.s.capital.toStringAsFixed(0)} '
        'huerden=${e.s.huerden} insolvent=${e.s.insolvent}');
  }
}
