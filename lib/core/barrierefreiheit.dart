// Barrierefreiheit — der Schalter "Bewegung reduzieren" (AAA-QA-01).
//
// WARUM ES DIESE DATEI GIBT
//   Es gab bis hierher KEINEN Schalter fuer reduzierte Bewegung. Wer auf
//   Animationen empfindlich reagiert (Schwindel, Uebelkeit, Ablenkung),
//   konnte ihnen nicht entgehen. AAA-QA-01 verlangt einen Schalter, der
//   WIRKT — nicht nur existiert.
//
// WARUM EIN ValueNotifier
//   Der Schalter muss an mehreren Stellen gelesen werden, ohne dass jede
//   Stelle den ganzen Spielzustand kennt. Ein [ValueNotifier] ist genau
//   das: ein winziger, beobachtbarer Wert. Wer ihn nicht kennt, ist
//   unbeeinflusst; wer ihn liest, bekommt Aenderungen mit.
//
// WARUM DIE DAUERN GEKAPPT UND NICHT AUF NULL GESETZT WERDEN
//   "Bewegung reduzieren" heisst NICHT "keine Bewegung" — es heisst
//   "keine lange, schwingende Bewegung". Eine Restdauer von hoechstens
//   150 ms haelt Uebergaenge noch erkennbar (kein hartes Umschalten, das
//   selbst verwirrt), aber nimmt alles Ziehende, Federnde, Schwingende
//   heraus. Das ist die uebliche, gutmuetige Auslegung.
//
// DER SCHALTER IST GLOBAL UND BEOBACHTBAR
//   [bewegungReduzieren] ist der EINE Wert. Die Ansicht setzt ihn, die
//   Animation liest ihn. Kein Widget muss einen Parameter durchreichen.

import 'package:flutter/foundation.dart';

/// Die hoechste Dauer, die bei "Bewegung reduzieren" noch erlaubt ist.
///
/// WARUM 150 ms: kurz genug, um Ziehen/Federn zuverlaessig zu entfernen;
/// lang genug, um den Uebergang noch als Uebergang wahrzunehmen.
const Duration maxBewegungReduziert = Duration(milliseconds: 150);

/// Der Schalter "Bewegung reduzieren" — AN heisst weniger Bewegung.
///
/// Default AUS (normale Bewegung), wie das System es erwartet: erst wer
/// den Schalter umlegt, bekommt reduziertes Verhalten. Ein Default AN
/// waere eine stille Umstellung des bestehenden Verhaltens.
final ValueNotifier<bool> bewegungReduzieren = ValueNotifier<bool>(false);

/// Kappt eine [dauer] auf [maxBewegungReduziert], wenn reduziert ist.
///
/// Ist der Schalter AUS, kommt [dauer] unveraendert zurueck — bestehendes
/// Verhalten bleibt bitgleich. Nur bei AN wird gekappt.
Duration bewegungDauer(Duration dauer, {bool? reduziert}) {
  final an = reduziert ?? bewegungReduzieren.value;
  if (!an) return dauer;
  return dauer > maxBewegungReduziert ? maxBewegungReduziert : dauer;
}
