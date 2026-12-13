// ignore_for_file: avoid_print
// MESSUNG der A-Seite: Wie oft setzt ueberhaupt eine schwere Huerde das
// Blockade-Flag? Ohne schwere Huerde gibt es keinen verlorenen Tag.
import 'package:gitquest/core/huerden.dart';

void main() {
  final proSchwere = <HuerdenSchwere, int>{};
  final schwereTage = <int>[];
  final alleHuerden = <int>[];
  // Ueber eine lange Periode, damit auch die spaeten Meilensteine laufen.
  for (int tag = 1; tag <= 250; tag++) {
    final h = HuerdenGenerator.fuer(tag, projektTage: 250);
    if (h.isEmpty) continue;
    alleHuerden.add(tag);
    proSchwere[h.first.schwere] = (proSchwere[h.first.schwere] ?? 0) + 1;
    if (h.first.schwere == HuerdenSchwere.schwer) schwereTage.add(tag);
  }
  print('Huerden gesamt (Tag 1..250): ${alleHuerden.length}');
  print('Verteilung: $proSchwere');
  print('Schwere Tage: $schwereTage');
  print(
      'Erste schwere Huerde: ${schwereTage.isEmpty ? "KEINE" : schwereTage.first}');

  // Und jetzt die ersten 30 Tage, wie in der Sprint-1-Messung.
  final frueh = <HuerdenSchwere, int>{};
  for (int tag = 1; tag <= 30; tag++) {
    final h = HuerdenGenerator.fuer(tag, projektTage: 90);
    if (h.isEmpty) continue;
    frueh[h.first.schwere] = (frueh[h.first.schwere] ?? 0) + 1;
  }
  print(
      'Tag 1..30: $frueh  -> schwere Huerden: ${frueh[HuerdenSchwere.schwer] ?? 0}');
}
