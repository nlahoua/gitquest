// Huerden — unerwartete Ereignisse, die den Projektverlauf erschweren.
//
// Quelle: Ray Dawson, "Twenty Dirty Tricks to Train Software Engineers"
// (Loughborough University, ICSE). Der Autor stoert Studierende bewusst,
// damit sie die Realitaet des Arbeitsalltags erleben: wechselnde Ziele,
// schwierige Kunden, Termindruck, Ausfaelle.
//
// Hier werden die Tricks zu SPIELMECHANIK: jede Huerde kostet Kapital,
// Zeit oder Qualitaet — und traegt eine Lektion mit, die in der Ansicht
// sichtbar wird ("Warum?" / "Lesson Learned" aus dem Paper).
//
// SIM-01: vollstaendig deterministisch, kein ungeseedetes Random.

import 'economy.dart';
import 'format.dart';

/// Die Huerden-Typen aus dem Paper. Jeder beschreibt ein wiederkehrendes
/// Problem der Softwareentwicklung.
enum HuerdenArt {
  /// 4.1 Unzulaengliche Spezifikation: vage Anforderungen erzwingen Nacharbeit.
  unklareSpezifikation,

  /// 4.4/4.10 Anforderungen aendern sich mitten im Projekt.
  wechselndeAnforderung,

  /// 4.5/4.6 Widerspruechliche Anforderungen — kein perfektes Ergebnis moeglich.
  widerspruch,

  /// 4.12 Der Kunde erinnert sich anders ("different truths").
  kundenGedaechtnis,

  /// 4.13/4.14 Team oder Verfahren aendern sich mitten im Projekt.
  umbau,

  /// 4.15/4.16 Software-Upgrade oder Plattformwechsel.
  plattformwechsel,

  /// 4.17 Hardware-Ausfall.
  hardwareAusfall,

  /// 4.18 System wird langsam (Last, Build-Zeiten).
  systemLangsam,

  /// 4.19 Dateispeicher beschaedigt — Configuration Management wird geprueft.
  datenverlust,

  /// 4.11 Qualitaets-Audit kurz vor Schluss.
  qualitaetsAudit,
}

/// Schwere einer Huerde. Bestimmt, wie stark sie zuschlaegt.
enum HuerdenSchwere { leicht, mittel, schwer }

/// Eine konkrete Huerde an einem Tag.
class Huerde {
  final int day;
  final HuerdenArt art;
  final HuerdenSchwere schwere;
  final String titel;

  /// Was der Spieler im Werkzeug sieht.
  final String beschreibung;

  /// Warum das in der Realitaet passiert (aus dem Paper).
  final String warum;

  /// Was man daraus lernen soll (aus dem Paper).
  final String lektion;

  /// Deterministischer Umgebungsdruck dieser Hürde (0..100, Standard 50).
  final int druck;

  const Huerde({
    required this.day,
    required this.art,
    required this.schwere,
    required this.titel,
    required this.beschreibung,
    required this.warum,
    required this.lektion,
    this.druck = 50,
  });

  /// Multiplikator auf alle Wirkungen der Huerde.
  double get faktor => switch (schwere) {
        HuerdenSchwere.leicht => 1.0,
        HuerdenSchwere.mittel => 1.8,
        HuerdenSchwere.schwer => 3.0,
      };
}

/// #121: Die "gesehen"-Regel fuer Huerden-Dialoge — headless pruefbar.
///
/// Huerden sind DETERMINISTISCH je Tag ([HuerdenGenerator.fuer]): derselbe
/// Tag liefert immer dieselbe Huerde. Ohne ein Gesehen-Kennzeichen galt eine
/// bestaetigte Huerde sofort wieder als "frisch", weil der Takt-Puls denselben
/// Tag erneut auswertet (`_tagZiehen` zieht den Tag noch einmal, `tag` bleibt
/// aber gleich) — der Dialog poppte endlos auf.
///
/// Der Zaehler haelt je Tag fest, WIE VIELE Huerden bereits gezeigt/bestaetigt
/// sind. Die naechste noch ungezeigte Huerde ist die mit dem Index des
/// Zaehlers. Sind alle gezeigt, liefert die Regel `null`: KEIN erneuter Dialog
/// fuer denselben Tag. Ein NEUER Tag hat keinen Eintrag (Zaehler 0) und darf
/// wieder einen Dialog ausloesen.
class HuerdenSichtbarkeit {
  /// Anzahl bereits gezeigter/bestaetigter Huerden je Tag.
  final Map<int, int> _gezeigtJeTag = <int, int>{};

  /// Anzahl der am [tag] bereits gezeigten Huerden.
  int gezeigtAm(int tag) => _gezeigtJeTag[tag] ?? 0;

  /// Die naechste noch ungezeigte Huerde des Tages ODER `null`.
  Huerde? naechste(int tag, List<Huerde> huerden) {
    final gezeigt = gezeigtAm(tag);
    if (gezeigt >= huerden.length) return null;
    return huerden[gezeigt];
  }

  /// Ist am [tag] noch eine ungezeigte Huerde offen?
  bool hatUngezeigte(int tag, List<Huerde> huerden) =>
      naechste(tag, huerden) != null;

  /// Merkt die Huerde am [tag] als gesehen/bestaetigt. Wandert auf den
  /// naechsten Index — die naechste Huerde des Tages kommt danach zum Zug.
  void alsGesehen(int tag) => _gezeigtJeTag[tag] = gezeigtAm(tag) + 1;

  /// Setzt den Zaehler des [tag] zurueck (z.B. beim Wiederaufnehmen eines
  /// Standes): seine Huerde darf wieder erscheinen.
  void zuruecksetzen(int tag) => _gezeigtJeTag.remove(tag);
}

/// Vorlagen je Art. Die Texte sind die Bruecke zwischen Spiel und Paper:
/// der Nutzer sieht das Problem UND die Begruendung.
/// Vorlagen je Art mit mindestens 3 Textvarianten (BAL-05).
/// Die Texte sind die Brücke zwischen Spiel und Paper:
/// der Nutzer sieht das Problem UND die Begründung.
class HuerdenKatalog {
  /// BAL-05: Mindestens 3 Textvarianten je Hürden-Art.
  static const Map<HuerdenArt,
      List<({String titel, String warum, String lektion})>> texteVarianten = {
    HuerdenArt.unklareSpezifikation: [
      (
        titel: 'Vage Anforderung',
        warum: 'In der Realität sind vollständige, eindeutige Spezifikationen '
            'selten. Im Studium dagegen ständig.',
        lektion: 'Anforderungen müssen mit dem Kunden geklärt werden. Wer '
            'Annahmen trifft, baut am Bedarf vorbei.',
      ),
      (
        titel: 'Unvollständige User Story',
        warum: 'Wichtige Akzeptanzkriterien fehlen im Ticket. Das Team muss '
            'Rücksprache mit dem Product Owner halten.',
        lektion:
            'Eine klare Definition of Ready spart teure Nacharbeit im Sprint.',
      ),
      (
        titel: 'Interpretationsspielraum im Ticket',
        warum:
            'Zwei Entwickler verstehen dieselbe Vorgabe grundlegend verschieden.',
        lektion:
            'Vor Implementierungsbeginn kurz gemeinsam abstimmen statt draufloszubauen.',
      ),
    ],
    HuerdenArt.wechselndeAnforderung: [
      (
        titel: 'Anforderung geändert',
        warum: 'In einem echten Projekt bewegen sich Ziele und Prioritäten '
            'ständig. Die Aufgabe im Lehralttag bleibt unverändert.',
        lektion:
            'Wandel ist unvermeidbar. Wer flexible Architektur und Planung '
                'vorsieht, verliert weniger Zeit.',
      ),
      (
        titel: 'Neuer Kundenwunsch',
        warum:
            'Der Kunde hat seine Meinung zu einem Kernarbeitsablauf geändert.',
        lektion:
            'Kurze Feedback-Zyklen verhindern, dass man wochenlang am Kundenbedarf vorbeientwickelt.',
      ),
      (
        titel: 'Prioritäten verschoben',
        warum:
            'Ein anderes Feature soll plötzlich vor allen bereits begonnenen Tickets fertig werden.',
        lektion:
            'Backlog und Sprint-Ziele müssen transparent neu verhandelt werden.',
      ),
    ],
    HuerdenArt.widerspruch: [
      (
        titel: 'Widersprüchliche Vorgaben',
        warum: 'Manche Anforderungen schliessen sich aus. Es gibt dann keine '
            'perfekte Lösung — nur einen Kompromiss.',
        lektion: 'Kompromiss und Verhandlung sind nötig. Perfektion ist bei '
            'widersprüchlichen Zielen nicht erreichbar.',
      ),
      (
        titel: 'Zielkonflikt in Spezifikation',
        warum:
            'Datenschutzanforderung und bequeme Ein-Klick-Bedienung widersprechen sich.',
        lektion:
            'Trade-offs müssen explizit benannt und vom Product Owner entschieden werden.',
      ),
      (
        titel: 'Inkompatible Anforderungen',
        warum:
            'Zwei Fachabteilungen fordern gegensätzliche Abläufe im selben Dialog.',
        lektion:
            'Entscheidungsträger an einen Tisch holen statt widersprüchlichen Code zu schreiben.',
      ),
    ],
    HuerdenArt.kundenGedaechtnis: [
      (
        titel: 'Kunde erinnert sich anders',
        warum:
            'Absprachen werden anders erinnert. Nicht immer aus Böswilligkeit '
                '— auch echte Fehler passieren.',
        lektion:
            'Vereinbarungen schriftlich festhalten. Auf Notizen kann man sich '
                'verlassen, auf Erinnerung nicht.',
      ),
      (
        titel: 'Mündliche Absprache unklar',
        warum:
            'Beim Sprint-Review wundert sich der Kunde über das implementierte Verhalten.',
        lektion:
            'Mündliche Absprachen immer als kurzes Protokoll im Ticket fixieren.',
      ),
      (
        titel: 'Missverständnis im Meeting',
        warum:
            'Die mündliche Einigung wurde von beiden Seiten unterschiedlich interpretiert.',
        lektion: 'Ergebnisse nach Meetings schriftlich bestätigen lassen.',
      ),
    ],
    HuerdenArt.umbau: [
      (
        titel: 'Team umgebaut',
        warum:
            'Teamzusammensetzung und Verfahren ändern sich im Projektverlauf. '
                'Im Studium bleibt das Team meist stabil.',
        lektion: 'Wissen muss im Team geteilt sein. Wer alles im Kopf behält, '
            'macht das Team verletzlich.',
      ),
      (
        titel: 'Team-Verstärkung einarbeiten',
        warum:
            'Ein neues Teammitglied stößt hinzu und benötigt Zeit für das Onboarding.',
        lektion:
            'Gute Dokumentation und sauberer Code beschleunigen die Einarbeitung neuer Kolleginnen.',
      ),
      (
        titel: 'Ausfall im Kernteam',
        warum: 'Ein Entwickler fällt kurzfristig aus; Spezialwissen fehlt.',
        lektion:
            'Den Bus-Faktor klein halten: Niemand darf alleiniges Wissen über ein Modul besitzen.',
      ),
    ],
    HuerdenArt.plattformwechsel: [
      (
        titel: 'Plattform gewechselt',
        warum: 'Der Kunde standardisiert spät im Projekt auf eine andere '
            'Plattform. Das passiert in der Realität regelmäßig.',
        lektion: 'Standardsprachmittel und Portabilität zahlen sich aus. Neue '
            'Technik kostet immer Zeit und Geld.',
      ),
      (
        titel: 'Framework-Update erzwungen',
        warum:
            'Eine kritische Sicherheitslücke erfordert ein sofortiges Upgrade der Basislaufzeit.',
        lektion:
            'Regelmäßige kleine Updates sind weniger riskant als ein großes Notfall-Upgrade.',
      ),
      (
        titel: 'Zielumgebung geändert',
        warum:
            'Das Zielsystem wird kurz vor Release auf eine neuere Betriebssystemversion umgestellt.',
        lektion:
            'Containerisierung und automatisierte Tests sichern Plattformunabhängigkeit.',
      ),
    ],
    HuerdenArt.hardwareAusfall: [
      (
        titel: 'Hardware ausgefallen',
        warum: 'Hardware-Ausfälle gehören zum Alltag jedes Softwareprojekts. '
            'Projekte werden selten pünktlich fertig.',
        lektion: 'Puffer einplanen. Katastrophen sind nicht die Ausnahme — die '
            'Annahme "es läuft schon glatt" ist es.',
      ),
      (
        titel: 'Server-Crash im Testlabor',
        warum:
            'Ein Testserver stürzt ab, die Bereitstellung verzögert sich um einen halben Tag.',
        lektion:
            'Infrastruktur als Code ermöglicht schnelle Wiederherstellung bei Ausfällen.',
      ),
      (
        titel: 'Entwickler-Laptop defekt',
        warum:
            'Eine Festplatte quittiert den Dienst, das Setup muss neu aufgesetzt werden.',
        lektion:
            'Tägliche Commits und Remote-Branches schützen vor lokalem Datenverlust.',
      ),
    ],
    HuerdenArt.systemLangsam: [
      (
        titel: 'Builds werden langsam',
        warum: 'Kurz vor Abgabe sind Build- und Testsysteme am stärksten '
            'belastet. Wartezeit frustriert Teams.',
        lektion: 'Wartezeit lässt sich mit geplanter Nebenarbeit überbrücken. '
            'Ein wenig Voraussicht spart viel Ärger.',
      ),
      (
        titel: 'CI-Pipeline überlastet',
        warum: 'Warteschlangen bei CI-Builds bremsen den Release-Zyklus aus.',
        lektion:
            'Build-Caching und gezielte Test-Parallelisierung halten Pipelines schnell.',
      ),
      (
        titel: 'Datenbank-Migration zäh',
        warum:
            'Ein Schema-Upgrade auf echten Datenmengen dauert unerwartet lange.',
        lektion:
            'Migrationen immer vorab auf realitätsnahen Staging-Systemen testen.',
      ),
    ],
    HuerdenArt.datenverlust: [
      (
        titel: 'Dateispeicher beschädigt',
        warum: 'Ein Rückgriff auf ein altes Backup ist in gewachsenen '
            'Umgebungen nicht selten.',
        lektion: 'Configuration Management entscheidet. Ein Team mit sauberer '
            'Versionierung erholt sich in Minuten, andere nie.',
      ),
      (
        titel: 'Fehlerhafter Force-Push',
        warum:
            'Ein unachtsamer Git-Push hat Commits auf dem gemeinsamen Zweig überschrieben.',
        lektion:
            'Branch-Protection-Rules verhindern versehentliche Force-Pushes auf Hauptzweige.',
      ),
      (
        titel: 'Test-Daten versehentlich gelöscht',
        warum:
            'Ein Bereinigungs-Skript lief mit falschem Pfad und löschte Seed-Daten.',
        lektion:
            'Automatisierte Daten-Seeds ermöglichen schnelles Wiederherstellen der Testdaten.',
      ),
    ],
    HuerdenArt.qualitaetsAudit: [
      (
        titel: 'Qualitäts-Audit angesetzt',
        warum: 'Audits kommen kurzfristig, oft genau dann, wenn Integration '
            'und Zeitdruck am größten sind.',
        lektion: 'Qualität muss durchgehend gehalten werden, nicht am Ende '
            'notdürftig nachgetragen.',
      ),
      (
        titel: 'Security-Scan schlägt an',
        warum:
            'Ein automatischer Sicherheits-Scan meldet veraltete Abhängigkeiten.',
        lektion:
            'Automatisierte Dependency-Checks in CI fangen Schwachstellen früh ab.',
      ),
      (
        titel: 'Externes Code-Review',
        warum:
            'Der Kunde schickt einen externen Gutachter zur Überprüfung der Architektur.',
        lektion:
            'Wer Clean-Code-Standards von Tag 1 an einhält, besteht jedes Audit entspannt.',
      ),
    ],
  };

  /// Liefert alle Textvarianten einer Art (mindestens 3 je Art für BAL-05).
  static List<({String titel, String warum, String lektion})> texte(
          HuerdenArt a) =>
      texteVarianten[a] ?? const [];

  static ({String titel, String warum, String lektion}) _text(
      HuerdenArt art, int variante) {
    final list = texte(art);
    if (list.isEmpty) return (titel: 'Hürde', warum: '', lektion: '');
    return list[variante % list.length];
  }

  /// Baut eine konkrete Hürde.
  ///
  /// BAL-05: Unterstützt [vorkommen] (Zähler wie oft diese Art schon auftrat).
  /// War die Art schon einmal da (vorkommen > 1), erscheint sie verkürzt
  /// („Wieder unklare Anforderungen – −0,5 Tage“).
  static Huerde baue(
    int day,
    HuerdenArt art,
    HuerdenSchwere schwere, {
    int vorkommen = 1,
    int variante = 0,
    int druck = 50,
  }) {
    final t = _text(art, variante);
    final istWiederholung = vorkommen > 1;
    final titel = istWiederholung ? 'Wieder: ${t.titel} (−0,5 Tage)' : t.titel;
    final beschreibung = istWiederholung
        ? 'Wieder ${t.titel}: Bekannte Hürde, kurzer Verzug (-0,5 Tage).'
        : '${t.titel}: ${t.warum}';

    return Huerde(
      day: day,
      art: art,
      schwere: schwere,
      titel: titel,
      beschreibung: beschreibung,
      warum: t.warum,
      lektion: t.lektion,
      druck: druck,
    );
  }

  /// Anzeigename der Art (fuer Chips und Listen).
  static String name(HuerdenArt a) => texte(a).first.titel;

  /// LRN-08 (Review 5): Die LEKTION einer Huerden-Art.
  static String lektion(HuerdenArt a) => texte(a).first.lektion;

  /// LRN-08: Die BEGRUENDUNG einer Huerden-Art.
  static String warum(HuerdenArt a) => texte(a).first.warum;
}

/// Deterministischer Huerden-Generator (SIM-01).
///
/// Dichte: rund jeder 5. Tag eine leichte Huerde, dazu Meilensteine an
/// festen Tagen und jeder 11. Tag eine mittlere. Selten genug, um nicht zu
/// ermueden; regelmaessig genug, um den Verlauf zu erschweren.
///
/// BAL-05: Leichte Hürden besitzen eine Abklingzeit je Art (mindestens 10 Tage),
/// rotieren durch mindestens 3 Textvarianten und erscheinen verkürzt, sobald
/// sie dem Spieler bereits bekannt sind.
class HuerdenGenerator {
  /// Meilensteine: an diesen Tagen kommt IMMER eine Huerde.
  static const Set<int> meilensteine = {8, 12, 27, 45, 55, 63, 74, 88};

  /// BAL-05: Ermittelt deterministisch die Hürde für einen bestimmten Tag unter
  /// Berücksichtigung der 10-Tage-Abklingzeit für leichte Hürden gleicher Art.
  static ({
    HuerdenArt art,
    HuerdenSchwere schwere,
    int vorkommen,
    int variante
  })? _ermittleHuerde(int zielTag, int planung, int o) {
    final letzterTagLeicht = <HuerdenArt, int>{};
    final vorkommenMap = <HuerdenArt, int>{};
    ({
      HuerdenArt art,
      HuerdenSchwere schwere,
      int vorkommen,
      int variante
    })? ergebnis;

    for (var t = 1; t <= zielTag; t++) {
      HuerdenArt? art;
      HuerdenSchwere? schwere;

      if (meilensteine.contains(t)) {
        art = _artFuerMeilenstein(t);
        schwere = _schwereFuer(t);
      } else if (t % 5 == 0) {
        schwere = _schwereAusTag(t, planung, o);
        var baseIdx = ((t ~/ 5 - 1) + (o % _arten.length)) % _arten.length;
        if (schwere == HuerdenSchwere.leicht) {
          // BAL-05: 10-Tage-Abklingzeit für leichte Hürden gleicher Art
          while (t - (letzterTagLeicht[_arten[baseIdx]] ?? -999) < 10) {
            baseIdx = (baseIdx + 1) % _arten.length;
          }
        }
        art = _arten[baseIdx];
      } else if (t % 11 == 0) {
        schwere = _schwereAusTag(t, planung, o);
        var baseIdx = ((t ~/ 11 - 1) + (o % _arten.length)) % _arten.length;
        if (schwere == HuerdenSchwere.leicht) {
          // BAL-05: 10-Tage-Abklingzeit für leichte Hürden gleicher Art
          while (t - (letzterTagLeicht[_arten[baseIdx]] ?? -999) < 10) {
            baseIdx = (baseIdx + 1) % _arten.length;
          }
        }
        art = _arten[baseIdx];
      }

      if (art != null && schwere != null) {
        final aktVorkommen = (vorkommenMap[art] ?? 0) + 1;
        vorkommenMap[art] = aktVorkommen;
        if (schwere == HuerdenSchwere.leicht) {
          letzterTagLeicht[art] = t;
        }
        if (t == zielTag) {
          final variante = ((t ~/ 5 - 1) + (o % 3)) % 3;
          ergebnis = (
            art: art,
            schwere: schwere,
            vorkommen: aktVorkommen,
            variante: variante,
          );
        }
      }
    }

    return ergebnis;
  }

  /// [geplanteTage] ist die beim Start gewaehlte Periode und bestimmt die
  /// Dichte. [projektTage] ist die inzwischen gewachsene Periode und
  /// begrenzt nur, bis wann ueberhaupt noch Huerden auftreten koennen.
  static List<Huerde> fuer(
    int tag, {
    int projektTage = 90,
    int? geplanteTage,
    String seed = '',
  }) {
    final planung = geplanteTage ?? projektTage;
    if (tag < 1 || tag > projektTage) return const [];
    final o = _seedOffset(seed);

    final info = _ermittleHuerde(tag, planung, o);
    if (info == null) return const [];

    final druck = _druckAusSeedUndTag(o, tag);

    return [
      HuerdenKatalog.baue(
        tag,
        info.art,
        info.schwere,
        vorkommen: info.vorkommen,
        variante: info.variante,
        druck: druck,
      ),
    ];
  }

  /// GP-LOOP-06: Stabiler 31-Bit-Hash aus der Seed-Zeichenkette mit
  /// gleichverteilter Nieder-Diskrepanz-Phase (Goldener Schnitt 40503) in
  /// den unteren 16 Bits. Leerer Seed => 0 (Standardverlauf).
  static int _seedOffset(String seed) {
    if (seed.isEmpty) return 0;
    var h = 0x811c9dc5;
    var textHash = 0x811c9dc5;
    var laufNr = 0;
    var hatZiffer = false;
    for (final c in seed.codeUnits) {
      h ^= c;
      h = (h * 0x01000193) & 0x7fffffff;
      if (c >= 0x30 && c <= 0x39) {
        laufNr = (laufNr * 10 + (c - 0x30)) & 0x7fffffff;
        hatZiffer = true;
      } else {
        textHash ^= c;
        textHash = (textHash * 0x01000193) & 0x7fffffff;
      }
    }
    h ^= h >> 16;
    h = (h * 0x85ebca6b) & 0x7fffffff;
    h ^= h >> 13;
    h = (h * 0xc2b2ae35) & 0x7fffffff;
    h ^= h >> 16;
    textHash ^= textHash >> 16;
    textHash = (textHash * 0x85ebca6b) & 0x7fffffff;
    textHash ^= textHash >> 13;
    final weyl16 =
        hatZiffer ? ((textHash + laufNr * 40503) & 0xffff) : (h & 0xffff);
    final result = (h & 0x7fff0000) | weyl16;
    return result == 0 ? 1 : result;
  }

  /// Deterministischer Umgebungsdruck (0..100) einer Hürde aus Projekt-Seed und Tag.
  static int _druckAusSeedUndTag(int offset, int tag) {
    if (offset == 0) return 50;
    final projektBasis = (offset & 0xffff) / 65535.0;
    final tagMix = ((offset ^ (tag * 0x45d9f3b)) * 0x119de1f3) & 0x7fffffff;
    final tagDelta = ((tagMix & 0xff) / 255.0 - 0.5) * 0.02;
    return ((projektBasis + tagDelta) * 100).round().clamp(0, 100);
  }

  /// Die Schwere einer REGULAEREN Huerde, abgeleitet aus dem Tag.
  ///
  /// Vorher war sie hart verdrahtet: jeder 5. Tag leicht, jeder 11. Tag
  /// mittel. Damit konnte im ersten Drittel nie eine schwere Huerde
  /// entstehen — und weil allein die schwere Huerde das Blockade-Flag
  /// setzt, war die A-Seite (verlorene Arbeitstage) bis Tag 74 praktisch
  /// tot. Gemessen: 2 von 72 Huerden waren schwer, beide nach Tag 70.
  ///
  /// Jetzt waechst die Schwere mit dem Projektfortschritt, mit Streuung:
  ///   * erste Haelfte  — ueberwiegend leicht, gelegentlich mittel
  ///   * zweite Haelfte — ueberwiegend mittel, gelegentlich schwer
  ///   * letztes Drittel — haeufig schwer
  ///
  /// SIM-01: rein aus [tag] und [projektTage], kein ungeseedetes Random.
  /// Derselbe Tag ergibt immer dieselbe Schwere.
  ///
  /// WICHTIG — [projektTage] MUSS die GEPLANTE Periode sein, nie die
  /// gewachsene. GEMESSEN (2026-09-27): Wurde die gewachsene Periode
  /// uebergeben, normalisierte sich die Rampe durch eine Groesse, die
  /// sie selbst erhoehte — `anteil = tag / projektTage` bei gleichzeitig
  /// wachsendem `projektTage`. Das Ergebnis war eine Oszillation: aus
  /// 40 geplanten Tagen wurden 2.539, aus 30 Huerden wurden 696, und
  /// weil bei Tag 2.539 jeder Wurf in den Endspurt-Zweig fiel, waren
  /// davon nur noch 3 leicht und 139 schwer. Eine Groesse, die sich
  /// durch sich selbst normalisiert und sich dabei selbst erhoeht, hat
  /// keinen Fixpunkt. Deshalb wird hier die Konstante der Planung
  /// verwendet — der Kalender ist die Struktur, die Sprints und
  /// Tutorial tragen.
  static HuerdenSchwere _schwereAusTag(int tag, int projektTage,
      [int offset = 0]) {
    // Die Schwere richtet sich am ERLEBTEN Einstieg aus, nicht an der
    // Gesamtlaenge. Vorher stand hier `tag / projektTage`: bei 250 Tagen
    // gab es damit bis Tag 100 keine schwere Huerde. Die Lernkurve waere
    // bei langer Periode objektiv flacher als bei kurzer — das ist ein
    // Fehler, kein Design. Die Anlaufzeit ist deshalb gedeckelt.
    const anlaufTage = 45;
    final bezug = projektTage < anlaufTage ? projektTage : anlaufTage;
    final anteil = tag / bezug; // 0..1 (kann > 1 sein)
    // Ein deterministischer „Wuerfel" je Tag. Die Primzahlen streuen die
    // Reste, ohne dass ein Muster in der Reihenfolge sichtbar wird.
    final w = (tag * 7 + 3 + offset) % 5; // 0..4

    if (anteil < 0.65) {
      // Fruehphase: 4 von 5 leicht. Die Ausnahme ist der Einstieg in die
      // mittlere Schwere — selten genug, um nicht zu ermueden. SD-02: Die
      // Fruehphase reicht bewusst weiter (0.55 statt 0.4), damit ein
      // 90-Tage-Projekt unter 25 Unterbrechungen bleibt. Die Wirkung einer
      // leichten Huerde geht dabei NICHT verloren — sie erscheint im Feed.
      return (w == 0 && (tag % 5 != 0 || tag <= 15))
          ? HuerdenSchwere.mittel
          : HuerdenSchwere.leicht;
    }
    if (anteil < 0.75) {
      // Mittelfeld: 2 von 5 mittel, 1 schwer, 2 leicht. SD-02: Der leichte
      // Anteil ist bewusst hoeher, damit der 25er-Unterbrechungsdeckel
      // seed-unabhaengig haelt (der Seed verschiebt die Wuerfel-Zahl w).
      return switch (w) {
        0 => HuerdenSchwere.schwer,
        1 || 3 => HuerdenSchwere.leicht,
        _ => HuerdenSchwere.mittel,
      };
    }
    // Endspurt: 3 von 5 schwer. Kurz vor dem Release ist alles teuer.
    return w <= 2 ? HuerdenSchwere.schwer : HuerdenSchwere.mittel;
  }

  /// Rotation der normalen Huerden. Die spektakulaeren (Hardware, Daten,
  /// Plattform) bleiben den Meilensteinen vorbehalten.
  static const List<HuerdenArt> _arten = [
    HuerdenArt.unklareSpezifikation,
    HuerdenArt.wechselndeAnforderung,
    HuerdenArt.systemLangsam,
    HuerdenArt.umbau,
    HuerdenArt.kundenGedaechtnis,
  ];

  static HuerdenArt _artFuerMeilenstein(int tag) => switch (tag) {
        // Tag 8: frueh im ersten Sprint. „Team umgebaut" heisst Wissensverlust
        // — in einem jungen Projekt die plausibelste harte Stoerung. Sie ist
        // das Lehrstueck fuer die A-Seite: ein Tag, an dem nichts vorangeht.
        8 => HuerdenArt.umbau,
        12 => HuerdenArt.wechselndeAnforderung,
        27 => HuerdenArt.widerspruch,
        45 => HuerdenArt.umbau,
        55 => HuerdenArt.hardwareAusfall, // 4.17: Ausfall mitten im Projekt
        63 => HuerdenArt.qualitaetsAudit, // ~2/3: Integration hakt
        74 => HuerdenArt.plattformwechsel,
        88 => HuerdenArt.datenverlust, // kurz vor Schluss
        // Fallback bleibt, damit ein spaeterer Meilenstein nicht still
        // ohne Huerde bleibt (der Compiler kennt die Menge nicht).
        _ => HuerdenArt.hardwareAusfall,
      };

  static HuerdenSchwere _schwereFuer(int tag) => switch (tag) {
        // Tag 8 ist SCHWER — das ist der garantierte verlorene Arbeitstag
        // im ersten Sprint. Ohne ihn bleibt die A-Seite unerreichbar.
        8 => HuerdenSchwere.schwer,
        // Die uebrigen fruehen Meilensteine sind mittel: ein Einschnitt, der
        // wehtut, aber das Projekt nicht an Tag 12 laehmt.
        12 || 27 => HuerdenSchwere.mittel,
        45 || 55 || 63 => HuerdenSchwere.mittel,
        _ => HuerdenSchwere.schwer,
      };
}

/// GP-LOOP-02: Eine Reaktions-Option auf eine Huerde — mit SICHTBAREM
/// Trade-off in Geld, Tagen und Qualitaet. Die Wirkungen sind reine Werte,
/// damit die Engine sie deterministisch bucht (SIM-01/SIM-02).
class HuerdenReaktion {
  /// Stabile Kennung (fuer Guard gegen Mehrfachwahl und Tests).
  final String id;

  /// Kurzer Knopftext (z.B. "Pairing bezahlen").
  final String titel;

  /// Was die Wahl bewirkt — in einem Satz.
  final String beschreibung;

  /// Die Trade-offs, sichtbar in der Karte.
  final double kapital; // Delta (negativ = kostet)
  final int tage; // Delta (positiv = kostet Zeit)
  final double qualitaet; // Delta
  final int bugs; // Delta

  const HuerdenReaktion({
    required this.id,
    required this.titel,
    required this.beschreibung,
    this.kapital = 0,
    this.tage = 0,
    this.qualitaet = 0,
    this.bugs = 0,
  });

  /// Eine kompakte Beschreibung der Trade-offs fuer die Karte — nur, was
  /// wirklich wirkt. "Kosten jetzt, Qualitaet runter" wird zur Liste.
  List<String> get wirkungen {
    final w = <String>[];
    if (kapital != 0) {
      w.add(kapital < 0
          ? '${formatGeld(kapital.abs())} jetzt'
          : '+${formatGeld(kapital)}');
    }
    if (tage != 0) {
      w.add(tage > 0 ? '+$tage Tage' : '${tage.abs()} Tage schneller');
    }
    if (qualitaet != 0) {
      w.add(qualitaet < 0 ? 'Qualität runter' : 'Qualität hoch');
    }
    if (bugs != 0) {
      w.add(bugs > 0 ? '+$bugs Bugs' : '${bugs.abs()} Bugs weniger');
    }
    return w;
  }
}

/// GP-LOOP-02: Katalog der Reaktionsmoeglichkeiten je Huerden-Art.
///
/// Das Muster ist ueberall dasselbe: eine Wahl KOSTET JETZT (Geld/Zeit) und
/// schuetzt Werte, eine andere LAESST ES LAUFEN und zahlt spaeter
/// (Qualitaet/Bugs/Zeit). Es gibt keine kostenlose Option — sonst waere die
/// Wahl keine Wahl.
class HuerdenReaktionen {
  /// Die 2-3 Optionen zu einer Huerde. Immer mit sichtbarem Trade-off.
  static List<HuerdenReaktion> fuer(Huerde h) {
    final f = h.faktor;
    return switch (h.art) {
      HuerdenArt.umbau => [
          HuerdenReaktion(
            id: 'pairing',
            titel: 'Pairing bezahlen',
            beschreibung:
                'Ein erfahrener Kollege arbeitet mit — Wissen bleibt.',
            kapital: -260 * f,
          ),
          const HuerdenReaktion(
            id: 'hinnehmen',
            titel: 'Verzug hinnehmen',
            beschreibung: 'Abwarten, bis sich das Team gefunden hat.',
            tage: 2,
          ),
          HuerdenReaktion(
            id: 'ignorieren',
            titel: 'Ignorieren',
            beschreibung: 'Weitermachen — Wissen geht still verloren.',
            qualitaet: -3.0 * f,
            bugs: 1,
          ),
        ],
      HuerdenArt.plattformwechsel => [
          HuerdenReaktion(
            id: 'portieren',
            titel: 'Portierung bezahlen',
            beschreibung: 'Sauber portieren, Schulden vermeiden.',
            kapital: -520 * f,
          ),
          HuerdenReaktion(
            id: 'schulden',
            titel: 'Auf Kredit portieren',
            beschreibung: 'Schnell, aber die Schulden bleiben.',
            kapital: -180 * f,
            qualitaet: -2.0 * f,
            bugs: 1,
          ),
          const HuerdenReaktion(
            id: 'hinnehmen',
            titel: 'Verzug hinnehmen',
            beschreibung: 'Später umstellen, jetzt weiterbauen.',
            tage: 3,
          ),
        ],
      HuerdenArt.hardwareAusfall || HuerdenArt.datenverlust => [
          HuerdenReaktion(
            id: 'ersatz',
            titel: 'Ersatz beschaffen',
            beschreibung: 'Sofort weiterarbeiten — kostet Geld.',
            kapital: -380 * f,
          ),
          HuerdenReaktion(
            id: 'warten',
            titel: 'Reparatur abwarten',
            beschreibung: 'Günstig, aber Zeit geht verloren.',
            tage: 2,
            kapital: -80 * f,
          ),
        ],
      HuerdenArt.qualitaetsAudit => [
          HuerdenReaktion(
            id: 'nachbessern',
            titel: 'Nachbessern',
            beschreibung: 'Findings sofort beheben — teuer, aber sauber.',
            kapital: -240 * f,
            qualitaet: 1.5 * f,
          ),
          HuerdenReaktion(
            id: 'hinnehmen',
            titel: 'Befund stehen lassen',
            beschreibung: 'Qualität und Reputation leiden.',
            qualitaet: -3.0 * f,
          ),
        ],
      HuerdenArt.unklareSpezifikation ||
      HuerdenArt.wechselndeAnforderung ||
      HuerdenArt.widerspruch ||
      HuerdenArt.kundenGedaechtnis =>
        [
          HuerdenReaktion(
            id: 'klaeren',
            titel: 'Mit Kunde klären',
            beschreibung: 'Kostet Zeit jetzt, spart Nacharbeit.',
            tage: 1,
            kapital: -60 * f,
            qualitaet: 0.5 * f,
          ),
          HuerdenReaktion(
            id: 'annehmen',
            titel: 'Annahmen treffen',
            beschreibung: 'Schnell, aber Nacharbeit und Bugs drohen.',
            qualitaet: -2.0 * f,
            bugs: 1,
          ),
        ],
      HuerdenArt.systemLangsam => [
          HuerdenReaktion(
            id: 'aufruesten',
            titel: 'Buildserver aufrüsten',
            beschreibung: 'Geld rein, Wartezeit weg.',
            kapital: -120 * f,
          ),
          const HuerdenReaktion(
            id: 'warten',
            titel: 'Wartezeit schlucken',
            beschreibung: 'Kein Geld, aber ein verlorener Tag.',
            tage: 1,
          ),
        ],
    };
  }
}

///
/// Fairness (Lehre aus dem Paper): Jede Huerde hat eine Gegenmassnahme.
/// Gute Qualitaet daempft die Kosten — saubere Arbeit schuetzt. Und wer
/// Reputation hoch haelt, verliert weniger Auftrag. Damit ist eine Huerde
/// kein Zufallsschlag, sondern eine Folge des eigenen Handelns.
extension HuerdenAnwendung on EconomyEngine {
  /// Geldkosten der Huerde. Skaliert mit Schwere und sinkt mit Qualitaet.
  ///
  /// GP-LOOP-07: Zusaetzlich skaliert sie mit der PROJEKTART. Ein
  /// physischer Defekt ist teurer als ein Codefehler — Material, Nacharbeit,
  /// Ausschuss ([Projektart.huerdenFaktor]). Beim Anlagenbau kommt der
  /// Stillstand beim Kunden hinzu. Ohne den Faktor waere die Projektart
  /// nur eine Backlog-Auswahl, keine Oekonomie.
  ///
  /// Balance: eine Huerde soll spuerbar sein, aber ein Projekt nicht
  /// unweigerlich in die Insolvenz treiben. Die Summe aller Huerden im
  /// Quartal muss deutlich unter dem moeglichen Umsatz liegen — sonst ist
  /// das Spiel nicht gewinnbar und die Lektion ("Puffer einplanen")
  /// wird zur hilflosen Willkuer.
  ///
  /// GEMESSEN (2026-09-26): Bei den alten Basiskosten summierte sich das
  /// Quartal auf 23.088 EUR Huerden gegen 20.000 EUR Startkapital — die
  /// Firma starb zwangslaeufig, bevor der Verzug erlebbar wurde. Die
  /// Basiskosten sind deshalb auf 40 % gesetzt. Die Taktung bleibt: die
  /// Zahl der Huerden ist Teil des Kalenders (Tutorial-Sprint), die
  /// Haerte steckt in den verlorenen Tagen, nicht in der Pleite.
  double huerdenKostenFuer(Huerde h) => huerdenRechnung(h).kosten;

  /// DAR-04 (Review 5): Die Faktoren der Huerdenkosten — EINE Rechnung fuer
  /// Betrag UND Ursachenkette. Ohne sie koennte die angezeigte Kette andere
  /// Zahlen nennen als die Buchung (zwei Wahrheiten).
  ///
  /// Der Daempfer kommt aus der Qualitaet VOR der Huerdenwirkung, damit die
  /// Kette genau den gebuchten Betrag erklaert.
  ({double basis, double daempfer, double artFaktor, double kosten})
      huerdenRechnung(Huerde h) {
    final basis = switch (h.art) {
      HuerdenArt.unklareSpezifikation => 120.0,
      HuerdenArt.wechselndeAnforderung => 180.0,
      HuerdenArt.widerspruch => 220.0,
      HuerdenArt.kundenGedaechtnis => 100.0,
      HuerdenArt.umbau => 280.0,
      HuerdenArt.plattformwechsel => 520.0,
      HuerdenArt.hardwareAusfall => 360.0,
      HuerdenArt.systemLangsam => 80.0,
      HuerdenArt.datenverlust => 600.0,
      HuerdenArt.qualitaetsAudit => 240.0,
    };
    // Gute Qualitaet daempft: Untergrenze 40 %, damit Huerden spuerbar bleiben.
    final daempfer = (1.4 - s.quality / 100).clamp(0.4, 1.0);
    // GP-LOOP-07: Die Projektart bestimmt, wie teuer ein Defekt ist.
    // Der Faktor wird ueber [projektart] gesetzt; ohne ihn bleibt er 1.0
    // (Rueckfall fuer Software und fuer Tests, die keine Art setzen).
    final artFaktor = projektart?.huerdenFaktor ?? 1.0;
    return (
      basis: basis,
      daempfer: daempfer,
      artFaktor: artFaktor,
      kosten: basis * h.faktor * daempfer * artFaktor,
    );
  }

  /// GP-LOOP-02: Wendet die GEWAEHLTE Reaktion des Spielers auf eine Huerde
  /// an und bucht sie im Hauptbuch (SIM-02). Die Reaktion kommt ZUSAETZLICH
  /// zur bereits gebuchten Huerde — der Spieler waehlt nur, WIE er reagiert.
  /// Gibt eine kurze Beschreibung der Buchung zurueck (fuer die Anzeige).
  String wendeReaktionAn(Huerde h, HuerdenReaktion r) {
    if (r.kapital != 0) {
      buche(
        h.day,
        'Reaktion: ${r.titel}',
        'Antwort auf Hürde: ${h.titel}',
        r.kapital,
        LedgerArt.huerde,
      );
    }
    s.setzeFuerEngine(
      quality: (s.quality + r.qualitaet).clamp(0, 100),
      openBugs: (s.openBugs + r.bugs).clamp(0, 999),
    );
    if (r.tage > 0) {
      // Zeit-Wirkung: das Release schiebt sich um die gewaehlten Tage.
      s.setzeFuerEngine(
        releaseVerzug: s.releaseVerzug + r.tage,
        projektTage: s.projektTage + r.tage,
      );
      buche(
        h.day,
        'Reaktion: ${r.titel}',
        '+${r.tage} Tage Verzug',
        0,
        LedgerArt.verzug,
      );
    }
    return r.wirkungen.isEmpty ? 'Keine Aenderung' : r.wirkungen.join(' · ');
  }

  /// Wendet die Huerde an, bucht die Kosten und passt die Kennzahlen an.
  void wendeHuerdeAn(Huerde h) {
    // DAR-04: Faktoren VOR jeder Qualitaets-Aenderung lesen — so erklaert die
    // Ursachenkette der Buchung genau den gebuchten Betrag.
    final r = huerdenRechnung(h);
    final kosten = r.kosten;
    // UI-08: der Prozentwert als EIGENE Zahl — so steht im Anzeigetext kein
    // Bezeichner mit ae/oe/ue ($prozent statt des Feldnamens).
    final prozent = (r.daempfer * 100).round();
    final kette = <String>[
      'Qualität ${s.quality.toStringAsFixed(0)} dämpft auf $prozent %',
      if (r.artFaktor != 1.0)
        'Projektart-Faktor ${r.artFaktor.toStringAsFixed(2)}',
    ];
    switch (h.art) {
      case HuerdenArt.unklareSpezifikation:
      case HuerdenArt.wechselndeAnforderung:
      case HuerdenArt.widerspruch:
      case HuerdenArt.kundenGedaechtnis:
        // Nacharbeit kostet Geld und drueckt die Qualitaet.
        s.setzeFuerEngine(quality: (s.quality - 1.5 * h.faktor).clamp(0, 100));
        buche(h.day, 'Hürde: ${h.titel}',
            'Nacharbeit — Schwere ${h.schwere.name}', -kosten, LedgerArt.huerde,
            kette: kette);
        break;
      case HuerdenArt.systemLangsam:
        // Wartezeit kostet Geld, aber keine Qualitaet.
        buche(
            h.day,
            'Hürde: ${h.titel}',
            'Wartezeit auf Builds — Schwere ${h.schwere.name}',
            -kosten,
            LedgerArt.huerde,
            kette: kette);
        break;
      case HuerdenArt.qualitaetsAudit:
        // Audit deckt Nachlaessigkeit auf: Qualitaet UND Reputation leiden.
        s.setzeFuerEngine(
          quality: (s.quality - 1.5 * h.faktor).clamp(0, 100),
          reputation: (s.reputation - 0.5 * h.faktor).clamp(0, 100),
        );
        buche(
            h.day,
            'Hürde: ${h.titel}',
            'Audit-Nacharbeit — Schwere ${h.schwere.name}',
            -kosten,
            LedgerArt.huerde,
            kette: kette);
        break;
      case HuerdenArt.umbau:
        // Wissensverlust: Qualitaet runter, offene Bugs hoch.
        s.setzeFuerEngine(
          quality: (s.quality - 2.5 * h.faktor).clamp(0, 100),
          reputation: (s.reputation - 1.5 * h.faktor).clamp(0, 100),
          openBugs: s.openBugs + 1,
        );
        buche(
            h.day,
            'Hürde: ${h.titel}',
            'Einarbeitung + Wissensverlust — Schwere ${h.schwere.name}',
            -kosten,
            LedgerArt.huerde,
            kette: kette);
        break;
      case HuerdenArt.plattformwechsel:
        // Portierung: teuer, frisst Qualitaet, erzeugt TECHNISCHE Schuld.
        // OEK-05 (Review 5): Portierung ist kein Bankkredit, sondern
        // technische Schuld (reine Kennzahl, kein Zins, keine Insolvenzwirkung).
        s.setzeFuerEngine(
          quality: (s.quality - 2.0 * h.faktor).clamp(0, 100),
          techDebt: s.techDebt + 800.0 * h.faktor,
        );
        buche(
            h.day,
            'Hürde: ${h.titel}',
            'Portierung + ${(800 * h.faktor).toStringAsFixed(0)} Tech-Debt',
            -kosten,
            LedgerArt.huerde,
            kette: kette);
        break;
      case HuerdenArt.hardwareAusfall:
        // Ausfall: Reputation leidet, Arbeit steht.
        s.setzeFuerEngine(
          reputation: (s.reputation - 2.0 * h.faktor).clamp(0, 100),
        );
        buche(
            h.day,
            'Hürde: ${h.titel}',
            'Ausfallzeit — Schwere ${h.schwere.name}',
            -kosten,
            LedgerArt.huerde,
            kette: kette);
        break;
      case HuerdenArt.datenverlust:
        // Rueckgriff auf altes Backup: Arbeit ist weg.
        s.setzeFuerEngine(
          quality: (s.quality - 3.0 * h.faktor).clamp(0, 100),
          reputation: (s.reputation - 1.0 * h.faktor).clamp(0, 100),
        );
        buche(
            h.day,
            'Hürde: ${h.titel}',
            'Wiederherstellung — Schwere ${h.schwere.name}',
            -kosten,
            LedgerArt.huerde,
            kette: kette);
        break;
    }
    // #121: Der Titel ist eine eigene Kennzahl — NICHT aus dem Buchungstext
    // rekonstruiert. Ein geaenderter Anzeigetext aendert die Zaehlung nicht.
    s.ergaenzeHuerdenTitel(h.titel);
    s.setzeFuerEngine(
      huerden: s.huerden + 1,
      blockiert: h.schwere == HuerdenSchwere.schwer,
    );
  }

  /// Ein neuer Tag beginnt: Blockade der schweren Huerde faellt weg.
  /// Schwere Huerden kosten einen zusaetzlichen Arbeitstag (verloreneTage).
  void huerdenTagAbschluss() {
    if (s.blockiert) {
      s.setzeFuerEngine(
        verloreneTage: s.verloreneTage + 1,
        blockiert: false,
      );
    }
  }

  /// Wie viele Tage sich das Release durch [h] verschiebt (A + B).
  ///
  /// A — die verlorenen Arbeitstage: ein blockierter Tag ist ein Tag, an dem
  ///     nichts vorangeht. Das erklaert sich selbst.
  /// B — der Aufhol-Puffer: bis Board, Tests und Vertrauen wieder stehen,
  ///     kostet die Aufholjagd ZUSAETZLICH Zeit. Genau das passiert im
  ///     echten Projekt: der Ausfall ist ein Tag, die Folgen sind zwei.
  ///
  /// Der Puffer ist bei leichten Huerden bewusst 1 und nicht 0: auch eine
  /// kleine Stoerung reisst den Rhythmus ein. Und er sinkt, wenn die
  /// Qualitaet hoch ist — gute Arbeit faengt Stoerungen auf. Wer Puffer
  /// eingeplant hat, verliert weniger. Das ist die Lektion des Papers.
  int verlaengerungFuer(Huerde h) {
    // BAL-06 / BAL-09: Gute Qualität (relativ zum Projektfortschritt),
    // niedrige Bug-Last und kontrollierte Tech-Debt bestimmen die
    // Puffer-Schwelle des Teams gegenüber dem Umgebungsdruck (h.druck).
    final erwarteteTopQualitaet = 62.0 + (h.day * 0.25).clamp(0.0, 22.0);
    final erwarteteSolideQualitaet = 46.0 + (h.day * 0.14).clamp(0.0, 14.0);
    final topDebtGrenze = h.day >= 74 ? 2600.0 : 900.0;
    final solideDebtGrenze = h.day >= 74 ? 3400.0 : 1850.0;
    final topZustand = s.quality >= erwarteteTopQualitaet &&
        s.openBugs <= 3 &&
        s.techDebt <= topDebtGrenze;
    final soliderZustand = s.quality >= erwarteteSolideQualitaet &&
        s.openBugs <= 3 &&
        s.techDebt <= solideDebtGrenze;
    final angespannt = s.quality >= 34 && s.openBugs <= 6 && s.techDebt <= 4800;
    final pufferSchwelle = topZustand
        ? 83
        : soliderZustand
            ? 66
            : angespannt
                ? 40
                : 0;
    final gepuffert = h.druck < pufferSchwelle;
    final istMeilenstein = HuerdenGenerator.meilensteine.contains(h.day);
    return switch (h.schwere) {
      HuerdenSchwere.leicht => gepuffert ? 0 : 1,
      HuerdenSchwere.mittel =>
        gepuffert ? (istMeilenstein ? 1 : 0) : (soliderZustand ? 1 : 2),
      HuerdenSchwere.schwer => gepuffert
          ? ((istMeilenstein || h.day % 15 == 0) ? 1 : 0)
          : (soliderZustand ? 2 : 3),
    };
  }

  /// Verschiebt das Release-Datum um [h] und bucht den Verzug.
  ///
  /// Wird direkt beim Anwenden gerufen: der Verzug gehoert in dasselbe
  /// Hauptbuch wie die Kosten, sonst kann die Anzeige luegen (SIM-02).
  ///
  /// SELBSTBEGRENZUNG (2026-09-27, gemessene Ursache): Der Verzug wird
  /// gedeckelt auf [maxVerzugAnteil] der geplanten Periode. Ohne Deckel
  /// war das System divergent — 40 geplante Tage wurden 2.539, weil die
  /// Huerden-Dichte an der wachsenden Periode hing und die Rampe sich
  /// durch dieselbe wachsende Groesse normalisierte. Ein Projekt darf
  /// sich verspaeten, aber nicht in eine andere Groessenordnung kippen:
  /// der Deckel macht den Verzug zu einer Verschlechterung INNERHALB
  /// desselben Spiels, nicht zu einem Abbruch des Spiels.
  static const double maxVerzugAnteil = 0.5;

  void verlaengereRelease(Huerde h) {
    // #118: Der Deckel muss an der GEPLANTEN Periode haengen, nicht an der
    // gewachsenen. `s.projektTage` ist "geplant + bisheriger Verzug" und
    // waechst mit jeder Verlaengerung selbst mit; die Bedingung
    // `verzug >= projektTage * 0,5` greift dann erst bei verzug ~ geplant
    // (rund 100 %) statt bei 50 %. Die geplante Periode ist deshalb
    // `projektTage - verlaufenerVerzug`.
    final geplanteTage = s.projektTage - s.releaseVerzug;
    final deckel = (geplanteTage * maxVerzugAnteil).floor();
    final rest = deckel - s.releaseVerzug;
    final tage = rest <= 0 ? 0 : verlaengerungFuer(h).clamp(0, rest);
    s.setzeFuerEngine(
      releaseVerzug: s.releaseVerzug + tage,
      projektTage: s.projektTage + tage,
    );
    buche(
      h.day,
      'Release verschoben: ${h.titel}',
      tage == 0
          ? 'Kein weiterer Verzug — Puffer ausgeschöpft (${h.schwere.name})'
          : '+$tage Tage Verzug (${h.schwere.name})',
      0,
      LedgerArt.verzug,
    );
  }
}
