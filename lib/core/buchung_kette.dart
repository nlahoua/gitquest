import 'economy.dart';
import 'format.dart';

/// DAR-04 (Review 5): Die URSSACHENKETTE einer Buchung — „woher kam dieses Geld?"
///
/// ANFORDERUNG: Antippen einer Buchung zeigt ihre Herkunft als Kette, zum
/// Beispiel „Huerde Anforderung geaendert -> 3 Punkte Nacharbeit ->
/// 24 h x 52 EUR/h -> -1.248 EUR".
///
/// WARUM: Ursache und Wirkung zu SEHEN ist der Kern des Lerneffekts. Eine
/// nackte Zahl im Hauptbuch erklaert nichts; erst die Kette macht
/// nachvollziehbar, welche Entscheidung oder welches Ereignis das Geld bewegt
/// hat.
///
/// KEINE ERFUNDENE KAUSALITAET: jedes Glied stammt aus der Buchung selbst —
/// [LedgerEntry.cause] (Ausloeser), [LedgerEntry.kette] (bekannte
/// Zwischenschritte wie der Qualitaets-Daempfer) und [LedgerEntry.formula]
/// (die Rechnung). Den Betrag haengt der Aufbau als Schlussglied an. So hat
/// jede Buchung MIT Ursache mindestens zwei Glieder (Ausloeser + Betrag) —
/// genau die Abnahmebedingung des Reviews.
class BuchungsKette {
  /// Die Glieder in Reihenfolge: Ausloeser ... Zwischenschritte ... Betrag.
  final List<String> glieder;

  const BuchungsKette(this.glieder);

  /// Baut die Kette einer Buchung aus ihren EIGENEN Angaben.
  factory BuchungsKette.aus(LedgerEntry b) {
    final g = <String>[];
    void haengeAn(String roh) {
      final t = roh.trim();
      if (t.isEmpty) return;
      if (g.contains(t)) {
        return; // kein Glied doppelt — sonst wirkt die Kette wie ein Fehler
      }
      g.add(t);
    }

    haengeAn(b.cause);
    for (final z in b.kette) {
      haengeAn(z);
    }
    haengeAn(b.formula);
    haengeAn(_betrag(b.amount));
    return BuchungsKette(List.unmodifiable(g));
  }

  bool get leer => glieder.isEmpty;

  /// Hat diese Buchung ueberhaupt eine Ursache? (Ein Ausloeser ist benannt.)
  bool get hatUrsache => glieder.isNotEmpty;

  int get laenge => glieder.length;

  /// Die Kette als Text: „A -> B -> C".
  String get text => glieder.join(' → ');

  @override
  String toString() => text;

  /// Ganze Euro mit Tausenderpunkt und Vorzeichen — wie im Hauptbuch.
  static String _betrag(double v) => formatGeld(v, mitVorzeichen: true);
}

/// DAR-04: Kurzschreibweise — `buchung.ursachenkette`.
extension LedgerUrsachenkette on LedgerEntry {
  BuchungsKette get ursachenkette => BuchungsKette.aus(this);
}
