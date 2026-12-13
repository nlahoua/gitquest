// Ereignis-Feed mit Drama (Spaß-Strategie 3) und Thema (Strategie 5).
//
// Der Kern kennt nur SimEvent/LedgerEntry — nackte Zahlen. Dieses Modul
// uebersetzt sie in lesbare, gefaerbte Zeilen mit Emoji, damit der Spieler
// SIEHT, was passiert. Es aendert den Spielstand NICHT: reine Ableitung.
//
// Reiner Dart, keine UI-Abhaengigkeit.

import 'economy.dart';
import 'format.dart';

/// Ein Eintrag im Ereignis-Feed.
class FeedEintrag {
  final int tag;
  final String emoji;
  final String titel;
  final String text;
  final double betrag;

  /// Green/Red-Kennung fuer die Juice-Faer bun — reine Anzeige-Info.
  final bool istGut;
  final bool istKritisch;

  const FeedEintrag({
    required this.tag,
    required this.emoji,
    required this.titel,
    required this.text,
    required this.betrag,
    this.istGut = false,
    this.istKritisch = false,
  });
}

/// Baut den Feed aus den Hauptbuch-Buchungen — EINE Quelle (SIM-02).
class EreignisFeed {
  const EreignisFeed._();

  /// Uebersetzt eine Buchung in einen Feed-Eintrag mit klarem Text und Emoji.
  static FeedEintrag ausBuchung(LedgerEntry b) {
    switch (b.art) {
      case LedgerArt.merge:
        return FeedEintrag(
          tag: b.day,
          emoji: '✅',
          titel: 'Merge',
          text: 'Feature gemergt — die Lieferung ist abgenommen und bezahlt.',
          betrag: b.amount,
          istGut: true,
        );
      // OEK-01: Die Einnahme — der Kunde nimmt gelieferte Arbeit ab.
      case LedgerArt.abnahme:
        return FeedEintrag(
          tag: b.day,
          emoji: '💰',
          titel: 'Kundenabnahme',
          text: b.cause,
          betrag: b.amount,
          istGut: true,
        );
      case LedgerArt.release:
        return FeedEintrag(
          tag: b.day,
          emoji: '🚀',
          titel: 'Release',
          text: 'Version ausgeliefert — der Kunde nimmt ab.',
          betrag: b.amount,
          istGut: b.amount > 0,
        );
      case LedgerArt.bugBehoben:
        return FeedEintrag(
          tag: b.day,
          emoji: '🐛',
          titel: 'Bug behoben',
          text:
              'Ein Bug weniger, der Ruf steigt (Gewährleistung, keine Einnahme).',
          betrag: b.amount,
          istGut: true,
        );
      case LedgerArt.ciRot:
        return FeedEintrag(
          tag: b.day,
          emoji: '🔴',
          titel: 'CI rot',
          text: 'Die Produktion ist blockiert — sofort schauen!',
          betrag: b.amount,
          istKritisch: true,
        );
      case LedgerArt.rueckruf:
        return FeedEintrag(
          tag: b.day,
          emoji: '↩️',
          titel: 'Rückruf',
          text: 'Ein Release musste zurückgezogen werden.',
          betrag: b.amount,
          istKritisch: true,
        );
      case LedgerArt.security:
        return FeedEintrag(
          tag: b.day,
          emoji: '🔒',
          titel: 'Security-Alarm',
          text: 'Pflicht-Audit nach einem Alarm.',
          betrag: b.amount,
          istKritisch: true,
        );
      case LedgerArt.altBug:
        return FeedEintrag(
          tag: b.day,
          emoji: '🕸️',
          titel: 'Alt-Bug',
          text: 'Ein liegengebliebener Bug kostet Rückstellung.',
          betrag: b.amount,
          istKritisch: true,
        );
      case LedgerArt.altBugZahlung:
        return FeedEintrag(
          tag: b.day,
          emoji: '💸',
          titel: 'Alt-Bug bezahlt',
          text: 'Die Rückstellung wird zahlbar — der späte Fix kostet Geld.',
          betrag: b.amount,
          istKritisch: true,
        );
      // OEK-11: Der Aufpreis des spaeten Fixes — ein Fehler nach der Abnahme.
      case LedgerArt.gewaehrleistung:
        return FeedEintrag(
          tag: b.day,
          emoji: '🛠️',
          titel: 'Gewährleistung',
          text: 'Ein Fehler nach der Abnahme kostet — ohne neue Einnahme.',
          betrag: b.amount,
          istKritisch: true,
        );
      case LedgerArt.huerde:
        return FeedEintrag(
          tag: b.day,
          emoji: '⚡',
          titel: 'Störung',
          text: 'Eine unerwartete Hürde hat den Tag gestört.',
          betrag: b.amount,
          istKritisch: true,
        );
      case LedgerArt.fixkosten:
        return FeedEintrag(
          tag: b.day,
          emoji: '🧾',
          titel: 'Fixkosten',
          text: 'Miete und Gehälter laufen weiter.',
          betrag: b.amount,
        );
      // OEK-02: Personal und Miete sind zwei getrennte, sichtbare Blöcke.
      case LedgerArt.personal:
        return FeedEintrag(
          tag: b.day,
          emoji: '👥',
          titel: 'Personalkosten',
          text: 'Gehälter der gewählten Besetzung (Rollen × 8h).',
          betrag: b.amount,
        );
      case LedgerArt.miete:
        return FeedEintrag(
          tag: b.day,
          emoji: '🏢',
          titel: 'Miete',
          text: 'Büros und Werkzeug — unabhängig von der Besetzung.',
          betrag: b.amount,
        );
      case LedgerArt.entscheidung:
        return FeedEintrag(
          tag: b.day,
          emoji: '⚖️',
          titel: 'Entscheidung',
          text: b.cause,
          betrag: b.amount,
          istGut: b.amount > 0,
        );
      case LedgerArt.grossauftrag:
        return FeedEintrag(
          tag: b.day,
          emoji: '💼',
          titel: 'Grossauftrag',
          text: 'Ein grosser Auftrag ist eingegangen.',
          betrag: b.amount,
          istGut: true,
        );
      case LedgerArt.zins:
        return FeedEintrag(
          tag: b.day,
          emoji: '📉',
          titel: 'Tech-Debt-Zins',
          text: 'Schulden kosten jeden Tag Geld.',
          betrag: b.amount,
        );
      default:
        return FeedEintrag(
          tag: b.day,
          emoji: '•',
          titel: b.cause,
          text: b.formula,
          betrag: b.amount,
          istGut: b.amount > 0,
        );
    }
  }

  /// Die letzten [anzahl] Feed-Eintraege, neueste zuerst.
  static List<FeedEintrag> letzte(List<LedgerEntry> buchungen, int anzahl) {
    final liste = buchungen.map(ausBuchung).toList().reversed.take(anzahl);
    return liste.toList();
  }
}

/// Strategie 5: Das Thema der Firma — Rolle, Avatar, Logo.
class FirmenThema {
  /// Die Rolle des Spielers — Framing statt Zahlen.
  final String rolle;
  final String emoji;
  final String firmenname;

  const FirmenThema({
    this.rolle = 'CTO & Gründer',
    this.emoji = '🏢',
    this.firmenname = 'Unsere Firma',
  });

  /// Kurze Begruessung fuer den Spielstart (Story-Framing).
  String begruessung() => '$emoji Willkommen, $rolle von $firmenname. '
      'Euer Repo ist eine Firma — trefft die Entscheidungen.';
}

/// Strategie 3: Text fuer die Kapital-Kritik (Vignette/Warnfarbe).
class JuiceTexte {
  const JuiceTexte._();

  /// Warnstufe aus dem Eigenkapital: 0 = ok, 1 = Warnung, 2 = kritisch.
  static int warnStufe(EngineState s) {
    if (s.insolvent) return 2;
    if (s.eigenkapital < 3000) return 2;
    if (s.eigenkapital < 8000) return 1;
    return 0;
  }

  static String warnText(int stufe) {
    switch (stufe) {
      case 2:
        // UI-07: Kein Emoji mehr — die Warnfarbe traegt die Aussage.
        return 'Kapital kritisch — die Firma ist in Gefahr!';
      case 1:
        return 'Kapital schrumpft — Ausgaben im Blick behalten.';
      default:
        return 'Solide — weiter so.';
    }
  }

  /// Vorzeichenabhaengige Farbe als ARGB-Wert (UI-frei, testbar).
  static int farbeFuerBetrag(double betrag) {
    if (betrag > 0) return 0xFF6BE39B; // gruen
    if (betrag < 0) return 0xFFFF5630; // rot
    return 0xFF9AA0AC; // neutral
  }
}

/// GP-LOOP-10: Die Zusammenfassung EINES Tages.
///
/// Sie wird nicht gespeichert, sondern aus dem Hauptbuch abgeleitet: alle
/// Buchungen des Tages [tag] ergeben Netto, Anzahl und die wichtigsten
/// Posten. Flutter-frei und damit testbar.
class TagesZusammenfassung {
  final int tag;
  final double netto;
  final int anzahl;
  final List<FeedEintrag> posten;

  const TagesZusammenfassung({
    required this.tag,
    required this.netto,
    required this.anzahl,
    required this.posten,
  });

  /// Leer, wenn an diesem Tag nichts gebucht wurde.
  bool get leer => anzahl == 0;

  /// Die Richtung fuer die Anzeige: 1 = plus, -1 = minus, 0 = neutral.
  int get richtung => netto > 0
      ? 1
      : netto < 0
          ? -1
          : 0;

  /// Ein kurzer Satz fuer den Chip.
  String get text {
    if (leer) return 'Tag $tag: nichts gebucht.';
    final v = netto > 0 ? '+${formatGeld(netto)}' : formatGeld(netto);
    final s = anzahl == 1 ? 'Buchung' : 'Buchungen';
    return 'Tag $tag: $v aus $anzahl $s';
  }

  /// Die Zusammenfassung eines Tages aus den Buchungen.
  static TagesZusammenfassung aus(List<LedgerEntry> buchungen, int tag) {
    final desTages = buchungen
        .where((b) => b.day == tag)
        .map(EreignisFeed.ausBuchung)
        .toList();
    final netto = desTages.fold<double>(0, (s, e) => s + e.betrag);
    return TagesZusammenfassung(
      tag: tag,
      netto: netto,
      anzahl: desTages.length,
      posten: desTages,
    );
  }
}
