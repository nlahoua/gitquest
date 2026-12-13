// Das Team als Zustand ueber Zeit — nicht als Katalog.
//
// WARUM DIESE DATEI DER WICHTIGSTE TEIL DER ROLLEN-Lektion IST:
// Eine Rollenliste (vertrag.dart) sagt, was eine Stunde KOSTET. Sie sagt
// nicht, was eine Stunde LEISTET — und schon gar nicht, was ein WECHSEL
// kostet. Genau da liegt die Illusion, die dieses Modul ausrechnet:
//
//   Ein Praktikant kostet 18 EUR/h und ist damit 65% billiger als ein
//   Entwickler. Aber:
//     * er leistet 0,8 P/Tag statt 2,4,
//     * er macht 18% Fehler statt 8%,
//     * er braucht 12 Tage Einarbeitung,
//     * und er GEHT nach kurzer Zeit — dann faengt die Einarbeitung
//       von vorne an.
//
// Wer billig einstellt und oft tauscht, zahlt denselben Satz drei- bis
// viermal. Dieses Modul rechnet das aus, statt es zu behaupten.
//
// DETERMINISMUS (SIM-01): Einarbeitung und Verweildauer sind FESTE
// Daten je Rolle — kein Wuerfel. Ein Wechsel passiert an einem
// berechenbaren Tag, nicht an einem zufaelligen.

import 'ki.dart';
import 'projektart.dart';
import 'vertrag.dart';

/// Wie lange ein Wechsel dauert und was er kostet.
///
/// Der Neue kennt den Code nicht. Diese Kosten sind NICHT sichtbar in
/// einem Stundensatz — sie sind der Grund, warum ein fluktuierendes
/// Team teurer ist, obwohl jede einzelne Stunde billiger war.
class Einarbeitung {
  const Einarbeitung({
    required this.tage,
    required this.leistungsAnteil,
  });

  /// Wie viele Tage der Neue nur mitlesen, fragen und suchen verbringt.
  final int tage;

  /// Welchen Anteil seiner spaeteren Leistung er in dieser Zeit bringt.
  /// 0,35 heisst: er schafft gut ein Drittel.
  final double leistungsAnteil;

  /// Die verlorenen Punkte gegenueber einem sofort voll leistenden
  /// Mitarbeiter — das ist die Rechnung, die niemand aufstellt.
  double verlorenePunkte(double punkteProTag) =>
      punkteProTag * tage * (1 - leistungsAnteil);

  /// Die bezahlten, aber verlorenen Arbeitsstunden (8h/Tag).
  double verloreneStunden() => tage * 8 * (1 - leistungsAnteil);
}

/// Ein Teammitglied mit Lebenslauf: wann es kam, wann es geht.
class Mitglied {
  const Mitglied({
    required this.rolle,
    required this.eintrittTag,
    this.austrittTag,
    this.einarbeitung = const Einarbeitung(tage: 8, leistungsAnteil: 0.4),
  });

  final Rolle rolle;
  final int eintrittTag;

  /// Null heisst: bleibt bis zum Ende — die stabile Kraft.
  final int? austrittTag;

  final Einarbeitung einarbeitung;

  bool istAmTag(int tag) =>
      tag >= eintrittTag && (austrittTag == null || tag < austrittTag!);

  /// Ist die Person an diesem Tag noch in der Einarbeitung?
  bool inEinarbeitung(int tag) =>
      istAmTag(tag) && tag < eintrittTag + einarbeitung.tage;

  /// Was diese Person an einem Tag leistet — mit Einarbeitungsabzug.
  double leistungAmTag(int tag) {
    if (!istAmTag(tag)) return 0;
    if (inEinarbeitung(tag)) {
      return rolle.punkteProTag * einarbeitung.leistungsAnteil;
    }
    return rolle.punkteProTag;
  }

  /// Verlaesst diese Person das Team vor dem Projektende?
  bool get wechselt => austrittTag != null;

  /// Wie viele Tage die Person im Projekt war (bis [bisTag]).
  int anwesenheitBis(int bisTag) {
    final ende =
        austrittTag == null || austrittTag! > bisTag ? bisTag : austrittTag!;
    return (ende - eintrittTag).clamp(0, bisTag);
  }
}

/// Das Team: die Besetzung ueber die gesamte Projektzeit.
///
/// [mitglieder] enthaelt ALLE Personen, auch die Nachfolger. Aus dieser
/// Liste wird zu jedem Tag die tatsaechliche Leistung gerechnet — nicht
/// aus einem Durchschnitt, der einen Wechsel verschweigt.
class Team {
  const Team({
    required this.mitglieder,
    required this.projektTage,
    this.stundenProPunkt = 8.0,
    this.ki,
    this.kiGeliefertePunkte = 0,
  });

  final List<Mitglied> mitglieder;
  final int projektTage;
  final double stundenProPunkt;

  /// Das optionale KI-Abo (KI-01).
  ///
  /// WARUM DAS HIER STEHT UND NICHT BEI DER PROJEKTART:
  ///   Der Nutzer hat entschieden, die KI als TEIL DER TEAMKOSTEN zu
  ///   modellieren. Sie gehoert damit genau dorthin, wo auch die Menschen
  ///   stehen: in die Besetzung. `null` (Default) heisst KEIN Abo — und
  ///   dann ist jede bestehende Kennzahl exakt wie zuvor. Das ist die
  ///   Zusicherung, an der die alten Tests haengen.
  final KiAbo? ki;

  /// Die bereits GELIEFERTEN Punkte fuer die KI-Reifung (KI-01).
  ///
  /// Reifung geschieht ueber Punkte, nicht ueber Zeit: wer der KI mehr
  /// gelieferte Arbeit fuettert, hat eine reifere KI. Dieser Wert wird
  /// hereingereicht (die Engine kennt den Spielstand), damit das Team
  /// selbst zeitlos bleibt.
  final double kiGeliefertePunkte;

  /// Ist ein AKTIVES KI-Abo gesetzt? Stufe 0 zaehlt als „kein Abo" —
  /// so bleibt der Nullzustand ein einziger, klarer Pfad.
  bool get hatKi => ki != null && ki!.istAktiv;

  /// Alle Eintritts- und Austrittstage — die Ereignisse des Teams.
  List<int> get ereignisTage {
    final tage = <int>{};
    for (final m in mitglieder) {
      tage.add(m.eintrittTag);
      if (m.austrittTag != null) tage.add(m.austrittTag!);
    }
    return tage.toList()..sort();
  }

  /// Wie viele Personen an einem Tag da sind.
  int koepfeAm(int tag) => mitglieder.where((m) => m.istAmTag(tag)).length;

  /// Wer an einem Tag in der Einarbeitung steckt.
  int inEinarbeitungAm(int tag) =>
      mitglieder.where((m) => m.inEinarbeitung(tag)).length;

  /// Die TAGESLEISTUNG — echt gerechnet, nicht gemittelt.
  ///
  /// Genau hier sieht man den Unterschied: Ein stabiles Senior-Team
  /// liefert an jedem Tag dieselbe Zahl. Ein Wechselteam bricht an
  /// jedem Wechsel ein, weil der Neue erst suchen muss.
  double leistungAmTag(int tag) =>
      mitglieder.fold(0.0, (s, m) => s + m.leistungAmTag(tag));

  /// Die Gesamtleistung ueber die ganze Projektzeit in Punkten.
  double get gesamtPunkte {
    var summe = 0.0;
    for (var t = 0; t < projektTage; t++) {
      summe += leistungAmTag(t);
    }
    return summe;
  }

  /// Die reine Nennleistung, wenn niemand eingearbeitet werden muesste
  /// und niemand ginge — der Wert, den ein Stundensatz verspricht.
  double get nennLeistung {
    var summe = 0.0;
    for (var t = 0; t < projektTage; t++) {
      for (final m in mitglieder) {
        if (m.istAmTag(t)) summe += m.rolle.punkteProTag;
      }
    }
    return summe;
  }

  /// Der Leistungsverlust durch Einarbeitung und Wechsel.
  double get leistungsVerlust => nennLeistung - gesamtPunkte;

  /// Der Verlust als Anteil der Nennleistung.
  double get verlustAnteil =>
      nennLeistung <= 0 ? 0 : leistungsVerlust / nennLeistung;

  /// Alle Personen, die ueber die Projektzeit im Team waren.
  List<Rolle> get alleRollen =>
      mitglieder.map((m) => m.rolle).toList(growable: false);

  /// Wie oft jemand geht — die Fluktuationszahl.
  int get wechselAnzahl => mitglieder.where((m) => m.wechselt).length;

  /// Die Personalkosten ueber die ganze Projektzeit.
  ///
  /// Bezahlt wird ANWESENHEIT, nicht Leistung — und genau deshalb kann
  /// ein Wechsel teuer sein: der Neue wird in der Einarbeitung voll
  /// bezahlt und liefert ein Drittel.
  double get personalkosten {
    var summe = 0.0;
    for (final m in mitglieder) {
      final tage = m.anwesenheitBis(projektTage);
      summe += tage * 8 * m.rolle.stundensatz;
    }
    return summe;
  }

  /// Kosten je wirklich geleistetem Punkt — der ehrliche Vergleichswert.
  ///
  /// BEWUSST UNVERAENDERT (KI-01): Hier stecken NUR die Personalkosten.
  /// Die KI bekommt ihre eigene, klar benannte Kennzahl [euroProPunktMitKi] —
  /// so bricht die Einfuehrung der KI keine bestehende Semantik und keine
  /// bestehende Zahl. Wer den KI-Anteil sehen will, nimmt die neue Kennzahl.
  double get euroProPunkt =>
      gesamtPunkte <= 0 ? double.infinity : personalkosten / gesamtPunkte;

  /// Die erwartete Nacharbeit ueber die Projektzeit.
  double get nacharbeitPunkte {
    var summe = 0.0;
    for (var t = 0; t < projektTage; t++) {
      for (final m in mitglieder) {
        summe += m.leistungAmTag(t) * m.rolle.fehlerAnteil;
      }
    }
    return summe;
  }

  /// Die Nacharbeit der ersten Tage ist teurer: sie verwaist, wenn die
  /// Person geht, bevor sie korrigiert wurde.
  double get verwaisteNacharbeit {
    var summe = 0.0;
    for (final m in mitglieder) {
      if (!m.wechselt) continue;
      final fehler = m.leistungAmTag(m.eintrittTag) * m.rolle.fehlerAnteil;
      summe += fehler * m.einarbeitung.tage;
    }
    return summe;
  }

  // --- KI als eigene Zeile der Teamrechnung (KI-01) ---------------------
  //
  // Alle folgenden Getter sind ADDITIV: ohne Abo (ki == null oder Stufe 0)
  // liefern sie 0 bzw. exakt die alten Werte. Kein bestehender Getter wird
  // in seiner Bedeutung angetastet.

  /// Die KI-Leistung an einem Tag in Punkten (0 ohne Abo bzw. ohne Wirkung).
  double get kiLeistungProTag {
    final a = ki;
    if (a == null || !a.istAktiv) return 0;
    return KiLeistung.leistungProTag(
      ausrichtung: a.ausrichtung,
      stufe: a.stufe,
      rollen: alleRollen,
      geliefertePunkte: kiGeliefertePunkte,
      art: kiProjektart,
    );
  }

  /// Die KI-Kosten ueber die ganze Projektzeit in EUR.
  ///
  /// Sie ist die neue eigene ZEILE in der Teamrechnung: der Ersatz verwandelt
  /// Personalkosten in Abo-Kosten, der Verstaerker ergaenzt sie. Ohne Abo 0.
  double get kiKosten {
    final a = ki;
    if (a == null || !a.istAktiv) return 0;
    return a.tageskosten(kiProjektart) * projektTage;
  }

  /// Die GESAMTKOSTEN des Teams: Personal plus KI-Abo.
  ///
  /// Neue, klar benannte Sicht — [personalkosten] bleibt die reine
  /// Personalzeile. Ohne Abo sind beide identisch.
  double get gesamtkosten => personalkosten + kiKosten;

  /// Der ehrliche Vergleichswert MIT KI: Gesamtkosten je tatsaechlich
  /// geleistetem Punkt — inklusive des KI-Beitrags zur Leistung.
  ///
  /// Er ist die erweiterte Kennzahl, die [euroProPunkt] NICHT ersetzt:
  /// wer nur die Menschen rechnen will, nimmt [euroProPunkt]; wer die
  /// gebuchte KI mitzaehlen will, nimmt diese hier.
  double get euroProPunktMitKi {
    final gesamt = gesamtPunkte + kiBeitragPunkte;
    if (gesamt <= 0) return double.infinity;
    return gesamtkosten / gesamt;
  }

  /// Die gesamte KI-Leistung ueber die Projektzeit in Punkten.
  double get kiBeitragPunkte => kiLeistungProTag * projektTage;

  /// Die Nacharbeit des Teams MIT dem KI-Einfluss (KI-01).
  ///
  /// Ohne Abo exakt [nacharbeitPunkte] — die KI-Nacharbeit entfaellt dann.
  /// Mit Abo kommt die KI-Nacharbeit als TAGESsumme hinzu: der Verstaerker
  /// senkt sie (bei Review), der Ersatz hebt sie (ohne Review).
  double get nacharbeitPunkteMitKi {
    final a = ki;
    if (a == null || !a.istAktiv) return nacharbeitPunkte;
    final tage = projektTage <= 0 ? 1 : projektTage;
    final tagesLeistungMenschen = gesamtPunkte / tage;
    final basisTagesNacharbeit = nacharbeitPunkte / tage;
    final mitKi = KiLeistung.nacharbeitBei(
      ausrichtung: a.ausrichtung,
      stufe: a.stufe,
      rollen: alleRollen,
      teamLeistung: tagesLeistungMenschen,
      basisNacharbeit: basisTagesNacharbeit,
      geliefertePunkte: kiGeliefertePunkte,
      art: kiProjektart,
    );
    return mitKi * tage;
  }

  /// Die Projektart fuer die KI-Tabelle.
  ///
  /// Das Team kennt die Projektart nicht (sie kommt aus der Besetzung/UI).
  /// Wir leiten sie aus den Spezialisten ab — dieselbe Regel wie in
  /// [Teamwahl._artAus] — und fallen auf Software zurueck. Die UI, die die
  /// Art kennt, ruft die KI-Funktionen direkt mit der echten Art auf.
  /// (KI-02: oeffentlich, weil die Analyse-Schicht [KiWirkung]/[KiDurchsatz]
  /// dieselbe Art braucht — sonst muesste sie die Heuristik nachbauen und
  /// es gaebe eine zweite Wahrheit.)
  Projektart get kiProjektart {
    for (final r in alleRollen) {
      switch (r.fuerProjektart) {
        case 'maschine':
          return Projektart.maschine;
        case 'anlage':
          return Projektart.anlage;
        case 'medizinprodukt':
          return Projektart.medizinprodukt;
      }
    }
    return Projektart.software;
  }

  /// Der Kurs, den das Team im Vertrag vertritt (Durchschnittssatz).
  double get satz => RollenKatalog.durchschnittsSatz(alleRollen);

  /// Kurzurteil: was diese Besetzung bedeutet.
  String urteil() {
    if (wechselAnzahl == 0 && leistungsVerlust == 0) {
      return 'Stabil. Jede Stunde ist produktiv, niemand muss eingelernt '
          'werden. Dafür war das Team teuer.';
    }
    if (verlustAnteil < 0.12) {
      return 'Geringe Fluktuation. Ein Wechsel, kurze Einarbeitung — '
          'verkraftbar.';
    }
    if (verlustAnteil < 0.25) {
      return 'Spürbare Fluktuation: '
          '${(verlustAnteil * 100).toStringAsFixed(0)}% der Leistung gehen '
          'an Einarbeitung. Die Ersparnis beim Satz ist kleiner, als sie '
          'aussieht.';
    }
    return 'Zerfasertes Team: ${(verlustAnteil * 100).toStringAsFixed(0)}% '
        'der Nennleistung gehen verloren. Der billige Satz war die '
        'teuerste Entscheidung.';
  }
}

/// Die drei Strategien, die ein Projektleiter wirklich hat.
///
/// Sie sind nicht als "gut/schlecht" gedacht, sondern als drei Kurse, die
/// man durchrechnen kann — und jede hat einen anderen blinden Fleck.
enum Teamstrategie {
  stabil(
      'Stabil',
      'Wenige, erfahrene Kräfte, die bis zum Ende bleiben. '
          'Hoch bezahlt, nie eingelernt — und der einzige Kurs ohne Wechsel.'),
  realistisch(
      'Realistisch',
      'Ein Kern aus zwei Erfahrenen, dazu eine '
          'günstige Kraft, die einmal wechselt. So laufen echte Projekte.'),
  billig(
      'Billig & fluktuierend',
      'Viele günstige Kräfte mit kurzer '
          'Verweildauer. Sieht billig aus — die Einarbeitung zahlt man '
          'jedes Mal neu.');

  const Teamstrategie(this.bezeichnung, this.beschreibung);

  final String bezeichnung;
  final String beschreibung;
}

/// Baut die drei Teamstrategien fuer eine Projektart — als REALE
/// Besetzungen mit Eintritt, Austritt und Einarbeitung.
class Teamkatalog {
  /// Einarbeitungszeiten je Rolle: Erfahrung verkürzt sie.
  static Einarbeitung einarbeitungFuer(Rolle r) => switch (r.id) {
        'physiker' ||
        'architekt' ||
        'senior' =>
          const Einarbeitung(tage: 3, leistungsAnteil: 0.7),
        'testlead' ||
        'elektro' ||
        'maschinenbau' ||
        'regulatory' ||
        'qualitaetsmanagement' ||
        'klinischer-nachweis' =>
          const Einarbeitung(tage: 5, leistungsAnteil: 0.6),
        'entwickler' ||
        'werkstudent' =>
          const Einarbeitung(tage: 8, leistungsAnteil: 0.5),
        'junior' => const Einarbeitung(tage: 12, leistungsAnteil: 0.4),
        _ => const Einarbeitung(tage: 15, leistungsAnteil: 0.3),
      };

  /// Wie lange jemand typischerweise bleibt — je billiger, desto
  /// kuerzer. Der Praktikant ist nach einem Praktikum wieder weg.
  static int? verweildauerFuer(Rolle r) => switch (r.id) {
        'praktikant' => 25,
        'werkstudent' => 40,
        'junior' => 55,
        _ => null, // bleibt bis zum Projektende
      };

  static Mitglied besetzung(Rolle r, int projektTage, {int eintritt = 0}) {
    final verweildauer = verweildauerFuer(r);
    return Mitglied(
      rolle: r,
      eintrittTag: eintritt,
      austrittTag: verweildauer == null
          ? null
          : (eintritt + verweildauer).clamp(0, projektTage),
      einarbeitung: einarbeitungFuer(r),
    );
  }

  /// Die drei Strategien als konkrete Teams.
  static Team fuer(
    Teamstrategie strategie,
    Projektart art, {
    required int projektTage,
  }) {
    final spezialist = switch (art) {
      Projektart.software => RollenKatalog.nachId('entwickler'),
      Projektart.maschine => RollenKatalog.nachId('maschinenbau'),
      Projektart.anlage => RollenKatalog.nachId('verfahrenstechniker'),
      Projektart.medizinprodukt => RollenKatalog.nachId('regulatory'),
    };
    final mitglieder = <Mitglied>[];

    switch (strategie) {
      case Teamstrategie.stabil:
        // Zwei Erfahrene, die bis zum Ende bleiben — der Kurs ohne Wechsel.
        //
        // GEMESSEN (2026-09-27): drei Erfahrene lieferten 711 P bei 90 Tagen
        // gegen einen Auftrag von 95 P — das Siebenfache. Das Team war nicht
        // teuer je Punkt (196 EUR/P), sondern VERSCHWENDET: es war nach 20
        // Tagen fertig und lief 70 Tage leer. Deshalb zwei statt drei.
        mitglieder.addAll([
          besetzung(RollenKatalog.nachId('senior'), projektTage),
          besetzung(spezialist, projektTage),
        ]);

      case Teamstrategie.realistisch:
        // Erfahrener Kern plus eine guenstige Kraft, die EINMAL wechselt.
        //
        // GEMESSEN: der billigste Kurs je Punkt von allen (187 EUR/P) —
        // nicht trotz, sondern wegen des Wechsels: die guenstige Kraft
        // traegt die Masse, der Senior die Fundamente.
        mitglieder.addAll([
          besetzung(RollenKatalog.nachId('senior'), projektTage),
          // Die guenstige Kraft geht — der Nachfolger faengt bei null an.
          besetzung(RollenKatalog.nachId('junior'), projektTage),
          besetzung(
            RollenKatalog.nachId('junior'),
            projektTage,
            eintritt: 55,
          ),
        ]);

      case Teamstrategie.billig:
        // Drei guenstige Kraefte, zwei davon mit Wechsel.
        //
        // GEMESSEN (2026-09-27): vier Praktikanten plus zwei Werkstudenten
        // lieferten 133 P bei 25% Verlust und 224 EUR/Punkt — der TEUERSTE
        // Kurs, obwohl der Stundensatz der billigste war. Bei der Maschine
        // (99 P Auftrag) reichte es nur zur Punktlandung: jede Huerde
        // reisst es. Weniger ist hier ehrlicher als mehr.
        mitglieder.addAll([
          besetzung(RollenKatalog.nachId('praktikant'), projektTage),
          besetzung(
            RollenKatalog.nachId('praktikant'),
            projektTage,
            eintritt: 25,
          ),
          besetzung(RollenKatalog.nachId('werkstudent'), projektTage),
          besetzung(
            RollenKatalog.nachId('werkstudent'),
            projektTage,
            eintritt: 40,
          ),
        ]);
    }

    return Team(
      mitglieder: mitglieder,
      projektTage: projektTage,
    );
  }
}
