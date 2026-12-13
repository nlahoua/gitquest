// AN-02 — Der Sprint-Report fuer die RETRO.
//
// DAS PROBLEM
//   Nach jedem Review stand im Ergebnis nur eine Protokollzeile im Zyklus.
//   Fuer eine echte Retro fehlte die EINSEITIGE Zusammenfassung: hat der
//   Sprint sein Ziel erreicht? Was hat der Kunde gesagt? Was hat am meisten
//   gekostet? Und — wichtiger als alles Einzelne — wohin geht der TREND?
//
// DIE LOESUNG
//   [SprintReport] ist ein reiner Dart-Wert, der aus dem Spielzustand GENAU
//   die sechs geforderten Dinge ableitet:
//     1. Sprintziel erreicht/verfehlt (mit Beleg: abgenommene Punkte),
//     2. Kundenreaktion (das deterministische Feedback aus dem Review),
//     3. die drei teuersten Posten (aus dem Hauptbuch, auf den Sprint bezogen),
//     4. Trend zu den letzten zwei Sprints (Ergebnis je Sprint),
//     5. EINE Lehre (aus den teuersten Posten abgeleitet, nicht behauptet),
//     6. Kopfzeile (Sprint, Zeitraum) fuer das einseitige Blatt.
//
// KEIN NETZ, KEINE PERSONENDATEN
//   Der Report nennt ausschliesslich Team-/Firmenkennzahlen. Es gibt kein
//   Feld fuer Namen einzelner Personen — dieselbe DAT-05-Regel wie in der
//   Buero-Szene. Der Export als Bild (UI) rendert nur diesen Text.
//
// DETERMINISMUS (SIM-01)
//   Alles ist aus dem uebergebenen Zustand abgeleitet, nichts gezogen,
//   nichts mit der Zeit gewuerfelt: gleicher Zustand -> gleicher Report.

import 'abschluss.dart';
import 'economy.dart';

/// Der Sprint-Report: eine SEITE fuer die Retro.
class SprintReport {
  /// Kopf: die Firma und der Sprint, um den es geht.
  final String firmenname;
  final int sprintNummer;
  final int startTag;
  final int endTag;
  final String sprintZiel;

  /// 1. Zielerreichung.
  /// Punkte, die in diesem Sprint abgenommen wurden (fertig) und offen blieben.
  final int fertigePunkte;
  final int offenePunkte;
  final int fertigeStories;
  final int offeneStories;

  /// Das Sprintziel gilt als erreicht, wenn mindestens die Haelfte der
  /// gezogenen Punkte abgenommen wurde. Bewusst eine SCHWACHE, nachpruefbare
  /// Grenze (kein LLM-Urteil) — die Zahl steht daneben.
  final bool zielErreicht;

  /// 2. Kundenreaktion — der deterministische Kundenfeedback-Satz.
  final String kundenreaktion;

  /// 3. Die drei teuersten Posten DIESES Sprints (absteigend). Leer, wenn
  /// der Sprint keine Kosten gebucht hat.
  final List<Posten> teuerste;

  /// 4. Der Trend: das Ergebnis (Einnahmen minus Kosten) je der letzten zwei
  /// Sprints VOR diesem, aeltester zuerst. Leer, wenn es noch keine zwei gibt.
  final List<int> trendErgebnisse;
  final List<String> trendBeschriftung;

  /// 5. EINE Lehre fuer die Retro.
  final String lehre;

  /// SP-03: Reviews in diesem Sprint — gefundene vs. mögliche Fehler.
  final int reviewsGefunden;
  final int reviewsGesamt;
  final List<String> reviewHinweise;

  /// SP-03: Zeile für das Sprint-Review: "Reviews: X von Y Fehlern gefunden"
  String get reviewsSatz =>
      'Reviews: $reviewsGefunden von $reviewsGesamt Fehlern gefunden';

  /// Was in diesem Sprint an Einnahmen (positiv) und Kosten (negativ) gebucht
  /// wurde — die Grundlage der Zahlen oben.
  final double einnahmen;
  final double kosten;

  double get ergebnis => einnahmen - kosten;

  const SprintReport({
    required this.firmenname,
    required this.sprintNummer,
    required this.startTag,
    required this.endTag,
    required this.sprintZiel,
    required this.fertigePunkte,
    required this.offenePunkte,
    required this.fertigeStories,
    required this.offeneStories,
    required this.zielErreicht,
    required this.kundenreaktion,
    required this.teuerste,
    required this.trendErgebnisse,
    required this.trendBeschriftung,
    required this.lehre,
    required this.einnahmen,
    required this.kosten,
    this.reviewsGefunden = 0,
    this.reviewsGesamt = 0,
    this.reviewHinweise = const [],
  });

  /// Der Trend-Satz: "besser als der vorige Sprint" / "schlechter" /
  /// "erster Sprint" — EINE Zeile, direkt lesbar.
  String get trendSatz {
    if (trendErgebnisse.length < 2) {
      return 'Erster Sprint dieser Partie — noch kein Vergleich.';
    }
    final vorher = trendErgebnisse[trendErgebnisse.length - 2];
    final jetzt = ergebnis.round();
    final diff = jetzt - vorher;
    if (diff == 0) {
      return 'Ergebnis unverändert zum letzten Sprint '
          '(${_eur(vorher.toDouble())}).';
    }
    final richtung = diff > 0 ? 'besser' : 'schlechter';
    return 'Ergebnis $richtung als im letzten Sprint '
        '(${_eur(vorher.toDouble())} -> ${_eur(jetzt.toDouble())}, '
        '${diff > 0 ? '+' : ''}${_eur(diff.toDouble())}).';
  }

  /// Das einseitige Retro-Blatt als Text (ohne Netz, ohne Personenbezug).
  /// Die UI kann das als Bild rendern; hier steht der Inhalt, Flutter-frei.
  String alsText() {
    final b = StringBuffer();
    b.writeln('Sprint-Report — $firmenname');
    b.writeln('Sprint $sprintNummer (Tag $startTag–$endTag)');
    b.writeln('');
    b.writeln('Ziel: $sprintZiel');
    b.writeln(zielErreicht ? 'Ziel erreicht.' : 'Ziel verfehlt.');
    b.writeln('Abgenommen: $fertigeStories Stories, $fertigePunkte P. '
        'Offen: $offeneStories Stories, $offenePunkte P.');
    b.writeln('');
    b.writeln('Kunde: $kundenreaktion');
    b.writeln('');
    if (teuerste.isNotEmpty) {
      b.writeln('Teuerste Posten:');
      for (final p in teuerste) {
        b.writeln('- ${p.titel}: ${_eur(p.betrag)}');
      }
      b.writeln('');
    }
    b.writeln('Code-Reviews: $reviewsSatz');
    for (final h in reviewHinweise) {
      b.writeln('- $h');
    }
    b.writeln('');
    b.writeln('Ergebnis dieses Sprints: ${_eur(ergebnis)} '
        '(Einnahmen ${_eur(einnahmen)}, Kosten ${_eur(kosten)}).');
    b.writeln('Trend: $trendSatz');
    b.writeln('');
    b.writeln('Lehre: $lehre');
    return b.toString();
  }

  Map<String, Object?> toJson() => {
        'firmenname': firmenname,
        'sprintNummer': sprintNummer,
        'startTag': startTag,
        'endTag': endTag,
        'sprintZiel': sprintZiel,
        'fertigePunkte': fertigePunkte,
        'offenePunkte': offenePunkte,
        'fertigeStories': fertigeStories,
        'offeneStories': offeneStories,
        'zielErreicht': zielErreicht,
        'kundenreaktion': kundenreaktion,
        'teuerste': [for (final p in teuerste) p.toJson()],
        'trendErgebnisse': trendErgebnisse,
        'trendBeschriftung': trendBeschriftung,
        'lehre': lehre,
        'einnahmen': einnahmen,
        'kosten': kosten,
        'reviewsGefunden': reviewsGefunden,
        'reviewsGesamt': reviewsGesamt,
        'reviewHinweise': reviewHinweise,
      };
}

/// Ein einzelnes Sprint-Ergebnis — die Zeile im Trend. Leichtgewichtig,
/// damit der Trend ueber mehrere Sprints gebildet werden kann, ohne fuer
/// jeden Sprint einen vollen [SprintReport] zu brauchen.
class SprintKennzahl {
  final int sprintNummer;
  final int startTag;
  final int endTag;

  /// Abgenommene und offene Punkte des Sprints.
  final int fertigePunkte;
  final int offenePunkte;

  /// Die Summe der Buchungen in diesem Sprint.
  final double einnahmen;
  final double kosten;

  const SprintKennzahl({
    required this.sprintNummer,
    required this.startTag,
    required this.endTag,
    required this.fertigePunkte,
    required this.offenePunkte,
    required this.einnahmen,
    required this.kosten,
  });

  double get ergebnis => einnahmen - kosten;
}

/// Baut den Sprint-Report aus den Rohdaten. Die EINE Stelle, an der aus
/// Buchungen, Review-Urteil und Sprint-Kalender ein Report wird.
///
/// Bewusst als freie Funktion mit expliziten Eingaben (nicht als Methode
/// auf [Firma]): so ist der Report headless pruefbar und die UI muss nur
/// zusammensuchen, was sie ohnehin hat.
SprintReport baueSprintReport({
  required String firmenname,
  required int sprintNummer,
  required int startTag,
  required int endTag,
  required String sprintZiel,
  required int fertigeStories,
  required int offeneStories,
  required int fertigePunkte,
  required int offenePunkte,
  required String kundenreaktion,
  required List<LedgerEntry> buchungen,
  required List<SprintKennzahl> vorherigeSprints,
  int reviewsGefunden = 0,
  int reviewsGesamt = 0,
  List<String> reviewHinweise = const [],
}) {
  // 1. Nur die Buchungen DIESES Sprints zaehlen. Der Tag entscheidet, nicht
  //    die Reihenfolge — so bleibt der Report stabil, egal wann er gebaut wird.
  final imSprint = [
    for (final b in buchungen)
      if (b.day >= startTag && b.day <= endTag) b,
  ];

  double summe(bool positiv) => imSprint
      .where((b) => positiv ? b.amount > 0 : b.amount < 0)
      .fold(0.0, (s, b) => s + b.amount.abs());

  final einnahmen = summe(true);
  final kosten = summe(false);

  // 3. Die drei teuersten Posten, nach Ursache gruppiert — sonst stuenden
  //    zehn Zeilen "Fixkosten" da statt EINEM Hebel.
  final proUrsache = <String, double>{};
  for (final b in imSprint) {
    if (b.amount >= 0) continue;
    proUrsache[b.cause] = (proUrsache[b.cause] ?? 0) + b.amount.abs();
  }
  final teuerste = [
    for (final e in proUrsache.entries)
      Posten(
          titel: e.key, erklaerung: '', betrag: e.value, quelle: 'Hauptbuch'),
  ]..sort((a, b) => b.betrag.compareTo(a.betrag));
  final topDrei = teuerste.take(3).toList();

  // 4. Trend: die Ergebnisse dieses Sprints PLUS der letzten zwei davor.
  final trend = [
    for (final k in vorherigeSprints) k.ergebnis.round(),
    (einnahmen - kosten).round(),
  ];
  final trendBeschriftung = [
    for (final k in vorherigeSprints) 'Sprint ${k.sprintNummer}',
    'Sprint $sprintNummer',
  ];

  // Das Ziel gilt als erreicht, wenn mindestens die Haelfte der gezogenen
  // Punkte abgenommen wurde. Ganz ohne gezogene Punkte (uebersprungenes
  // Planning) ist es NICHT erreicht — es wurde nichts geliefert.
  final gesamtPunkte = fertigePunkte + offenePunkte;
  final zielErreicht = gesamtPunkte > 0 && fertigePunkte * 2 >= gesamtPunkte;

  return SprintReport(
    firmenname: firmenname,
    sprintNummer: sprintNummer,
    startTag: startTag,
    endTag: endTag,
    sprintZiel: sprintZiel,
    fertigePunkte: fertigePunkte,
    offenePunkte: offenePunkte,
    fertigeStories: fertigeStories,
    offeneStories: offeneStories,
    zielErreicht: zielErreicht,
    kundenreaktion: kundenreaktion,
    teuerste: topDrei,
    trendErgebnisse: trend,
    trendBeschriftung: trendBeschriftung,
    lehre: _lehre(topDrei, zielErreicht),
    einnahmen: einnahmen,
    kosten: kosten,
    reviewsGefunden: reviewsGefunden,
    reviewsGesamt: reviewsGesamt,
    reviewHinweise: reviewHinweise,
  );
}

/// EINE Lehre aus den Zahlen — nicht behauptet, sondern aus dem groessten
/// Hebel abgeleitet. Ohne teure Posten bleibt es bei einer ehrlichen,
/// kurzen Aussage.
String _lehre(List<Posten> teuerste, bool zielErreicht) {
  if (teuerste.isEmpty) {
    return zielErreicht
        ? 'Kein Kostenhebel sichtbar — so weitermachen.'
        : 'Es wurde nichts geliefert: erstes Ziel ist ein tragfähiges '
            'Sprint-Planning.';
  }
  final groesster = teuerste.first;
  return 'Der größte Hebel war "${groesster.titel}" '
      '(${_eur(groesster.betrag)}). Genau hier ansetzen — '
      'das bringt den meisten Spielraum.';
}

String _eur(double v) =>
    '${v.toStringAsFixed(0).replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => '.')} EUR';
