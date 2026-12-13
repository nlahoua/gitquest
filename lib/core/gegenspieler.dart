// SD-05 — Rivale und Kunde als GEGENSPIELER (Review 3).
//
// WARUM DIESE DATEI GIBT (Anforderung „wie SP-05 aus Review 2"):
//   Der Rivale aus [spiel_dynamik.dart] war bisher nur eine stille
//   Kapitalkurve — er war auf dem Hauptbildschirm unsichtbar und reagierte
//   auf NICHTS. Der Kunde redete nur ueber Meilensteine, hatte aber keine
//   LAUNE, die man ihm ansieht. Beides macht aus einer Buchhaltung erst ein
//   Spiel: es gibt einen Gegner, der mitzieht, und einen Auftraggeber, der
//   zufriedener oder ungeduldiger wird.
//
//   Diese Datei baut die beiden FEHLENDEN Teile als reinen, headless
//   pruefbaren Kern:
//
//     * [Kundenlaune] — ein Kernwert 0..100, der AUS DEN ENTSCHEIDUNGEN des
//       Spielers und dem beobachtbaren Zustand (Tempo, Handwerk, Ruf)
//       abgeleitet wird. Die Laune traegt eine SPRECHBLASE: einen Satz, den
//       der Kunde sagt. Kein Wuerfel, kein DateTime — dieselbe Lage ergibt
//       denselben Satz (SIM-01).
//     * [MarktRennen] — das RENNEN ums Release. Der Rivale hat ein eigenes
//       Release-Datum; wer zuerst liefert, bekommt den Markt-Bonus. Wer
//       spaeter kommt, verliert ihn. Das ist die Antwort auf „Rivale mit
//       eigenem Release-Datum und Markt-Bonus fuer den Ersten".
//
//   Der Rivale selbst (Kapitalkurve, Bestenliste) bleibt in
//   [spiel_dynamik.dart] — hier wird er nur BENUTZT, nicht dupliziert.
//
// REINES Dart (keine Flutter-Abhaengigkeit) — headless testbar.

import 'dart:math';

import 'format.dart';
import 'spiel_dynamik.dart';

// ---------------------------------------------------------------------------
// Kundenlaune
// ---------------------------------------------------------------------------

/// Die Stufe der Kundenlaune — grob genug, um sie an einem Gesicht/einer
/// Sprechblase abzulesen, fein genug, um eine Richtung zu zeigen.
enum LauneStufe {
  /// Der Kunde ist begeistert — er redet von Folgeauftraegen.
  begeistert,

  /// Der Kunde ist zufrieden — das Projekt laeuft nach Plan.
  zufrieden,

  /// Der Kunde wird ungeduldig — es gibt erste Zweifel.
  ungeduldig,

  /// Der Kunde ist veraerergert — er droht mit Konsequenzen.
  veraergert;

  /// Der kurze Anzeigename.
  String get bezeichnung => switch (this) {
        LauneStufe.begeistert => 'Begeistert',
        LauneStufe.zufrieden => 'Zufrieden',
        LauneStufe.ungeduldig => 'Ungeduldig',
        LauneStufe.veraergert => 'Verärgert',
      };
}

/// Die Kundenlaune: EIN Kernwert 0..100 samt Stufe und Sprechblase.
///
/// WARUM EIN EIGENER WERTETYP (und keine Methode an [Firma]):
///   Die Ansicht soll die Laune zeigen, ohne die ganze [Firma] zu kennen —
///   und ein Test soll die Ableitung pruefen koennen, ohne eine Engine zu
///   bauen. Deshalb ist die Laune ein kleiner, reiner Wert, der aus ein paar
///   beobachtbaren Zahlen ENTSTEHT ([Kundenlaune.ausLage]).
class Kundenlaune {
  /// 0..100 — die Laune. 50 ist der Startpunkt (neutral).
  final int wert;

  /// Die abgeleitete Stufe (fuer Farbe/Icon).
  final LauneStufe stufe;

  const Kundenlaune._(this.wert, this.stufe);

  /// Der neutrale Startwert.
  static const Kundenlaune start = Kundenlaune._(50, LauneStufe.zufrieden);

  /// Die Laune aus der LAGE ableiten — deterministisch und erklaerbar.
  ///
  /// Die Faktoren sind bewusst alle SICHTBAR und vom Spieler beeinflussbar;
  /// keiner ist ein Wuerfel:
  ///
  ///  * [erfuellteZusagen] heben die Laune — wer liefert, was er verspricht,
  ///    hat einen guten Kunden. Jede gehaltene Zusage ist 12 Punkte.
  ///  * [gerisseneZusagen] senken sie — jede gebrochene Zusage kostet 18.
  ///    Ein Bruch wiegt schwerer als ein Erfolg, weil Kunden sich an das
  ///    Versaeumnis erinnern, nicht an die puenktliche Routine.
  ///  * [verzugTage] senkt sie mild und linear — der Kunde spuert die Zeit.
  ///  * [qualitaet] ueber/unter 60 verschiebt sie: gute Handwerksarbeit
  ///    stimmt zufrieden, Schrott veraergert.
  ///  * [guteEntscheidungen] sind die vom Spieler GETROFFENEN guten
  ///    Entscheidungen (Kunde gepflegt, Qualitaet gewaehlt): jede +6.
  ///  * [schlechteEntscheidungen] (Bug ausgesessen, Review ueberflogen):
  ///    jede -8.
  ///
  /// Der Wert wird auf 0..100 geklemmt. Die Ableitung ist damit eine reine
  /// Funktion ihrer Eingaben (SIM-01).
  factory Kundenlaune.ausLage({
    int erfuellteZusagen = 0,
    int gerisseneZusagen = 0,
    int verzugTage = 0,
    double qualitaet = 60,
    int guteEntscheidungen = 0,
    int schlechteEntscheidungen = 0,
  }) {
    var v = 50.0;
    v += erfuellteZusagen * 12.0;
    v -= gerisseneZusagen * 18.0;
    v -= verzugTage * 0.5;
    v += (qualitaet - 60) * 0.4;
    v += guteEntscheidungen * 6.0;
    v -= schlechteEntscheidungen * 8.0;
    final gedeckt = v.clamp(0.0, 100.0).round();
    return Kundenlaune._(gedeckt, stufeFuer(gedeckt));
  }

  /// Die Stufe zu einem Wert: die Schwellen sind fest und sichtbar.
  static LauneStufe stufeFuer(int wert) {
    if (wert >= 75) return LauneStufe.begeistert;
    if (wert >= 50) return LauneStufe.zufrieden;
    if (wert >= 25) return LauneStufe.ungeduldig;
    return LauneStufe.veraergert;
  }

  /// Ist der Kunde mit dieser Laune (noch) auf unserer Seite?
  bool get wohlgesinnt => wert >= 50;

  /// Die SPRECHBLASE — was der Kunde in dieser Laune sagt.
  ///
  /// Bewusst mehrere Varianten je Stufe, ausgewaehlt ueber eine kleine,
  /// deterministische Streuung: derselbe Wert ergibt denselben Satz, aber
  /// der Text wirkt nicht bei jeder Zahl gleich (SIM-01).
  String sprechblase() {
    final optionen = switch (stufe) {
      LauneStufe.begeistert => const [
          'Genau so habe ich mir das vorgestellt — stark!',
          'Das erzähle ich weiter. Weiter so!',
          'Wenn das so bleibt, machen wir das nächste Projekt zusammen.',
        ],
      LauneStufe.zufrieden => const [
          'Läuft. Ich schaue mir das regelmäßig an.',
          'Im Plan, das passt. Bleibt dran.',
          'Noch keine Beschwerden — gutes Zeichen.',
        ],
      LauneStufe.ungeduldig => const [
          'Wie lange dauert das denn noch?',
          'Ich höre immer wieder von Terminen … sehe aber wenig.',
          'So langsam brauche ich etwas Vorzeigbares.',
        ],
      LauneStufe.veraergert => const [
          'So kann ich das nicht abnehmen — wir müssen reden.',
          'Ich überlege, ob wir hier richtig aufgehoben sind.',
          'Versprochene Termine sind keine Wünsche.',
        ],
    };
    return optionen[wert % optionen.length];
  }

  /// Der Sprechblasen-Text ohne den Zufall der Variantenwahl — genau eine
  /// Fassung je Stufe, fuer stabile Tests und Guards.
  String sprechblaseFuerStufe() => switch (stufe) {
        LauneStufe.begeistert =>
          'Genau so habe ich mir das vorgestellt — stark!',
        LauneStufe.zufrieden => 'Läuft. Ich schaue mir das regelmäßig an.',
        LauneStufe.ungeduldig => 'Wie lange dauert das denn noch?',
        LauneStufe.veraergert =>
          'So kann ich das nicht abnehmen — wir müssen reden.',
      };

  /// Ein Delta wie „der Kunde reagiert auf eine Entscheidung" — als reine
  /// Zahl, damit ein Test die REAKTION messen kann.
  Kundenlaune mitDelta(int delta) {
    final neu = (wert + delta).clamp(0, 100);
    return Kundenlaune._(neu, stufeFuer(neu));
  }

  @override
  String toString() => 'Kundenlaune($wert, ${stufe.bezeichnung})';
}

// ---------------------------------------------------------------------------
// Markt-Rennen ums Release
// ---------------------------------------------------------------------------

/// Das Ergebnis des Rennens ums Release.
class MarktErgebnis {
  /// Wer war zuerst? true = der Spieler.
  final bool spielerZuerst;

  /// Der Markt-Bonus in EUR — dem ERSTEN. 0, wenn der Rivale zuerst war.
  final double bonusFuerSpieler;

  /// Um wie viele Tage der Rivale frueher/spaeter dran war (positiv = der
  /// Rivale war spaeter, also der Spieler zuerst).
  final int vorsprungTage;

  const MarktErgebnis({
    required this.spielerZuerst,
    required this.bonusFuerSpieler,
    required this.vorsprungTage,
  });
}

/// Der Rivale MIT eigenem Release-Datum — das Rennen, nicht nur die Kurve.
///
/// WARUM EIN EIGENES RELEASE-DATUM:
///   Eine Kapitalkurve allein ist kein Gegner — man kann sie ignorieren. Der
///   Rivale wird erst dadurch ein Gegenspieler, dass er das GLEICHE Ziel hat:
///   zuerst am Markt sein. Sein [releaseTag] ist eine feste Zusage, kein
///   Zufall. Der Spieler kennt sie und kann planen: frueher liefern heisst
///   den Bonus holen.
class MarktRennen {
  /// Die Kapitalkurve des Rivalen (aus [spiel_dynamik.dart]).
  final Rivale rivale;

  /// Der Tag, an dem der Rivale sein Produkt auf den Markt bringt.
  final int releaseTag;

  /// Der Markt-Bonus in EUR fuer den ERSTEN, der liefert. Der zweite bekommt
  /// nichts davon — er teilt sich den Markt mit einem, der schon da ist.
  final double marktBonus;

  const MarktRennen({
    required this.rivale,
    required this.releaseTag,
    this.marktBonus = 5000,
  });

  /// Der Standard-Rivale als [MarktRennen] — dieselbe Firma wie im
  /// Dynamik-Kern, mit einem festen Release-Datum.
  ///
  /// Das Datum liegt bewusst auf dem GEPLANTEN Projekthorizont (hier Tag 80):
  /// der Rivale ist nicht unschlagbar, aber man muss sich beeilen.
  static MarktRennen standard({int releaseTag = 80}) => MarktRennen(
        rivale: const Rivale(
          name: 'Konkurrenz GmbH',
          startKapital: 10000,
          wachstumProTag: 200,
        ),
        releaseTag: releaseTag,
      );

  /// Das Ergebnis, wenn der Spieler an [spielerReleaseTag] liefert.
  ///
  /// Deterministisch: nur der Vergleich der beiden Tage zaehlt. Wer an
  /// DEMSELBEN Tag liefert wie der Rivale, liefert nicht „zuerst" — der
  /// Bonus geht an den, der frueher da ist, und bei Gleichstand an den
  /// Rivalen (der Spieler braucht einen echten Vorsprung).
  MarktErgebnis auswerten(int spielerReleaseTag) {
    final zuerst = spielerReleaseTag < releaseTag;
    final vorsprung = releaseTag - spielerReleaseTag;
    return MarktErgebnis(
      spielerZuerst: zuerst,
      bonusFuerSpieler: zuerst ? marktBonus : 0,
      vorsprungTage: vorsprung,
    );
  }

  /// Der Rivale als Kapitalvergleich an Tag [tag] — durchgereicht an die
  /// Bestenliste aus [spiel_dynamik.dart] (keine zweite Rechnung).
  Bestenliste vergleiche({required double spieler, required int tag}) =>
      Bestenliste.vergleiche(spieler: spieler, rivale: rivale, tag: tag);

  /// Die Platzierung des Spielers (1 = vorne) an [tag].
  int platzierung({required double spieler, required int tag}) =>
      vergleiche(spieler: spieler, tag: tag).platz;

  /// Ein Balken-Anteil 0..1 fuer die Anzeige: das Verhaeltnis Spieler zu
  /// Rivale an [tag]. Genau 0.5 heisst Gleichstand.
  ///
  /// Rein rechnerisch, kein Zufall — die Ansicht malt den Balken daraus.
  double balkenAnteil({required double spieler, required int tag}) {
    final rival = rivale.kapitalAn(tag);
    final summe = spieler + rival;
    if (summe <= 0) return 0.5;
    return (spieler / summe).clamp(0.0, 1.0);
  }

  /// Der Vorsprung/Rueckstand in EUR an [tag] (positiv = der Spieler fuehrt).
  double vorsprungEur({required double spieler, required int tag}) =>
      spieler - rivale.kapitalAn(tag);

  /// Der Wert des Rivalen an [tag] in EUR.
  double rivaleWertAm(int tag) => rivale.kapitalAn(tag);

  /// Wie viele Tage hat der Spieler noch, um den Bonus zu holen? (0 = heute
  /// letzte Chance, null = schon zu spaet — der Rivale war schneller.)
  int? tageBisMarkt(int heute) {
    if (heute >= releaseTag) return null;
    return releaseTag - heute;
  }

  /// Ist der Markt-Bonus noch zu holen?
  bool bonusNochZuHolen(int heute) => heute < releaseTag;

  /// Der Hinweis-Text fuer den Hauptbildschirm (deterministisch).
  String marktHinweis(int heute) {
    final rest = tageBisMarkt(heute);
    if (rest == null) {
      return '${rivale.name} ist auf dem Markt — der Bonus ist weg.';
    }
    return '${rivale.name} liefert an Tag $releaseTag '
        '(noch $rest Tage) — wer zuerst liefert, bekommt '
        '${formatGeld(marktBonus)} Markt-Bonus.';
  }
}

/// Eine kleine, deterministische Streuung fuer Anzeigevarianten.
///
/// WARUM HIER UND NICHT `Random()`: ein ungeseedetes Random waere ein
/// SIM-01-Verstoss (das Bild wuerde bei jedem Aufbau springen und ein Test
/// waere nicht reproduzierbar). Diese Funktion ist eine reine Abbildung von
/// [wert] auf einen Index — gleiche Eingabe, gleiches Ergebnis.
int stabilerIndex(int wert, int anzahl) {
  if (anzahl <= 0) return 0;
  // Stand 2026-10-11: `max` nur importiert, damit die Ableitung nicht
  // versehentlich negativ wird, falls jemand [wert] negativ uebergibt.
  return max(0, wert) % anzahl;
}
