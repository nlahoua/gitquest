// KI als waehlbare Team-Achse (KI-01).
//
// WARUM DIESE DATEI DER ENTSCHEIDUNG DES NUTZERS FOLGT
//   Der Nutzer hat entschieden: KI wird als TEIL DER TEAMKOSTEN modelliert.
//   Sie ist kein Werkzeug „daneben", sondern eine Kraft, die man bucht —
//   mit einem Tagessatz und einer Leistung, genau wie ein Mensch. Und der
//   Spieler WAEHLT beim Zusammenstellen des Teams eine KI-AUSRICHTUNG:
//
//     * VERSTAERKER — die KI macht das vorhandene Team schneller, aber nur
//       dort, wo jemand ihre Ergebnisse PRUEFEN kann. Sie skaliert mit der
//       Review-Kapazitaet (Senior/Architekt/Physiker). Sicher: sie macht
//       das Team nie schlechter, sie hebt es hoechstens nicht.
//     * ERSATZ — die KI soll Menschen ERSETZEN. Sie liefert eine hohe,
//       FESTE Grundleistung pro Euro — billig und schnell. ABER: ohne
//       Review-Kapazitaet im Team steigt die Nacharbeit messbar. Was
//       niemand prueft, verrottet.
//
//   Beide Kurse sind damit ECHTE Wahlen (A sicher/teuer, B billig/fragil)
//   und beide sind im Spiel durchgerechnet, nicht behauptet.
//
// WARUM DIE KI UEBER GELIEFERTE PUNKTE REIFT — NICHT UEBER ZEIT
//   Eine KI wird nicht „mit den Tagen" besser. Sie wird besser, weil sie
//   mit dem Problem gefuettert und ihre Ausgabe geprueft wird: der REIFEGRAD
//   waechst mit den GELIEFERTEN PUNKTEN, nicht mit der Uhr. Deshalb gibt es
//   hier KEINEN Timer und kein DateTime.now — nur eine reine Funktion des
//   bereits Geleisteten. Das haelt das Modul deterministisch (SIM-01).
//
//   Der Reifegrad ist ein ANTEIL (0..1) und skaliert die Grundleistung.
//   Teure Stufen und intensive Nutzung reifen SCHNELLER (sie bekommen mehr
//   Daten und mehr Pruefung), sind aber auch teurer. Das ist der Handel.
//
// WARUM ES DECKEL JE PROJEKTART GIBT
//   In der physischen Welt (Maschine, Anlage, Medizinprodukt) stossen
//   Modelle schnell an eine Grenze: Toleranzen, Safety, Zulassung lassen
//   sich nicht wegschaetzen. Der Deckel ist je Art eine andere ZAHL, keine
//   andere Regel. Software hat die hoechste Decke, das Medizinprodukt die
//   niedrigste.
//
// Determinismus (SIM-01): reine Funktionen fester Daten, kein Wuerfel.

import 'projektart.dart';
import 'vertrag.dart';

/// Die beiden KI-Ausrichtungen — die ECHTE Wahl des Spielers.
enum KiAusrichtung {
  /// Die KI VERSTAERKT das Team. Ihr Wert skaliert mit der vorhandenen
  /// Review-Kapazitaet: wer pruefen kann, holt mehr heraus. Sicher — sie
  /// macht das Team nie schlechter, ohne Review verpufft der Bonus nur.
  verstaerker(
    'Verstärker',
    'Die KI macht euer Team schneller. Sie wirkt dort, wo jemand ihre '
        'Ergebnisse prüfen kann (Senior, Architekt, Physiker): viel Prüf-'
        'Kapazität, viel Wirkung. Ohne Review verpufft der Bonus — das Team '
        'wird nie schlechter, aber auch nicht besser.',
  ),

  /// Die KI ERSETZT Menschen. Hohe, feste Grundleistung pro Euro — billig
  /// und schnell. ABER: ohne Review-Kapazitaet steigt die Nacharbeit
  /// messbar. Was niemand prueft, verrottet.
  ersatz(
    'Ersatz',
    'Die KI liefert eine hohe, feste Grundleistung für wenig Geld — billig '
        'und schnell. Aber sie arbeitet ungeprüft: ohne Review-Kapazität '
        '(Senior, Architekt, Physiker) wächst die Nacharbeit spürbar. Das '
        'billige Ergebnis zahlt ihr später nach.',
  );

  const KiAusrichtung(this.bezeichnung, this.beschreibung);

  final String bezeichnung;
  final String beschreibung;
}

/// Ein KI-Abonnement: die Ausrichtung plus die Intensitaet (Stufe).
///
/// WARUM EIN EIGENES MODELL STATT NUR DER AUSRICHTUNG
///   Die Ausrichtung allein sagt nicht, wie STARK die KI laeuft. Stufe 1
///   ist ein kleiner Assistent, Stufe 3 faehrt die Maschine fast allein.
///   Stufe 0 bedeutet ausdruecklich KEIN Abo — und genau dann muss das
///   Verhalten exakt das alte sein (siehe [istAktiv]). So ist der
///   Nullzustand kein Sonderfall, sondern die erste Stufe des Modells.
///
/// Die Obergrenzen und Preise stehen NICHT hier, sondern in [KiWerte] —
/// sie haengen an der Projektart. Das Abo kennt nur seine Stufe.
class KiAbo {
  /// Die gewaehlte Ausrichtung (Verstaerker oder Ersatz).
  final KiAusrichtung ausrichtung;

  /// Die Intensitaet: 0 = kein Abo, 1..3 = aufsteigende Stufen.
  final int stufe;

  const KiAbo(this.ausrichtung, [this.stufe = 1]);

  /// True, wenn wirklich ein Abo laeuft (Stufe > 0).
  ///
  /// Das ist der Schalter, an dem die Engine merkt, ob sich ueberhaupt
  /// etwas aendert — genau hier haengt die Zusicherung „kein Abo = altes
  /// Verhalten" (Default-Pfad).
  bool get istAktiv => stufe > 0;

  /// Die auf 0..3 begrenzte Stufe — ein Vertipper darf die Rechnung nicht
  /// sprengen, und Stufe 3 ist die hoechste.
  int get stufeBegrenzt => stufe < 0 ? 0 : (stufe > 3 ? 3 : stufe);

  /// Die Kosten PRO TAG in EUR fuer diese Stufe und Projektart.
  ///
  /// Reine Ableitung aus [tageskosten] — dieselbe Zahl, die die Engine
  /// bucht. Keine zweite Wahrheit.
  double tageskosten(Projektart art) => KiWerte.tageskosten(art, stufeBegrenzt);

  KiAbo kopieMit({KiAusrichtung? ausrichtung, int? stufe}) => KiAbo(
        ausrichtung ?? this.ausrichtung,
        stufe ?? this.stufe,
      );
}

/// Die festen KI-Zahlen je Projektart — EIN Ort fuer Obergrenze und Preis.
///
/// WARUM HIER UND NICHT IN [Projektart]
///   [Projektart] erzaehlt, was das Produkt ist. Die KI-Zahlen sind eine
///   Eigenschaft der KI in dieser Domaene, nicht des Produkts. Sie liegen
///   deshalb in diesem Modul — nachpruefbar an einer Stelle.
abstract final class KiWerte {
  /// Die OBERGRENZE der KI-Tagesleistung in Punkten — je Projektart.
  ///
  /// Das ist die Decke, gegen die [KiLeistung.leistungProTag] clamp't. Sie
  /// ist die ehrliche Aussage der Domaene: Software laesst sich weitgehend
  /// von Modellen schreiben (hohe Decke), ein Medizinprodukt nicht
  /// (niedrige Decke — Zulassung/Safety lassen sich nicht wegschaetzen).
  static double obergrenze(Projektart art) => switch (art) {
        Projektart.software => 3.0,
        Projektart.maschine => 1.4,
        Projektart.anlage => 1.2,
        Projektart.medizinprodukt => 0.9,
      };

  /// Die ABO-KOSTEN pro Tag und Stufe — je Projektart.
  ///
  /// Sie skalieren mit dem [Projektart.fixkostenFaktor], weil ein KI-Abo
  /// wie eine laufende Betriebsausgabe wirkt (Rechenzeit, Lizenzen) und
  /// damit denselben Domaenen-Aufschlag traegt wie Miete und Werkzeug.
  ///
  /// Stufe 0 kostet NICHTS — die erste Zeile ist der Default-Pfad, der
  /// jede bestehende Zahl unberuehrt laesst.
  static double tageskosten(Projektart art, int stufe) {
    final grund = switch (stufe) {
      <= 0 => 0.0,
      1 => 90.0,
      2 => 210.0,
      3 => 380.0,
      _ => 380.0,
    };
    return grund * art.fixkostenFaktor;
  }

  /// Die FESTE Grundleistung der KI in Punkten pro Tag (bei Reifegrad 0) —
  /// der Wert des [KiAusrichtung.ersatz]-Kurses auf Stufe 1.
  ///
  /// Er ist bewusst NIEDRIGER als frueher (1.2). Der SD-09-Gate-Test hat
  /// aufgedeckt, dass der Ersatz-Kurs mit 1.2 den Verstaerker in JEDER
  /// Konstellation schlug — auch mit Pruef-Kraft. Die "Falle" lag damit nicht
  /// in der Nacharbeit, sondern der billige Kurs war schlicht ueberlegen.
  /// Die hohe, feste Leistung ohne Gegenwert war ein Balance-Fehler.
  ///
  /// Jetzt liegt der Ersatz UNTER dem Verstaerker MIT Review — sein Vorteil
  /// ist der PREIS, nicht die Leistung. Die eigentliche Falle bleibt die
  /// Nacharbeit (siehe [ersatzNacharbeitProKraft]).
  static const double ersatzGrundleistungStufe1 = 0.7;

  /// Die Grundleistung des ERSTAERKER-Kurses auf Stufe 1 (bei Reifegrad 0).
  ///
  /// Sie ist niedriger als beim Ersatz — die Verstaerker-KI wirkt nicht
  /// allein, sondern durch das Team, das sie mitprueft.
  static const double verstaerkerGrundleistungStufe1 = 0.6;

  /// Der Grund-Beitrag einer Review-Kraft in Punkten pro Tag (Stufe 1).
  ///
  /// Der Verstaerker skaliert mit der Zahl der pruefenden Kraefte. Eine
  /// einzelne Pruef-Kraft bringt so viel KI-Wirkung frei.
  static const double reviewKraftBeitrag = 0.5;

  /// Die maximale Reife-Wirkung als ANTEIL auf die Grundleistung.
  ///
  /// Bei Reifegrad 1 bringt die KI das DopPELTE ihrer Grundleistung — mehr
  /// nicht. Damit ist das Wachstum begrenzt und die Obergrenze die
  /// eigentliche Schranke.
  static const double maxReifeBonus = 1.0;

  /// Wie viele GELIEFERTE PUNKTE eine Kraft auf 1.0 Reifegrad bringt.
  ///
  /// Das ist die PROJEKTLAGE, nicht die Zeit: eine kurze, kleine Aufgabe
  /// reift weniger als eine lange, grosse. Teure Stufen reifen schneller
  /// (siehe [KiLeistung._reifeTempo]).
  static const double punkteBisVollreife = 250.0;

  /// Wie stark eine fehlende Review-Kraft die Nacharbeit beim ERSATZ hebt.
  ///
  /// Sie ist die FALLE des billigen Kurses: ohne Pruefung waechst die
  /// Nacharbeit LINEAR mit Stufe und Reifegrad. Der Faktor ist die Steigung.
  ///
  /// WARUM SO HOCH (3.5):
  ///   Der Zugwert eines Ersatzes ohne Pruef-Kraft ist die gelieferte
  ///   KI-Leistung ABZUEGLICH der zusaetzlichen Nacharbeit. Bei diesem Wert
  ///   ist der Nacharbeit-Zuwachs GROESSER als die KI-Leistung — der Ersatz
  ///   ohne Review ist damit ein echter VERLUST, nicht nur ein geringerer
  ///   Gewinn. Die Bedingung dafuer ist `Faktor * Stufe * 0.3 > 1`; mit
  ///   3.5 gilt sie auf allen drei Stufen. Der SD-09-Gate-Test haelt genau
  ///   das fest.
  static const double ersatzNacharbeitProKraft = 3.5;

  /// Um diesen Anteil senkt der VERSTAERKER die Nacharbeit — je reviewende
  /// Kraft und Stufe. Ohne Review ist die Senkung exakt 0 (kein Bonus).
  static const double verstaerkerNacharbeitSenkungProKraft = 0.02;

  /// Der Deckel der Verstaerker-Senkung: mehr als dieser Anteil der
  /// Nacharbeit ist durch Pruefung nicht mehr zu holen.
  static const double verstaerkerSenkungDeckel = 0.25;
}

/// Die KI als reine Rechnung — kein Zustand, keine Zeitabhaengigkeit.
///
/// Alle Methoden sind statisch und deterministisch: dieselbe Eingabe ergibt
/// immer dieselbe Ausgabe. Der Reifegrad kommt als Argument herein (aus den
/// GELIEFERTEN PUNKTEN), die Entscheidung, wie viel davon gewaehlt wurde,
/// steckt in [stufe]. Nichts hier kennt die Uhr.
abstract final class KiLeistung {
  /// Wie viele Kraftrollen die KI pruefen koennen.
  ///
  /// Gezaehlt werden Senior, Architekt und Physiker — die Rollen, die im
  /// [RollenKatalog] die geringsten Fehleranteile tragen und die Fundamente
  /// tragen. [Rolle.istSpezialist] allein genuegt NICHT: sie schliesst auch
  /// Regulatory/HSE ein, die keine Software-Review leisten. Deshalb
  /// entscheidet die ID ueber die Eignung (siehe [kannPruefen]).
  static double reviewKapazitaet(List<Rolle> rollen) {
    var summe = 0.0;
    for (final r in rollen) {
      if (kannPruefen(r)) summe += 1.0;
    }
    return summe;
  }

  /// Ist diese Rolle eine Review-Kraft fuer die KI?
  ///
  /// Die Erkenntnis aus [Rolle.istSpezialist]: eine Fachrichtung ist nicht
  /// automatisch ein Pruefer. Ein Qualitaetsmanager prueft Prozesse und
  /// Dokumente, nicht die Ausgabe eines Modells. Nur die drei tragenden
  /// Erfahrungsrollen verstehen genug, um KI-Arbeit zu beurteilen.
  static bool kannPruefen(Rolle r) =>
      r.id == 'senior' || r.id == 'architekt' || r.id == 'physiker';

  /// Der REIFEGRAD der KI aus den bereits GELIEFERTEN Punkten — 0..1.
  ///
  /// Das ist der Kern der Nutzerentscheidung „Reifung ueber Punkte, nicht
  /// ueber Zeit": eine KI, die schon 125 P geliefert hat, ist weiter als
  /// eine, die an Tag 125 noch nichts geschafft hat. Teure Stufen reifen
  /// SCHNELLER — sie bekommen mehr Daten und mehr Rueckmeldung, also ist die
  /// Strecke bis zur Vollreife KUERZER. Deshalb DIVIDIERT das Tempo den
  /// Nenner: hoehere Stufe => kleinerer Nenner => hoehere Reife bei gleicher
  /// Punktzahl.
  ///
  /// (Testfund 2026-10-10: Meine erste Fassung MULTIPLIZIERTE den Nenner und
  /// machte damit genau das Gegenteil — Stufe 3 reifte langsamer als Stufe 1.
  /// Der Unit-Test „hoehere Stufe reift schneller" hat das aufgedeckt.)
  static double _reifeTempo(int stufe) => 0.6 + 0.2 * stufe.clamp(0, 3);

  static double reife(double geliefertePunkte, int stufe) {
    if (geliefertePunkte <= 0) return 0;
    final nenner = KiWerte.punkteBisVollreife / _reifeTempo(stufe);
    final roh = geliefertePunkte / nenner;
    return roh < 0 ? 0 : (roh > 1 ? 1 : roh);
  }

  /// Die Grundleistung in Punkten pro Tag (Reifegrad 0), je Ausrichtung
  /// und Stufe. Sie waechst LINEAR mit der Stufe.
  static double grundleistung(KiAusrichtung ausrichtung, int stufe) {
    final s = stufe.clamp(0, 3);
    if (s <= 0) return 0;
    final basis = switch (ausrichtung) {
      KiAusrichtung.verstaerker => KiWerte.verstaerkerGrundleistungStufe1,
      KiAusrichtung.ersatz => KiWerte.ersatzGrundleistungStufe1,
    };
    return basis * s;
  }

  /// Die TAGESLEISTUNG der KI in Punkten — deterministisch und gedeckelt.
  ///
  /// VERSTAERKER: skaliert mit der Review-Kapazitaet. Ohne eine pruefende
  /// Kraft ist der Beitrag EXAKT 0 — der Verstaerker verpufft, macht aber
  /// nichts kaputt (nie negativ). Mit N Kraeften waechst die Wirkung, bis
  /// die Obergrenze der Projektart greift.
  ///
  /// ERSATZ: eine feste Grundleistung mal Reifegrad-Faktor — zunaechst
  /// unabhaengig von Review. Die fehlende Pruefung schlaegt hier nicht auf
  /// die Leistung, sondern auf die [nacharbeitBei] durch.
  ///
  /// Beide Kurse enden an [KiWerte.obergrenze] — die physische Welt deckelt.
  static double leistungProTag({
    required KiAusrichtung ausrichtung,
    required int stufe,
    required List<Rolle> rollen,
    double geliefertePunkte = 0,
    required Projektart art,
  }) {
    if (stufe <= 0) return 0;
    final grund = grundleistung(ausrichtung, stufe);
    final reif = 1 + KiWerte.maxReifeBonus * reife(geliefertePunkte, stufe);
    final gedeckt = grund * reif;
    final roh = switch (ausrichtung) {
      // Der Verstaerker multipliziert mit der Review-Kapazitaet PLUS eins
      // (die KI selbst zaehlt als halbe Kraft) — ohne Review bleibt es 0.
      KiAusrichtung.verstaerker => gedeckt * (0.5 * reviewKapazitaet(rollen)),
      // Der Ersatz liefert fest, was die Stufe hergibt.
      KiAusrichtung.ersatz => gedeckt,
    };
    final deckel = KiWerte.obergrenze(art);
    return roh < 0 ? 0 : (roh > deckel ? deckel : roh);
  }

  /// Die TAGESKOSTEN des Abos — Durchreiche auf [KiWerte.tageskosten].
  static double tageskosten(Projektart art, int stufe) =>
      KiWerte.tageskosten(art, stufe);

  /// Die erwartete NACHTARBEIT der KI in Punkten pro Tag.
  ///
  /// VERSTAERKER: SENKT die Nacharbeit des Teams — aber nur so weit, wie
  /// es Review-Kapazitaet gibt. Ohne Pruef-Kraft ist die Senkung exakt 0
  /// (kein Bonus, kein Malus). Die Senkung ist gedeckelt.
  ///
  /// ERSATZ: ERHOEHT die Nacharbeit, wenn KEINE Review-Kapazitaet da ist.
  /// Die Zunahme skaliert mit Stufe und Reifegrad — wer die billige KI ohne
  /// Kontrolle laufen laesst, holt sich die Rechnung spaeter.
  ///
  /// [basisNacharbeit] ist die Nacharbeit, die das Team ohne KI haette;
  /// [teamLeistung] die Team-Tagesleistung (fuer die Gewichtung wie im
  /// [RollenKatalog.teamNacharbeit]).
  static double nacharbeitBei({
    required KiAusrichtung ausrichtung,
    required int stufe,
    required List<Rolle> rollen,
    required double teamLeistung,
    required double basisNacharbeit,
    double geliefertePunkte = 0,
    required Projektart art,
  }) {
    if (stufe <= 0 || teamLeistung <= 0) return basisNacharbeit;
    final kiLeistung = leistungProTag(
      ausrichtung: ausrichtung,
      stufe: stufe,
      rollen: rollen,
      geliefertePunkte: geliefertePunkte,
      art: art,
    );
    final review = reviewKapazitaet(rollen);
    final reif = reife(geliefertePunkte, stufe);

    switch (ausrichtung) {
      case KiAusrichtung.verstaerker:
        if (review <= 0) return basisNacharbeit; // kein Bonus ohne Pruefung
        var anteil = KiWerte.verstaerkerNacharbeitSenkungProKraft *
            review *
            stufe *
            (0.5 + 0.5 * reif);
        if (anteil > KiWerte.verstaerkerSenkungDeckel) {
          anteil = KiWerte.verstaerkerSenkungDeckel;
        }
        final gesenkt = basisNacharbeit * (1 - anteil);
        return gesenkt < 0 ? 0 : gesenkt;
      case KiAusrichtung.ersatz:
        if (review > 0) return basisNacharbeit; // geprueft = kein Aufschlag
        // Ohne Pruefung: die KI-Leistung traegt ihren Fehleranteil, der mit
        // Stufe UND Reifegrad waechst. Die gesenkte Kontrolle schlaegt voll
        // auf die Nacharbeit durch.
        final ungeprueftAnteil =
            KiWerte.ersatzNacharbeitProKraft * stufe * (0.3 + 0.7 * reif);
        return basisNacharbeit + kiLeistung * ungeprueftAnteil;
    }
  }

  /// Kurzurteil fuer die UI — was diese Wahl fuer das Team bedeutet.
  ///
  /// Es URTEILT NICHT und VERBIETET NICHT (Haltung wie in [Teamwahl]):
  /// es beschreibt den TRADE-OFF, damit die Wahl eine informierte ist.
  static String urteil({
    required KiAusrichtung ausrichtung,
    required int stufe,
    required List<Rolle> rollen,
  }) {
    if (stufe <= 0) return 'Kein KI-Abo. Das Team arbeitet wie bisher.';
    final review = reviewKapazitaet(rollen);
    switch (ausrichtung) {
      case KiAusrichtung.verstaerker:
        if (review <= 0) {
          return 'Verstärker ohne prüfende Kraft: die KI wirkt nicht. '
              'Ein Senior, Architekt oder Physiker holt sie erst ins Spiel.';
        }
        return 'Verstärker wirkt: $review Prüf-Kraft/Kräfte tragen die '
            'KI. Sicher — das Team wird nie schlechter.';
      case KiAusrichtung.ersatz:
        if (review <= 0) {
          return 'Ersatz ohne Review: billig und schnell — aber die '
              'Nacharbeit wächst ungeprüft. Ein Prüfer fehlt.';
        }
        return 'Ersatz mit Review ($review Prüf-Kraft/Kräfte): schnell und '
            'kontrolliert. Die Nacharbeit bleibt im Team.';
    }
  }
}
