// Der KUNDE — aus dem Quest wird ein Auftrag.
//
// Warum es dieses Modul gibt: Ein Projekt hat keinen Selbstzweck. Es gibt
// einen Auftraggeber, der etwas will, einen Termin nennt, und der merkt,
// wenn der Termin reisst. Ray Dawson beschreibt in "Twenty Dirty Tricks"
// genau das als haeufigsten Realitaetsschock: der Kunde ist kein Buendel
// Anforderungen, sondern ein Mensch mit Erwartungen, Gedaechtnis und
// einem Budget.
//
// SPRACHE: Der Kunde redet in GELD. Das Spielziel ist der maximale
// monetaere Erfolg — also ist jede Forderung, jede Strafe und jeder
// Vorschlag mit einem Betrag hinterlegt. Eine Strafe, die man bezahlt,
// ist keine Strafe, sondern eine Rechnung; Druck entsteht dadurch, dass
// eine Zusage den Ertrag SICHERT oder KOSTET.
//
// SIM-01: Alles deterministisch aus Tag, Meilensteinindex und Auftragsart.

import 'backlog.dart';
import 'maschinen_backlog.dart';
import 'projektart.dart';

/// Was der Kunde vom Produkt verlangt. Die Forderung ist der Grund, warum
/// es den Backlog ueberhaupt gibt — sie erklaert jedes Workitem.
///
/// Eine Forderung ist NICHT dasselbe wie ein Backlog-Item: der Kunde sagt,
/// WAS er braucht ("man muss sich anmelden koennen"), das Team zerlegt das
/// in Stories ("Auth-Flow", "Edge-Case Login"). Deshalb steht hier die
/// Absicht, nicht die Aufgabe.
class Forderung {
  final String id;
  final String titel;

  /// Was der Kunde sagt — in seiner Sprache, nicht in Teambegriffen.
  final String kundenWort;

  /// Warum er es will. Ein Kunde ohne Grund ist eine Aufgabenliste.
  final String begruendung;

  /// Gewicht: wie sehr haengt der Auftrag an dieser Forderung?
  final Rang rang;

  /// Backlog-Items, die diese Forderung erfuellen. Hier wird die Absicht
  /// zur Arbeit — und der Spieler sieht die Verbindung im Kalender.
  final List<String> erfuelltDurch;

  const Forderung({
    required this.id,
    required this.titel,
    required this.kundenWort,
    required this.begruendung,
    required this.rang,
    this.erfuelltDurch = const [],
  });
}

/// Ein zugesagter Termin. Wird beim Start VERHANDELT und ist danach
/// bindend — das ist der Unterschied zur Huerde, die schicksalhaft ist.
class Meilenstein {
  final int tag;
  final String titel;

  /// Was bis hierhin fertig sein muss (Forderungs-IDs).
  final List<String> liefert;

  /// Der urspruengliche Wunsch des Kunden. Der Abstand zu [tag] ist das
  /// Zugestaendnis, das der Spieler verhandelt hat — und was es gekostet hat.
  final int wunschTag;

  /// Was das Verschieben gekostet hat: Rabatt auf den Endpreis, in EUR.
  /// Verhandeln ist nicht gratis. Genau darin liegt der Konflikt zwischen
  /// "mehr Zeit" und "maximaler Erloes".
  final double zugestaendnisRabatt;

  const Meilenstein({
    required this.tag,
    required this.titel,
    required this.liefert,
    required this.wunschTag,
    this.zugestaendnisRabatt = 0,
  });

  bool get wurdeVerschoben => tag != wunschTag;

  /// Wie viele Punkte muessen bis hierhin fertig sein? Aus dem Backlog
  /// abgeleitet, nicht geschaetzt: die Forderungen nennen ihre Items.
  int punkte(Projektart art) {
    var summe = 0;
    for (final a in BacklogQuelle.fuer(art)) {
      if (liefert.contains(a.id)) summe += a.punkte;
    }
    return summe;
  }
}

/// Das Ergebnis einer Meilenstein-Pruefung. Der Kunde urteilt nicht
/// binaer — er sieht, was FEHLT, und was das kostet.
class MeilensteinBefund {
  final Meilenstein meilenstein;
  final bool gehalten;

  /// Welche zugesagten Items fehlen noch?
  final List<String> fehlend;

  /// Vertragsstrafe in EUR (nur wenn gerissen).
  final double strafe;

  /// Reputationsverlust (nur wenn gerissen).
  final double reputationsVerlust;

  const MeilensteinBefund({
    required this.meilenstein,
    required this.gehalten,
    this.fehlend = const [],
    this.strafe = 0,
    this.reputationsVerlust = 0,
  });
}

/// Ein Vorschlag des Kunden, wenn ein Termin reisst.
///
/// Der Vorschlag wird NICHT automatisch umgesetzt — er erscheint dem
/// Spieler zur Wahl. Das ist woertlich die Anforderung: "passende
/// gegenmassnahmen etablieren, die dem Spieler als Vorschlaege erscheinen".
class Gegenmassnahme {
  final String kunde;
  final String massnahme;
  final String begruendung;

  /// Der erwartete Geldbetrag, den diese Massnahme rettet.
  final double rettetEur;

  /// Was sie sofort kostet (kann 0 sein).
  final double kostetEur;

  const Gegenmassnahme({
    required this.kunde,
    required this.massnahme,
    required this.begruendung,
    required this.rettetEur,
    this.kostetEur = 0,
  });

  double get netto => rettetEur - kostetEur;
}

/// Der Auftrag: Kunde, Forderungen, verhandelter Terminplan.
class Auftrag {
  final Projektart art;
  final List<Forderung> forderungen;
  final List<Meilenstein> meilensteine;

  const Auftrag({
    required this.art,
    required this.forderungen,
    required this.meilensteine,
  });

  /// Die Forderungen, die aus dem Backlog tatsaechlich Items haben.
  /// Nur sie koennen gehalten werden — eine Forderung ohne Items waere
  /// eine Zumutung, die der Spieler nicht erfuellen kann.
  List<Forderung> get forderungenMitArbeit => forderungen
      .where((f) =>
          f.erfuelltDurch.any((id) => BacklogQuelle.finde(art, id) != null))
      .toList();

  /// Die Items, die WIRKLICH zum Auftrag gehoeren (Muss + Soll), im
  /// Gegensatz zu Kann/Spaeter/Ballast. Der Kunde nennt in der Regel
  /// nicht "nice to have" — das ist Projektschmuck.
  int get auftragsPunkte {
    var summe = 0;
    for (final f in forderungenMitArbeit) {
      for (final id in f.erfuelltDurch) {
        final a = BacklogQuelle.finde(art, id);
        if (a != null && !a.istBallast) summe += a.punkte;
      }
    }
    return summe;
  }

  /// Alle Items, die der Auftrag NOETIG MACHT — inklusive der Fundamente.
  ///
  /// WARUM DAS DIE WICHTIGSTE METHODE DIESES MODULS IST:
  /// GEMESSEN (2026-09-27) deckte der Auftrag nur 47 von 95 Punkten ab.
  /// Die fehlenden 48 Punkte waren zu 16 P die Fundamente `architektur`
  /// und `ui-geruest` — plus jeden Menge Spaeter-Arbeit. Die Fundamente
  /// stehen in keiner Forderung, weil ein Kunde sie nicht bestellt: er
  /// sagt "ich muss mich anmelden koennen", nicht "ich brauche eine
  /// Architektur". Und trotzdem haengt JEDE Funktion daran.
  ///
  /// Vorher waren die Fundamente damit fuer den Kunden UNSICHTBAR und
  /// fuer die Termine OPTIONAL — der Spieler konnte sie liegen lassen,
  /// ohne dass ein Termin riss, und lief dann gegen fehlende Grundlagen.
  ///
  /// Jetzt bringt jede verlangte Forderung ihre VORAUSSETZUNGEN MIT ins
  /// Boot. Wer "anmelden" bestellt, bestellt die Architektur mit —
  /// stillschweigend, so wie in einem echten Vertrag.
  Set<String> get notwendigeItems {
    final noetig = <String>{};
    final offen = <String>[];
    for (final f in forderungenMitArbeit) {
      offen.addAll(f.erfuelltDurch);
    }
    while (offen.isNotEmpty) {
      final id = offen.removeLast();
      if (!noetig.add(id)) continue; // schon drin -> kein Zyklus
      final a = BacklogQuelle.finde(art, id);
      if (a == null) continue;
      for (final v in a.voraussetzungen) {
        if (!noetig.contains(v)) offen.add(v);
      }
    }
    return noetig;
  }

  /// Die Punkte des Auftrags INKLUSIVE aller Voraussetzungen.
  ///
  /// Das ist die Zahl, gegen die die Termine gerechnet werden muessen.
  /// Ohne sie waeren die Fundamente folgenlos und die Planung beliebig.
  int get punkteMitVoraussetzungen {
    var summe = 0;
    for (final id in notwendigeItems) {
      final a = BacklogQuelle.finde(art, id);
      if (a != null && !a.istBallast) summe += a.punkte;
    }
    return summe;
  }

  /// Welche Items der Auftrag mitbringt, die ER SELBST nicht nennt —
  /// also die stillschweigenden Grundlagen. Sichtbar fuer die UI, damit
  /// der Spieler lernt, dass Fundamente zum Auftrag gehoeren.
  List<String> get stilleGrundlagen {
    final genannt = <String>{};
    for (final f in forderungenMitArbeit) {
      genannt.addAll(f.erfuelltDurch);
    }
    return notwendigeItems.where((id) => !genannt.contains(id)).toList()
      ..sort();
  }

  /// Die Punkte, die der Auftrag VERLANGT — Muss-Rang, inklusive der
  /// Grundlagen, die diese Forderungen mitbringen.
  int get verlangtePunkte {
    final noetig = <String>{};
    final offen = <String>[];
    for (final f in forderungenMitArbeit) {
      if (f.rang != Rang.muss) continue;
      offen.addAll(f.erfuelltDurch);
    }
    while (offen.isNotEmpty) {
      final id = offen.removeLast();
      if (!noetig.add(id)) continue;
      final a = BacklogQuelle.finde(art, id);
      if (a == null) continue;
      offen.addAll(a.voraussetzungen.where((v) => !noetig.contains(v)));
    }
    var summe = 0;
    for (final id in noetig) {
      final a = BacklogQuelle.finde(art, id);
      if (a != null && !a.istBallast) summe += a.punkte;
    }
    return summe;
  }

  /// Was der Auftrag NICHT verlangt: Spaeter-Arbeit und Ballast.
  ///
  /// Diese Punkte sind der Grund, warum Planung eine ENTSCHEIDUNG ist.
  /// Waeren sie null, muesste der Spieler nur abarbeiten. Nach der
  /// Voraussetzungs-Korrektur ist das echter Projektschmuck — nicht
  /// mehr versehentlich die Fundamente.
  int get unverlangtePunkte =>
      BacklogQuelle.gesamtPunkte(art) - punkteMitVoraussetzungen;

  /// Der Anteil des Backlogs, den der Auftrag mitbringt. Muss den Backlog
  /// weitgehend abdecken — sonst ist ein Teil der Arbeit fuer die Termine
  /// folgenlos, und der Spieler koennte ihn liegen lassen.
  double get deckung {
    final gesamt = BacklogQuelle.gesamtPunkte(art);
    return gesamt == 0 ? 1.0 : punkteMitVoraussetzungen / gesamt;
  }

  /// Der Endtermin: der letzte Meilenstein, an dem das Release steht.
  int get endTag => meilensteine.isEmpty ? 0 : meilensteine.last.tag;

  /// Der Termin des Kunden, BEVOR verhandelt wurde. Der Vergleich mit
  /// [endTag] ist das Mass des Zugestaendnisses.
  int get wunschEndTag =>
      meilensteine.isEmpty ? 0 : meilensteine.last.wunschTag;
}

/// Baut Auftraege — deterministisch aus der Projektart.
///
/// Der Kunde nennt die Termine als WUNSCH. Was der Spieler daraus macht,
/// entscheidet [verhandeln].
class Kunde {
  /// Die drei Termine des Kunden. Sie liegen auf den Sprints: der Kunde
  /// denkt in Auslieferungen, nicht in Tagen.
  ///
  /// [projektTage] ist die gewaehlte Periode; daraus und aus den Sprint-
  /// Laengen entstehen die Vorschlaege. Ein Kunde, der Termine ausserhalb
  /// des Projekts nennt, ist kein Kunde.
  static Auftrag fuer(Projektart art, int projektTage, {int sprintTage = 10}) {
    final forderungen = _forderungen(art);
    final meilensteine = _meilensteine(art, projektTage, sprintTage);
    return Auftrag(
      art: art,
      forderungen: forderungen,
      meilensteine: meilensteine,
    );
  }

  /// Die Wunsch-Termine des Kunden, unverhandelt.
  ///
  /// Die Sprong-Logik: der Kunde will frueh etwas SEHEN (Demo), dann etwas
  /// NUTZEN (Beta), dann das FERTIGE Produkt. Drei Termine, drei
  /// Erwartungen — und jeder ist erreichbar, aber nicht alle drei bequem.
  static List<Meilenstein> _meilensteine(
      Projektart art, int projektTage, int sprintTage) {
    // Der Endtermin ist die geplante Periode. Die Zwischentermine teilen
    // den Weg: nach dem ersten Drittel die Demo, nach dem zweiten die Beta.
    final end = projektTage;
    final frueh = (projektTage * 0.5 / sprintTage).round() * sprintTage;
    final mitte = (projektTage * 0.8 / sprintTage).round() * sprintTage;

    final demo = _meilensteinInhalt(art, 0);
    final beta = _meilensteinInhalt(art, 1);
    final release = _meilensteinInhalt(art, 2);

    return [
      Meilenstein(
        tag: frueh.clamp(sprintTage, end),
        titel: demo.titel,
        liefert: demo.ids,
        wunschTag: frueh.clamp(sprintTage, end),
      ),
      Meilenstein(
        tag: mitte.clamp(frueh + sprintTage, end),
        titel: beta.titel,
        liefert: beta.ids,
        wunschTag: mitte.clamp(frueh + sprintTage, end),
      ),
      Meilenstein(
        tag: end,
        titel: release.titel,
        liefert: release.ids,
        wunschTag: end,
      ),
    ];
  }

  /// Was der Kunde zu welchem Termin erwartet. Rein inhaltlich, aus dem
  /// echten Backlog — damit jeder Termin eine ueberpruefbare Zusage ist.
  static ({String titel, List<String> ids}) _meilensteinInhalt(
      Projektart art, int nummer) {
    if (art == Projektart.medizinprodukt) {
      // Beim Medizinprodukt entscheidet der dritte Termin nicht der Kunde,
      // sondern die Freigabe. Darum heisst er Zulassung erteilt — nicht
      // Release und nicht Anlage traegt sich.
      return switch (nummer) {
        0 => (
            titel: 'Funktionsmuster demonstriert',
            ids: [
              'chassis-medizin',
              'elektronik-medizin',
              'aktorik-medizin',
              'steuerung-medizin',
            ],
          ),
        1 => (
            titel: 'Klinischer Nachweis erbracht',
            ids: ['inbetriebnahme-medizin', 'klinische-studie'],
          ),
        _ => (
            titel: 'Zulassung erteilt',
            ids: [
              'zulassung',
              'verbrauchsmaterial-medizin',
              'wartungsvertrag',
              'schulung-anwender',
            ],
          ),
      };
    }
    if (art.lebtVomBestand) {
      // Der dritte Termin ist hier KEIN Release, sondern der Beweis, dass
      // der Bestand traegt. Das ist die Anforderung aus dem Video: der
      // Aufbau ist die Eintrittskarte, verdient wird im Betrieb. Der
      // Kunde prueft beim letzten Termin nicht "ist es fertig", sondern
      // "bringt es weiter Geld".
      return switch (nummer) {
        0 => (
            titel: 'Anlage steht und laeuft',
            ids: [
              'chassis-anlage',
              'elektronik-anlage',
              'aktorik-anlage',
              'steuerung-anlage',
              'inbetriebnahme',
            ],
          ),
        1 => (
            titel: 'Betrieb laeuft zuverlaessig',
            ids: [
              'verbrauchsmaterial',
              'wartungsvertrag',
              'fernwartung',
              'schulung-personal'
            ],
          ),
        _ => (
            titel: 'Anlage traegt sich',
            ids: ['zubehoer', 'ausbau-flaeche', 'zustandsmonitoring'],
          ),
      };
    }
    if (art.istMaschine) {
      return switch (nummer) {
        0 => (
            titel: 'Erster Prototyp laeuft',
            ids: ['chassis', 'elektronik', 'aktorik', 'steuerung'],
          ),
        1 => (
            titel: 'Roboter faehrt selbst',
            ids: ['navigation', 'notaus', 'kalibrierung'],
          ),
        _ => (
            titel: 'Auslieferung an den Kunden',
            ids: [
              'fernsteuerung',
              'wartung',
              'mechanik-toleranz',
              'energie',
            ],
          ),
      };
    }
    return switch (nummer) {
      0 => (
          titel: 'Demo fuer den Kunden',
          ids: ['architektur', 'ui-geruest', 'auth-flow'],
        ),
      1 => (
          titel: 'Beta mit echten Daten',
          ids: ['export-funktion', 'dashboard', 'edge-case-login'],
        ),
      _ => (
          titel: 'Release 1.0',
          ids: [
            'alt-bug',
            'flaky-test',
            'einstellungen',
            'ci-entflakt',
            'onboarding-text',
            'abhaengigkeiten',
          ],
        ),
    };
  }

  /// Die Forderungen des Kunden. Sie sind die BEGRUENDUNG des Backlogs —
  /// jede Forderung zeigt auf die Items, die sie erfuellen.
  static List<Forderung> _forderungen(Projektart art) => switch (art) {
        Projektart.software => _softwareForderungen,
        Projektart.maschine => _maschinenForderungen,
        Projektart.anlage => _anlagenForderungen,
        Projektart.medizinprodukt => _medizinForderungen,
      };

  static const List<Forderung> _softwareForderungen = [
    Forderung(
      id: 'f-nutzer',
      titel: 'Nutzer verwalten',
      kundenWort: 'Unsere Leute muessen sich anmelden koennen.',
      begruendung: 'Ohne Anmeldung darf niemand an die Daten.',
      rang: Rang.muss,
      erfuelltDurch: ['auth-flow', 'edge-case-login'],
    ),
    Forderung(
      id: 'f-daten',
      titel: 'Daten raus',
      kundenWort: 'Ich muss meine Daten exportieren können.',
      begruendung: 'Der Kunde hat eine Prüfpflicht und will nicht '
          'eingesperrt sein. Ohne Export ist er weg.',
      rang: Rang.muss,
      erfuelltDurch: ['export-funktion'],
    ),
    Forderung(
      id: 'f-ueberblick',
      titel: 'Überblick',
      kundenWort: 'Ich will sehen, was im System passiert.',
      begruendung: 'Ein Dashboard ist die halbe Miete für das Vertrauen.',
      rang: Rang.muss,
      erfuelltDurch: ['dashboard'],
    ),
    Forderung(
      id: 'f-stabil',
      titel: 'Läuft stabil',
      kundenWort: 'Es darf nicht ständig kaputtgehen.',
      begruendung: 'Zwei bekannte Fehler und ein wackliger Test sind '
          'kein Zustand für einen Betrieb — und ein CI, das rot ist, '
          'kostet jeden Tag Geld.',
      rang: Rang.muss,
      erfuelltDurch: ['alt-bug', 'flaky-test', 'ci-entflakt'],
    ),
    Forderung(
      id: 'f-bediembar',
      titel: 'Bediembar',
      kundenWort: 'Meine Leute wollen es einrichten können.',
      begruendung: 'Einstellungen und Onboarding entscheiden, ob das '
          'Produkt angenommen wird.',
      rang: Rang.muss,
      erfuelltDurch: ['einstellungen', 'onboarding-text'],
    ),
    // Ab hier: der Kunde will MEHR, als in die Zeit passt. Diese zwei
    // Forderungen sind nicht Beiwerk — sie machen die Planung erst zur
    // Entscheidung. Wer sie zusagt, überzieht; wer sie streicht, muss
    // es dem Kunden am Termin begründen.
    Forderung(
      id: 'f-suche',
      titel: 'Suchfunktion',
      kundenWort: 'Man muss Dinge wiederfinden können.',
      begruendung: 'Bei wachsendem Bestand wird Suchen zur Kernfunktion. '
          'Der Kunde hält das für selbstverständlich.',
      rang: Rang.muss,
      erfuelltDurch: ['suchfunktion'],
    ),
    Forderung(
      id: 'f-sprache',
      titel: 'Mehrsprachigkeit',
      kundenWort: 'Wir haben auch Leute, die kein Deutsch sprechen.',
      begruendung: 'Der Kunde hat es im Gespräch erzählt, nicht '
          'aufgeschrieben — trotzdem erwartet er es.',
      rang: Rang.muss,
      // GEFUNDEN (Testfund 2026-09-27): hier stand 'mehrsprachigkeit' —
      // das Backlog-Item heisst 'mehrsprachig' (backlog.dart). Ein
      // Buchstabe zu viel, und die Forderung zeigte ins Leere: sie wäre
      // NIE erfüllbar gewesen. Zwei Tests fingen es.
      erfuelltDurch: ['mehrsprachig'],
    ),
  ];

  static const List<Forderung> _maschinenForderungen = [
    Forderung(
      id: 'f-geraet',
      titel: 'Gerät steht',
      kundenWort: 'Ich will einen Roboter, der sich bewegt.',
      begruendung: 'Chassis, Elektronik, Aktorik und Steuerung sind '
          'die vier Voraussetzungen — fehlt eine, bewegt sich nichts.',
      rang: Rang.muss,
      erfuelltDurch: ['chassis', 'elektronik', 'aktorik', 'steuerung'],
    ),
    Forderung(
      id: 'f-faehrt',
      titel: 'Fährt selbst',
      kundenWort: 'Er soll von allein von A nach B kommen.',
      begruendung: 'Navigation und Kalibrierung sind die Grundlage '
          'jeder autonomen Bewegung.',
      rang: Rang.muss,
      erfuelltDurch: ['navigation', 'kalibrierung'],
    ),
    Forderung(
      id: 'f-sicher',
      titel: 'Sicher',
      kundenWort: 'Er darf niemanden verletzen.',
      begruendung: 'Ein Not-Aus ist keine Option, sondern Pflicht. '
          'Hier haftet man persönlich.',
      rang: Rang.muss,
      erfuelltDurch: ['notaus'],
    ),
    Forderung(
      id: 'f-betrieb',
      titel: 'Betreibbar',
      kundenWort: 'Ich muss ihn warten und steuern können.',
      begruendung: 'Ein Gerät ohne Fernsteuerung, Wartung und '
          'Ersatzteilliste ist ein Prototyp, kein Produkt.',
      rang: Rang.muss,
      erfuelltDurch: ['fernsteuerung', 'wartung', 'ersatzteile'],
    ),
    Forderung(
      id: 'f-vorschrift',
      titel: 'Vorschriften',
      kundenWort: 'Es muss den Anforderungen entsprechen.',
      begruendung: 'Toleranzen und Energieversorgung sind die Stellen, '
          'an denen Zulassung und Betrieb scheitern.',
      rang: Rang.muss,
      erfuelltDurch: ['mechanik-toleranz', 'energie'],
    ),
    // Der Kunde will mehr, als passt — dieselbe Mechanik wie bei Software.
    Forderung(
      id: 'f-app',
      titel: 'App-Anbindung',
      kundenWort: 'Kann man den auch vom Handy aus bedienen?',
      begruendung: 'Der Kunde fragt beiläufig — und erwartet trotzdem '
          'eine Antwort zum Termin.',
      rang: Rang.kann,
      erfuelltDurch: ['app-anbindung'],
    ),
    Forderung(
      id: 'f-diagnose',
      titel: 'Diagnose',
      kundenWort: 'Wenn was klemmt, will ich wissen warum.',
      begruendung: 'Fehlerprotokollierung entscheidet, wie lange jeder '
          'Ausfall dauert. Im Feld ist das die teuerste Stunde.',
      rang: Rang.kann,
      erfuelltDurch: ['protokollierung'],
    ),
  ];

  /// Die Forderungen im ANLAGENBAU.
  ///
  /// Sie sind in zwei Gruppen geteilt, und das ist die Aussage: die erste
  /// Gruppe bringt die Anlage zum Laufen, die zweite bringt sie zum
  /// VERDIENEN. Ein Kunde, der nur die erste Gruppe bestellt, hat ein
  /// Geraet gekauft, das stillsteht — und stellt beim naechsten Mal die
  /// richtige Frage.
  static const List<Forderung> _anlagenForderungen = [
    Forderung(
      id: 'f-aufstellung',
      titel: 'Anlage steht',
      kundenWort: 'Die Anlage muss bei uns aufgebaut und angeschlossen '
          'werden.',
      begruendung: 'Tragwerk, Elektrik, Antrieb und Automatik sind die '
          'vier Voraussetzungen. Fehlt eine, ist es eine Baustelle.',
      rang: Rang.muss,
      erfuelltDurch: [
        'chassis-anlage',
        'elektronik-anlage',
        'aktorik-anlage',
        'steuerung-anlage',
      ],
    ),
    Forderung(
      id: 'f-inbetriebnahme',
      titel: 'Läuft',
      kundenWort: 'Ich will sie in Betrieb sehen, nicht nur aufgebaut.',
      begruendung: 'Die Inbetriebnahme ist die Eintrittskarte: ohne sie '
          'beginnt der Betrieb nicht — und ohne Betrieb kein Folgeumsatz.',
      rang: Rang.muss,
      erfuelltDurch: ['inbetriebnahme'],
    ),
    Forderung(
      id: 'f-verbrauch',
      titel: 'Nachschub',
      kundenWort: 'Im Betrieb brauche ich laufend Material. Das muss '
          'gesichert sein.',
      begruendung: 'Das Verbrauchsmaterial ist der Posten, an dem die '
          'Anlage ihr Geld verdient. Ohne Nachschub steht sie still.',
      rang: Rang.muss,
      erfuelltDurch: ['verbrauchsmaterial'],
    ),
    Forderung(
      id: 'f-verfuegbarkeit',
      titel: 'Verfügbarkeit',
      kundenWort: 'Wenn sie steht, will ich nicht selbst schrauben. '
          'Ich zahle für Verfügbarkeit.',
      begruendung: 'Die Schulung entscheidet, wie viel der Kunde die '
          'Anlage nutzt — und wie viel Verbrauchsmaterial er braucht. '
          'Ohne Schulung fährt er sie nicht.',
      rang: Rang.muss,
      erfuelltDurch: ['schulung-personal'],
    ),
    Forderung(
      id: 'f-verfuegbarkeit-vertrag',
      titel: 'Verfügbarkeit vertraglich',
      kundenWort: 'Und wenn etwas ausfällt, will ich einen '
          'Ansprechpartner, nicht eine Rechnung.',
      begruendung: 'Der Wartungsvertrag macht den Folgeumsatz planbar. '
          'Er steht bewusst in einer EIGENEN Forderung: sonst wäre die '
          'erste Forderung ihretwegen blockiert — und ein Auftrag, dessen '
          'Forderung nicht erfüllbar ist, wäre ein Fehler im Spiel, '
          'keine Lektion.',
      rang: Rang.muss,
      erfuelltDurch: ['wartungsvertrag'],
    ),
    Forderung(
      id: 'f-stoerung',
      titel: 'Schnelle Hilfe',
      kundenWort: 'Bei jeder Störung soll nicht erst jemand anreisen '
          'müssen.',
      begruendung: 'Fernwartung und Zustandsmonitoring sind die Stellen, '
          'an denen der Folgeumsatz sonst im Service verbrennt.',
      rang: Rang.soll,
      erfuelltDurch: ['fernwartung', 'zustandsmonitoring'],
    ),
    // Der Kunde will mehr, als passt — dieselbe Mechanik wie überall.
    Forderung(
      id: 'f-zubehoer',
      titel: 'Ausbaubar',
      kundenWort: 'Kann man sie später erweitern, ohne alles neu zu '
          'kaufen?',
      begruendung: 'Zubehör und ein zweiter Ausbau sind der Weg vom '
          'Bestand zum größeren Bestand. Der Kunde fragt beiläufig — '
          'und erwartet eine Antwort zum Termin.',
      rang: Rang.kann,
      erfuelltDurch: ['zubehoer', 'ausbau-flaeche'],
    ),
  ];

  /// Die Forderungen beim MEDIZINPRODUKT.
  ///
  /// Der Kunde fordert klinischen Nutzen und Betrieb, aber er darf das
  /// Produkt nicht selbst fertig sprechen. Die Zulassung bleibt deshalb als
  /// eigene Forderung sichtbar und zeigt auf ein echtes Backlog-Item.
  static const List<Forderung> _medizinForderungen = [
    Forderung(
      id: 'f-medizin-system',
      titel: 'Funktionsmuster',
      kundenWort: 'Ich muss sehen, dass Anlage und Software zusammen '
          'funktionieren.',
      begruendung: 'Die vier Domänen sind der technische Nachweis. Ohne '
          'Systemverbund gibt es weder klinische Prüfung noch Einreichung.',
      rang: Rang.muss,
      erfuelltDurch: [
        'chassis-medizin',
        'elektronik-medizin',
        'aktorik-medizin',
        'steuerung-medizin',
      ],
    ),
    Forderung(
      id: 'f-medizin-inbetriebnahme',
      titel: 'Validierter Lauf',
      kundenWort: 'Das System muss in einer kontrollierten Umgebung laufen.',
      begruendung: 'Die Inbetriebnahme ist der Schritt vom Prototyp zur '
          'prüfbaren Anlage. Erst dann sind Nachweise glaubwürdig.',
      rang: Rang.muss,
      erfuelltDurch: ['inbetriebnahme-medizin'],
    ),
    Forderung(
      id: 'f-medizin-klinik',
      titel: 'Klinischer Nachweis',
      kundenWort: 'Wir brauchen belegten klinischen Nutzen.',
      begruendung: 'Der klinische Nachweis begründet, warum die Zulassung '
          'teuer ist. Er ersetzt die Behörde aber nicht.',
      rang: Rang.muss,
      erfuelltDurch: ['klinische-studie'],
    ),
    Forderung(
      id: 'f-medizin-zulassung',
      titel: 'Regulatorische Freigabe',
      kundenWort: 'Ohne CE/FDA dürfen wir das nicht einsetzen.',
      begruendung: 'Das Prüfverfahren entscheidet über Betrieb und Umsatz. '
          'Der Kunde kann vorher nicht abnehmen.',
      rang: Rang.muss,
      erfuelltDurch: ['zulassung'],
    ),
    Forderung(
      id: 'f-medizin-verbrauch',
      titel: 'Steriler Betrieb',
      kundenWort: 'Im Betrieb brauchen wir Material, Service und geschulte '
          'Anwender.',
      begruendung: 'Der Bestandsertrag entsteht erst nach Freigabe und nur, '
          'wenn Verbrauchsmaterial, Wartung und Schulung stehen.',
      rang: Rang.muss,
      erfuelltDurch: [
        'verbrauchsmaterial-medizin',
        'wartungsvertrag',
        'schulung-anwender',
      ],
    ),
    Forderung(
      id: 'f-medizin-nachverfolgung',
      titel: 'Nachverfolgbar',
      kundenWort: 'Wenn etwas passiert, müssen wir Charge und Gerät finden.',
      begruendung: 'Rückverfolgbarkeit und Meldepflicht verhindern, dass '
          'ein einzelner Fehler zum Rückruf aller Anlagen wird.',
      rang: Rang.soll,
      erfuelltDurch: ['rueckverfolgbarkeit', 'meldepflicht'],
    ),
    Forderung(
      id: 'f-medizin-akte',
      titel: 'Dokumentation lebt weiter',
      kundenWort: 'Die technische Dokumentation muss nach der Freigabe '
          'weitergepflegt werden.',
      begruendung: 'Änderungen und Felddaten dürfen die Zulassung nicht '
          'unterlaufen. Dokumentation ist hier Betrieb, nicht Ablage.',
      rang: Rang.soll,
      erfuelltDurch: ['dokumentation-laufend', 'post-market-plan'],
    ),
  ];
}

/// Verhandelt den Terminplan mit dem Kunden.
///
/// DIE REGEL: Der Endtermin ist unverhandelbar — sonst koennte der Spieler
/// das Projekt beliebig strecken und es gaebe keinen Druck. Verschieben
/// laesst sich ein ZWISCHENtermin, und zwar gegen Bezahlung: der Kunde
/// gibt Zeit und nimmt dafuer einen Rabatt. Damit ist jede Zusage eine
/// Wette auf den eigenen Ertrag.
class Terminverhandlung {
  /// Verschiebt einen Zwischentermin um [tage] nach hinten.
  ///
  /// Der Preis ist deterministisch: je verschobenem Tag ein Prozent
  /// Rabatt auf den Endertrag, gedeckelt. Verhandeln ist damit nie gratis
  /// und nie ruinierend — es ist eine Entscheidung mit Preis.
  static Auftrag verschiebe(Auftrag auftrag, int index, int tage) {
    if (index < 0 || index >= auftrag.meilensteine.length) return auftrag;
    // Der Endtermin bleibt. Er ist das Versprechen, nicht ein Wunsch.
    if (index == auftrag.meilensteine.length - 1) return auftrag;
    if (tage == 0) return auftrag;

    final m = auftrag.meilensteine[index];
    final neu = <Meilenstein>[...auftrag.meilensteine];
    final rabattAnteil = (tage * 0.01).clamp(0.0, 0.20);
    neu[index] = Meilenstein(
      tag: m.tag + tage,
      titel: m.titel,
      liefert: m.liefert,
      wunschTag: m.wunschTag,
      zugestaendnisRabatt: m.zugestaendnisRabatt + rabattAnteil,
    );
    return Auftrag(
      art: auftrag.art,
      forderungen: auftrag.forderungen,
      meilensteine: neu,
    );
  }

  /// Der Gesamtrabatt, den der Spieler ausgehandelt hat. Er geht direkt
  /// vom Erloes ab — das ist der Preis der Zeit.
  static double gesamtRabatt(Auftrag a) =>
      a.meilensteine.fold(0.0, (s, m) => s + m.zugestaendnisRabatt);

  /// Der Faktor, mit dem der Auftragswert nach Rabatt uebrig bleibt.
  /// Verhandeln ist nie gratis — und nie ruinierend.
  static double rabattFaktor(Auftrag a) =>
      1.0 - gesamtRabatt(a).clamp(0.0, 0.4);

  /// Was der Kunde fuer [art] zahlen will — der Auftragswert.
  ///
  /// Er ist die Summe der Forderungen, bewertet mit dem Ertragsfaktor der
  /// Projektart. Damit ist "Maschine bringt mehr" nicht behauptet, sondern
  /// gerechnet: derselbe Aufwand, ein groesserer Auftrag.
  ///
  /// Ein ausgehandelter Rabatt geht direkt wieder ab. Sonst waere
  /// Verhandeln ein Knopf ohne Wirkung — und ein gratis Knopf ist
  /// kein Knopf.
  static double auftragsWert(Projektart art, Auftrag auftrag) {
    final basis = auftrag.auftragsPunkte * 320.0;
    return ProjektartWerte.ertrag(art, basis) * rabattFaktor(auftrag);
  }
}
