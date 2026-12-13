// Zulassung — die blockierende Macht beim Medizinprodukt.
//
// Diese Logik ist bewusst rein und klein: kein I/O, kein Spielzustand, keine
// UI. Sie beantwortet nur die regulatorische Frage: Darf der Bestand schon
// betrieben werden? Beim Medizinprodukt lautet die Antwort erst nach dem
// erledigten Item `zulassung` ja. Vorher gibt es keinen Bestandsertrag,
// sondern Stillstands- und Rueckrufkosten.

import 'projektart.dart';

class Zulassung {
  static const String itemId = 'zulassung';

  /// Betrieb ist nur fuer regulierte Arten blockiert; dort aber binaer.
  static bool betriebFreigegeben(
    Projektart art,
    Iterable<String> erledigt,
  ) {
    if (!art.unterliegtRegulatorien) return true;
    return erledigt.contains(itemId);
  }

  /// Bestandsertrag unter Zulassungsrecht.
  static double bestandsErtrag(
    Projektart art, {
    required int einheiten,
    required int monat,
    required Iterable<String> erledigt,
  }) {
    if (!betriebFreigegeben(art, erledigt)) return 0;
    return ProjektartWerte.bestandsErtrag(
      art,
      einheiten,
      monat,
      erledigt: erledigt,
    );
  }

  /// Stillstands-/Rueckrufkosten, solange trotz fehlender Zulassung
  /// freigegeben wurde. Die Kosten sind bewusst hart binaer: verboten ist
  /// verboten, nicht "ein bisschen weniger profitabel".
  static double stillstandsKosten(
    Projektart art, {
    required int einheiten,
    required int monat,
    required Iterable<String> erledigt,
  }) {
    if (!art.unterliegtRegulatorien) return 0;
    if (betriebFreigegeben(art, erledigt)) return 0;
    if (einheiten <= 0 || monat <= 0) return 0;
    final entgangenerBetrieb = einheiten * art.bestandsErtragProMonat * monat;
    return entgangenerBetrieb * art.huerdenFaktor;
  }

  /// Wartezeit in Tagen. Die Zahl haengt an Nachweisen, nicht an Koepfen.
  /// Mehr Personal kann die Einreichung besser machen, aber die externe
  /// Pruefzeit nicht beliebig kuerzen.
  static int wartezeitTage(
    Projektart art,
    Iterable<String> erledigt,
  ) {
    if (!art.unterliegtRegulatorien) return 0;
    const basis = 30;
    final nachweise = {
      'klinische-studie',
      'gebrauchstauglichkeit',
      'dokumentation-laufend',
      'rueckverfolgbarkeit',
      'meldepflicht',
    };
    final erledigtSet = erledigt.toSet();
    final offen = nachweise.where((id) => !erledigtSet.contains(id)).length;
    return (basis * art.zulassungsWartezeitFaktor + offen * 6).round();
  }
}
