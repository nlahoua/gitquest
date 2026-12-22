// Spielstand — die laufende Partie als serialisierbarer Wert.
//
// DAS PROBLEM
//   Bisher baute `_SpielShellState.initState` die Firma und den
//   Planungs-Zyklus bei jedem Betreten FRISCH auf. Verlaesst der Spieler
//   die App (Home-Taste, App-Tod, Prozess-Neustart), war die Partie weg:
//   Tag, Kapital, Qualitaet, geplante Stories, Reviews, Erfahrungswerte
//   — alles. Ein "Weiterspielen" gab es nicht, nur "neu starten".
//
// DIE LOESUNG
//   Ein reiner Dart-Wert [Spielstand], der ALLES traegt, was noetig ist,
//   um eine Partie exakt fortzusetzen:
//     * die Konfiguration (Firma, Projektart, Kapital, Sprintlaenge, ...),
//     * den Zeiger (Tag, Phase),
//     * das Zahlenwerk der Firma (Engine-State + Kalender/Sprints),
//     * den Planungs-Zyklus (Entwuerfe, fertig/uebersprungen/gebucht, ...).
//   Dazu die Schnittstelle [SpielstandSpeicher] mit zwei Umsetzungen —
//   genau das Muster aus `spiel_dynamik.dart`/`token_speicher.dart`:
//   keine Plattform, kein Plugin, headless per `dart run` pruefbar.
//
// WAS NICHT HINEINGEHOERT (und deshalb nicht drin ist)
//   * Das LLM-Token. Es lebt im [TokenSpeicher] und NUR dort. Der
//     Spielstand ist eine Datei/Speicher-Map, die das Geraet verlaesst/
//     exportiert werden kann — ein Geheimnis darin waere ein Leck.
//     KEIN Feld dieses Werts nennt ein Token, und [toJson] schreibt keins.
//   * Abgeleitete Anzeigewerte (Progression, Kundenfeedback): sie kommen
//     beim Wiederherstellen aus den Rohdaten, nicht aus dem Stand.
//
// ROBUSTHEIT
//   [fromJson] wirft NICHT bei fehlenden oder unbekannten Feldern. Ein
//   aelterer Stand (weniger Felder) und ein neuerer (mehr Felder) laden
//   beide: fehlende Felder fallen auf Defaults, unbekannte werden
//   ignoriert. Ein Schema-Wechsel darf eine laufende Partie nicht toeten.

import 'dart:convert';

import 'akademie.dart';
import 'backlog.dart';
import 'datei_speicher_plattform.dart';
import 'economy.dart';
import 'firma.dart';
import 'git_flow.dart';
import 'maschinen_backlog.dart' show BacklogQuelle;
import 'planung_zyklus.dart';
import 'planung.dart';
import 'projektart.dart';
import 'schaetzung.dart';
import 'scrum.dart';
import 'team_regeln.dart';
import 'teamwahl.dart';
import 'vertrag.dart';

/// Das Format-Kennzeichen. Aendert sich die Struktur unvereinbar, wird
/// diese Zahl erhoeht — [SpielstandLader] haengt dann eine Migration ein.
///
/// Version 2 (Review 5, TEC-03): Die [EngineState]-Felder tragen jetzt die
/// Ergebnissicht (`ergebnis`) neben der Kasse. Ein Stand der Version 1 hat
/// das Feld nicht — die Migration [migration1zu2] ergaenzt es und zieht
/// alte Partien sauber hoch, statt sie zu verwerfen.
///
/// Version 3 (Review 6, GF-02): Der Git-Flow-Verlauf (`repoVerlauf`) wird
/// gespeichert. Ein Stand der Version ≤ 2 hat ihn nicht — die Migration
/// [migration2zu3] legt einen Ersatzverlauf aus den Zaehlern (`merges`,
/// `reverted`) an, wie es der alte `GitTree` tat.
///
/// Version 4 (Review 11, SPS-05): Ergaenzt Felder fuer Akademie-Fortschritt,
/// Team-Aenderungen, Start-Team, erledigte Review-Tage, Raetsel-Aufstieg und
/// Buero-Momente. Die Migration [migration3zu4] zieht Version-3-Staende mit
/// sicheren Standardwerten auf Version 4 hoch.
///
/// Version 5 (ROL-06): Ergaenzt `aktiveRolle` und `geseheneRollenKarten`
/// fuer das Rollen-Dashboard. [migration4zu5] zieht Version-4-Staende hoch.
const int spielstandVersion = 5;

// ---------------------------------------------------------------------------
// AV-04 — Schemaversion und Migration
// ---------------------------------------------------------------------------
//
// DAS PROBLEM
//   Der Stand trug zwar eine `version`, sie wurde aber nur MITGESCHRIEBEN und
//   beim Lesen NIE ausgewertet: [Spielstand.fromJson] ist bewusst tolerant und
//   legt ein hoehere/unbekannte Version stillschweigend als die aktuelle aus.
//   Ein Stand aus einer KUENFTIGEN App-Version (mehr Felder, andere Bedeutung)
//   wuerde damit als "heutiger" Stand geladen — im schlimmsten Fall still
//   falsch, ohne dass jemand es merkt.
//
// DIE LOESUNG
//   Die Versionspolitik wird EINE pruefbare Stelle ([SpielstandLader]):
//     * GENAU die aktuelle Version  -> direkt laden.
//     * eine BEKANNTE aeltere Version -> ueber die Migrationsliste hochziehen,
//       dann laden.
//     * eine UNBEKANNTE (hoehere/groessere, kuenftige) Version -> KLAR
//       verwerfen statt still falsch laden.
//   Damit ist "nie still falsch" eine Zusicherung des Codes, nicht des
//   Zufalls. Reines Dart (kein Widget) und damit headless pruefbar.

/// Wie eine geladene Partie ausging — das Ergebnis von [SpielstandLader.laden].
///
/// Statt eines nackten [Spielstand] (oder null) macht das Ergebnis den GRUND
/// sichtbar: ein verworfenen Stand laesst sich in der UI erklaeren, ein
/// migrierter laesst sich protokollieren. So gibt es kein stilles Falschladen.
enum SpielstandLadeStatus {
  /// Kein Stand vorhanden (leerer Speicher). Kein Fehler.
  leer,

  /// Stand der aktuellen Schemaversion, unveraendert geladen.
  geladen,

  /// Stand einer bekannten aelteren Version, sauber hochgezogen.
  migriert,

  /// Stand mit UNBEKANNTER (zu neuer) Version — KLAR verworfen.
  verworfen,

  /// Text war kein gueltiges JSON — KLAR verworfen.
  unlesbar,
}

/// Das Ergebnis eines Ladevorgangs. Traegt neben dem Stand auch den GRUND.
class SpielstandLadung {
  final SpielstandLadeStatus status;

  /// Der geladene (ggf. migrierte) Stand. Nur bei [geladen]/[migriert] gesetzt.
  final Spielstand? stand;

  /// Die Version, die im Rohdaten stand (fuer Meldung/Protokoll). -1 = unbekannt.
  final int rohVersion;

  /// Ein KLARTEXT-Grund, wenn verworfen/unlesbar — fuer die Meldung im UI.
  final String? meldung;

  const SpielstandLadung._(this.status,
      {this.stand, this.rohVersion = -1, this.meldung});

  const SpielstandLadung.leer() : this._(SpielstandLadeStatus.leer);

  const SpielstandLadung.geladen(Spielstand s, int v)
      : this._(SpielstandLadeStatus.geladen, stand: s, rohVersion: v);

  const SpielstandLadung.migriert(Spielstand s, int von)
      : this._(SpielstandLadeStatus.migriert,
            stand: s,
            rohVersion: von,
            meldung: 'Spielstand von Format $von auf $spielstandVersion '
                'hochgezogen.');

  const SpielstandLadung.verworfen(int v, String meldung)
      : this._(SpielstandLadeStatus.verworfen, rohVersion: v, meldung: meldung);

  const SpielstandLadung.unlesbar(String meldung)
      : this._(SpielstandLadeStatus.unlesbar, meldung: meldung);

  bool get ok => stand != null;
}

/// Eine Migration von Schemaversion [von] auf [auf].
///
/// Der Umwandler bekommt die ROHDATEN-Map einer aelteren Version und liefert
/// die Rohdaten der naechsten Version. Er darf fehlende Felder ergaenzen und
/// muss die `version` fortschreiben. Bewusst auf der Map-Ebene (nicht auf
/// [Spielstand]): so kann eine Migration Felder anlegen, die es im alten
/// [Spielstand]-Konstruktor noch gar nicht gab.
typedef SpielstandMigration = Map<String, Object?> Function(
    Map<String, Object?> roh);

/// Ein Schritt der Migrationskette: von [von] nach [auf].
class Migrationsschritt {
  final int von;
  final int auf;
  final SpielstandMigration umwandeln;

  /// Ein Satz, warum es diesen Schritt gibt — fuer Test und Protokoll.
  final String begruendung;

  const Migrationsschritt({
    required this.von,
    required this.auf,
    required this.umwandeln,
    required this.begruendung,
  });
}

/// Die Migrationsliste: JEDER bekannte Versionssprung steht hier EINMAL.
///
/// Heute gibt es nur Version 1 — die Liste ist deshalb NOCH leer. Sie ist
/// dennoch die eine Stelle, an der die naechsten drei Schemas testbar
/// eingetragen werden: ein neuer Eintrag `{von: 1, auf: 2, ...}` genuegt, und
/// [SpielstandLader] zieht alte Staende automatisch hoch. Ein Stand mit einer
/// Version, die NICHT in dieser Kette liegt, wird verworfen (nie still falsch).
const List<Migrationsschritt> spielstandMigrationen = [
  Migrationsschritt(
    von: 1,
    auf: 2,
    begruendung: 'Review 5 (OEK-03): Kasse und Ergebnis getrennt. Ein '
        'Stand der Version 1 kennt die Ergebnissicht noch nicht; die '
        'Migration setzt sie aus dem Kapital fort (das Ergebnis war bis '
        'hierher gleich der Kasse).',
    umwandeln: migration1zu2,
  ),
  Migrationsschritt(
    von: 2,
    auf: 3,
    begruendung: 'Review 6 (GF-02): Der Git-Flow-Verlauf wird gespeichert. '
        'Ein Stand der Version 2 hat ihn noch nicht; die Migration legt '
        'einen Ersatzverlauf aus den Zaehlern (merges, reverted) an — so '
        'wie es der alte GitTree tat.',
    umwandeln: migration2zu3,
  ),
  Migrationsschritt(
    von: 3,
    auf: 4,
    begruendung:
        'Review 11 (SPS-05): Ergaenzt Felder fuer Akademie-Fortschritt, '
        'Team-Aenderungen, erledigte Review-Tage, Raetsel-Aufstieg und '
        'Buero-Momente mit sicheren Standardwerten.',
    umwandeln: migration3zu4,
  ),
  Migrationsschritt(
    von: 4,
    auf: 5,
    begruendung:
        'ROL-06: Ergaenzt aktiveRolle (Standard ceo) und geseheneRollenKarten '
        'fuer das Rollen-Dashboard.',
    umwandeln: migration4zu5,
  ),
];

/// Die Migration von Schemaversion 1 auf 2 (Review 5, OEK-03).
///
/// WARUM SIE NOETIG IST:
///   Version 1 kannte nur EINEN Topf (`kapital` = Kasse UND Ergebnis).
///   Version 2 trennt beide. Ein alter Stand hat kein Feld `ergebnis`;
///   ohne Migration fiele es auf 0 zurueck — und die Partie saehe aus, als
///   haette sie nie Geld verdient.
///
/// WAS SIE TUT:
///   Sie setzt `ergebnis` auf denselben Wert wie `kapital`. Das ist die
///   EHRLICHE Fortsetzung: bis Version 1 waren Kasse und Ergebnis per
///   Definition dasselbe (der eine Topf), also ist das bisherige Kapital
///   der beste bekannte Schaetzwert fuer das bisherige Ergebnis. Ab jetzt
///   laufen beide getrennt weiter.
Map<String, Object?> migration1zu2(Map<String, Object?> roh) {
  final ergebnis = roh['ergebnis'] ?? roh['kapital'];
  return {
    ...roh,
    'ergebnis': ergebnis,
  };
}

/// Die Migration von Schemaversion 2 auf 3 (Review 6, GF-02).
///
/// Alte Staende (≤ 2) haben keinen [repoVerlauf]; der Versionsgraph wurde
/// bisher aus den Zaehlern `merged`/`reverted` gebaut. Der Ersatzverlauf
/// rekonstruiert genau diese Zaehler als Ereignisse — der Graph bleibt beim
/// Laden derselbe wie vorher, ohne einen alten Stand zu verwerfen.
Map<String, Object?> migration2zu3(Map<String, Object?> roh) {
  final merges = roh['merged'] is num ? (roh['merged'] as num).toInt() : 0;
  final reverted =
      roh['reverted'] is num ? (roh['reverted'] as num).toInt() : 0;
  return {
    ...roh,
    'repoVerlauf': [
      for (final e in GitFlow.ersatzVerlauf(merges: merges, reverted: reverted))
        e.toJson(),
    ],
  };
}

/// Die Migration von Schemaversion 3 auf 4 (Review 11, SPS-05).
///
/// Ergaenzt die nach Version 3 hinzugefuegten Felder fuer Akademie-Lernpfad,
/// Team-Aenderungen, erledigte Review-Tage und Raetsel-Aufstiegs-Sprint mit
/// ihren Standardwerten, falls sie in einem Stand der Version 3 noch fehlen.
Map<String, Object?> migration3zu4(Map<String, Object?> roh) {
  return {
    ...roh,
    'raetselLetzterAufstiegSprint': roh['raetselLetzterAufstiegSprint'] ?? -1,
    'erledigteReviewTage': roh['erledigteReviewTage'] ?? const <int>[],
    'teamAenderungen':
        roh['teamAenderungen'] ?? const TeamAenderungen().toJson(),
    'akademieFortschritt':
        roh['akademieFortschritt'] ?? const LernpfadFortschritt().toJson(),
  };
}

/// ROL-06: Migration von Schemaversion 4 auf 5 fuer Rollen-Dashboards.
Map<String, Object?> migration4zu5(Map<String, Object?> roh) {
  return {
    ...roh,
    'aktiveRolle': roh['aktiveRolle'] ?? 'ceo',
    'geseheneRollenKarten': roh['geseheneRollenKarten'] ?? const <String>[],
  };
}

/// Laedt Rohdaten unter Beruecksichtigung der Schemaversion.
///
/// DIE eine Stelle, an der die Versionspolitik entschieden wird. [fromJson]
/// bleibt die tolerante Feld-Ebene; diese Klasse stellt die VERSIONS-Ebene
/// davor: bekannt -> migrieren, unbekannt/zu neu -> verwerfen.
class SpielstandLader {
  final int zielVersion;
  final List<Migrationsschritt> migrationen;

  const SpielstandLader({
    this.zielVersion = spielstandVersion,
    this.migrationen = spielstandMigrationen,
  });

  /// Wertet die Rohdaten aus. Wirft NICHT.
  SpielstandLadung ausRoh(Map<String, Object?> roh) {
    final rohVersion = roh['version'];
    final version = rohVersion is int
        ? rohVersion
        : (rohVersion is num ? rohVersion.toInt() : -1);

    // Kein Versionsfeld: als aelteste bekannte Version behandeln, wenn es
    // 1 ist (der einzigen, die es vor dem Feld gab) — sonst verwerfen.
    final basisVersion = version < 0 ? 1 : version;

    if (basisVersion == zielVersion) {
      return SpielstandLadung.geladen(Spielstand.fromJson(roh), basisVersion);
    }

    // Zu NEU (groesser als Ziel): nie als aktuell interpretieren.
    if (basisVersion > zielVersion) {
      return SpielstandLadung.verworfen(
        basisVersion,
        'Spielstand hat Format $basisVersion — diese App kennt nur bis '
        '$zielVersion. Bitte die App aktualisieren. Der Stand wurde nicht '
        'geladen, damit nichts still falsch wird.',
      );
    }

    // Aelter: die Migrationskette durchlaufen. Fehlt ein Schritt, verwerfen.
    var aktuell = Map<String, Object?>.from(roh);
    var versionJetzt = basisVersion;
    final gesehen = <int>{};
    while (versionJetzt < zielVersion) {
      final schritt = _schrittVon(versionJetzt);
      if (schritt == null || !gesehen.add(versionJetzt)) {
        return SpielstandLadung.verworfen(
          basisVersion,
          'Für den Spielstand von Format $basisVersion fehlt ein '
          'Migrationsschritt (hängt bei $versionJetzt). Der Stand wurde '
          'nicht geladen.',
        );
      }
      aktuell = Map<String, Object?>.from(schritt.umwandeln(aktuell));
      // Der Schritt MUSS weiterschreiben — sonst Endlosschleife.
      aktuell['version'] = schritt.auf;
      versionJetzt = schritt.auf;
    }

    return SpielstandLadung.migriert(
      Spielstand.fromJson(aktuell),
      basisVersion,
    );
  }

  Migrationsschritt? _schrittVon(int von) {
    for (final s in migrationen) {
      if (s.von == von) return s;
    }
    return null;
  }

  /// Der bequeme Weg aus dem gespeicherten JSON-TEXT. Kein gueltiges JSON oder
  /// kein Objekt -> KLAR als unlesbar gemeldet, statt still null.
  SpielstandLadung ausText(String text) {
    final gesauebert = text.trim();
    if (gesauebert.isEmpty) {
      return const SpielstandLadung.unlesbar('Der gespeicherte Text ist leer.');
    }
    try {
      final decoded = jsonDecode(gesauebert);
      if (decoded is! Map) {
        return const SpielstandLadung.unlesbar(
            'Der gespeicherte Stand ist kein Objekt.');
      }
      return ausRoh({for (final e in decoded.entries) '${e.key}': e.value});
    } catch (_) {
      return const SpielstandLadung.unlesbar(
          'Der gespeicherte Stand ist kein gültiges JSON.');
    }
  }

  /// Der Weg aus dem [SpielstandSpeicher]: liest und wertet in EINEM Schritt
  /// aus. Leerer Speicher -> [SpielstandLadeStatus.leer] (kein Fehler).
  Future<SpielstandLadung> ausSpeicher(SpielstandSpeicher speicher) async {
    final text = await speicher.lies();
    if (text == null || text.trim().isEmpty) {
      return const SpielstandLadung.leer();
    }
    return ausText(text);
  }
}

/// Der vollstaendige, serialisierbare Zustand einer laufenden Partie.
///
/// Bewusst ein FLACHER Datenwert: alle Felder oeffentlich, alle Felder
/// JSON-tauglich. Die Umwandlung in/aus den Kern-Objekten ([Firma],
/// [PlanungsZyklus]) passiert an genau zwei Stellen — hier.
///
/// SPS-02: UEBERSICHT ALLER SHELL-FELDER (gespeichert vs. fluechtig):
/// - [firma] (Kapital, Ergebnis, Ruf, Qualitaet, Schulden, Bugs, PRs, ...) -> gespeichert
/// - [_zyklus] (Entwuerfe, fertige/uebersprungene Sprints, Review-Urteile) -> gespeichert
/// - [_teamAenderungen] (Aufstockungen, Entlassungen) -> gespeichert (teamAenderungen)
/// - [_akademieFortschritt] (Lernpfad, Stufe, Abzeichen, Fehlerstapel) -> gespeichert (akademieFortschritt)
/// - [_startTeam] (gewaehlte Rollenbesetzung) -> gespeichert (startTeam)
/// - [_kiAbo] -> gespeichert (im Engine-Zustand der Firma)
/// - [_entscheidungen] -> gespeichert (offeneEntscheidungen)
/// - [_achievements] -> gespeichert (verlieheneAchievements)
/// - [_teamRegelnAktiv] -> gespeichert (teamRegelnAktiv)
/// - [_huerdenSichtbarkeit] -> fluechtig, weil Zaehler pro Tag bei Wiederaufnahme frisch zaehlen
/// - [_zuletztGesehenerTag] -> gespeichert im Spielstand/Profil
/// - [_wartendeToasts], [_aktiverToastEntry], [_toastPruefTimer] -> fluechtig, da reine UI-Animation/Meldung
/// - [_kartenDialogOffen], [_kartenHeuteGezeigt], [_kartenHeuteTag] -> fluechtig, UI-Dialogzustand
/// - [_kapitalVorher] -> fluechtig, Startwert fuer UI-Zaehler-Animation
/// - [_leichteHuerdenFeed], [_sprungZusammenfassung] -> fluechtig, Tagesbenachrichtigungen
/// - [_takt], [_taktPuls] -> fluechtig, UI-Taktsteuerung
/// - [_berater], [_llmTransport] -> fluechtig, konfiguriert ueber Einstellungen
/// - [_einstellungen] -> gespeichert im dauerhaften Spielerprofil (SPS-03)
/// - [_tokenSpeicher] -> fluechtig, Sicherheitsregel: Token bleibt nur im RAM
/// - [_feedback] -> fluechtig, Plattform-Kanal
class Spielstand {
  /// Format-Version (siehe [spielstandVersion]).
  final int version;

  // ---- Konfiguration (die Wahl beim Start) --------------------------------

  final String firmenname;
  final Projektart projektart;
  final int startKapital;
  final int projektTage; // geplante Periode
  final int sprintTage;
  final bool mitDailies;
  final bool mitTutorial;

  /// GP-LOOP-06: Der Seed der Partie. Bestimmt die Folge der Huerdenarten,
  /// der Repo-Signale und der Schwellen. Leer = kein Seed gesetzt.
  final String seed;

  /// GP-ONB-02: Der gefuehrte erste Sprint (Free-Tier-Einstieg).
  final bool gefuehrterSprint;

  /// SE-06: Die Partie ist BEENDET (Abschluss gebaut). Ein solcher Stand
  /// ist nicht mehr [fortsetzbar]; der naechste App-Start zeigt den
  /// Abschluss statt der Startauswahl.
  final bool abgeschlossen;

  // ---- Zeiger in der Partie -----------------------------------------------

  /// Der aktuelle Spieltag.
  final int tag;

  /// Der Index der aktiven Phase (Werkzeugleiste).
  final int phaseIndex;

  // ---- Zahlenwerk der Firma (Engine-State) --------------------------------

  final double kapital;

  /// OEK-03 (Review 5): Das Ergebnis (Erfolg) — getrennt von der Kasse
  /// ([kapital]). Beide sind Summen aus den Buchungswirkungen; nur
  /// erfolgswirksame Buchungen zaehlen hier.
  final double ergebnis;
  final double reputation;
  final double quality;
  final double debt;

  /// OEK-05 (Review 5): Die technische Schuld als reine Kennzahl, getrennt
  /// von der Finanzschuld ([debt]). Ohne Zins, ohne Insolvenzwirkung.
  final double techDebt;
  final int openBugs;
  final int merged;
  final int reverted;
  final int reviews;
  final bool ciGreen;
  final int huerden;
  final int verloreneTage;
  final bool blockiert;
  final int releaseVerzug;
  final int engineProjektTage;
  final double zeremonienErsparnis;

  /// #121: Titel der eingetretenen Huerden (Kennzahl, kein Geldbetrag).
  final List<String> huerdenTitel;

  /// Spaß-Strategie 1: die IDs der getroffenen Entscheidungen.
  final List<String> getroffeneEntscheidungen;

  /// Die IDs der bereits BEANTWORTETEN Entscheidungen (der Wiederaufnahme-
  /// Guard der Engine). Getrennt von [getroffeneEntscheidungen]: das sind
  /// die OPTION-IDs (Score), dies sind die ENTSCHEIDUNGS-IDs (Guard).
  final List<String> beantworteteEntscheidungen;

  /// GP-LOOP-03: die bereits gebuchten Zeremonien (Schluessel "tag:art").
  /// Der Wiederaufnahme-Guard — sonst koennte eine Zeremonie nach dem
  /// Neustart erneut gebucht werden.
  final List<String> gebuchteZeremonien;

  // ---- Kalender / Scrum ----------------------------------------------------

  /// Die tatsaechliche Projektperiode des ScrumPlans. Der Plan selbst wird
  /// beim Wiederherstellen aus [projektTage] + Verlaengerung neu gebaut —
  /// Sprints und Zeremonien sind deterministisch (SIM-01), also reicht die
  /// Periodenlaenge, um sie EXAKT zu rekonstruieren.
  final int scrumTatsaechlicheTage;

  // ---- Planungs-Zyklus -----------------------------------------------------

  /// Je Sprint die IDs des Entwurfs (Zieh-Reihenfolge), plus der Backlog-
  /// Override des Entwurfs (null = voller Backlog der Projektart).
  final Map<int, List<Anforderung>> entwuerfe;
  final Map<int, List<Anforderung>?> entwurfBacklogOverride;

  /// Die Sprints, deren Planning fertig/uebersprungen ist.
  final List<int> fertig;
  final List<int> uebersprungen;

  /// Das Review-Ergebnis und -Urteil je Sprint (Sprint -> Zeile).
  final Map<int, String> reviewErgebnisse;

  /// Die Urteile je Story je Sprint: Sprint -> Liste von (storyId, fertig,
  /// grund). Reicht, um [ReviewUrteil] wiederherzustellen.
  final Map<int, List<({String storyId, bool fertig, String grund})>>
      reviewUrteile;

  /// Die Sprints, deren Review gebucht ist; und deren Erfahrung uebernommen.
  final List<int> reviewGebucht;
  final List<int> belegUebernommen;

  /// Die Erfahrungswerte (x, y, label).
  final List<({double x, double y, String label})> beleg;

  /// Fertig abgenommene bzw. zurueckgewanderte Story-IDs.
  final List<String> erledigt;
  final List<String> zurueckgewandert;

  // ---- Offene Entscheidung (Spaß-Strategie 1) ------------------------------

  /// Die IDs der dem Spieler aktuell vorgelegten Entscheidungen. Die
  /// Entscheidungs-TEXTE werden deterministisch aus dem Katalog rekonstruiert
  /// (Tag + Art) — gespeichert wird nur, OB und WELCHE id offen ist.
  final List<String> offeneEntscheidungen;

  /// GP-RET-05: die IDs der bereits verliehenen Auszeichnungen.
  final List<String> verlieheneAchievements;

  /// SD-01: Die TEAM-REGELN des Spielers (Regelart.name -> RegelHaltung.name).
  /// Sie gehoeren zum Spielstand — sonst faengt eine fortgesetzte Partie
  /// wieder mit der Standardhaltung an.
  final Map<String, String> teamRegeln;

  /// SD-01: Wurden die Team-Regeln je bewusst geaendert? Nur dann wirken sie
  /// taeglich in der Engine (Bestandsschutz fuer die Balancing-Groessen).
  final bool teamRegelnAktiv;

  /// GF-02: Der Git-Flow-Verlauf — jedes verarbeitete Signal und jede
  /// Git-Flow-Aktion in Reihenfolge. `GitFlow.aus` baut daraus den
  /// Versionsgraphen.
  final List<GitFlowEreignis> repoVerlauf;

  /// CR-08: Die IDs der bereits beantworteten Code-Raetsel. Ein Raetsel
  /// kommt erst wieder, wenn der Katalog der Stufe erschoepft ist.
  final List<String> beantworteteRaetsel;

  /// CR-10: Die IDs der RICHTIG geloesten Code-Raetsel (fuer die Statistik).
  final List<String> geloesteRaetsel;

  /// CR-07: Die Schwierigkeits-Stufe der Code-Raetsel (1..3). Waechst mit
  /// richtigen Antworten — deshalb gehoert sie in den Spielstand (VER-01).
  final int raetselStufe;

  /// FIX-03: Der Sprint des letzten Stufenaufstiegs (-1 = noch keiner).
  final int raetselLetzterAufstiegSprint;

  /// FIX-01: Bereits beantwortete Review-Anfrage-Tage.
  final List<int> erledigteReviewTage;

  /// SPS-02: Team-Aenderungen (Aufstockungen, Entlassungen) der Partie.
  final TeamAenderungen teamAenderungen;

  /// SPS-02: Der Fortschritt in der Akademie waehrend dieser Partie.
  final LernpfadFortschritt akademieFortschritt;

  /// TW-03: Gewaehltes Start-Team (falls vorhanden).
  final List<Rolle>? startTeam;

  /// VK-06 / SPS-05: Begrenzungs-Zaehler fuer Buero-Momente.
  final int? letzterKaffeepauseTag;
  final int? letzterHackathonSprint;
  final int? letzterUeberraschungTag;

  /// ROL-06: Aktive Rollenperspektive und bereits gesehene Rollen-Karten.
  final String aktiveRolle;
  final List<String> geseheneRollenKarten;

  /// Vollständiges Hauptbuch für exakte F5-/Neustart-Persistenz von
  /// Geldfluss, Bilanz, Reichweite, Investitionen und Abschlussbericht.
  /// Optional und abwärtskompatibel (leere Liste in älteren v5-Ständen).
  final List<LedgerEntry> ledger;

  /// Dauerhafter täglicher Fixkosten-Nachlass aus Investitionen (inkl. ESG)
  /// und Scope-Kürzung. Optional und abwärtskompatibel (0 in älteren v5-Ständen).
  final double fixkostenNachlass;

  /// Vom Spieler gewählte Prozessphasen (z. B. inklusive optionaler Phase
  /// `betrieb`). Optional und abwärtskompatibel (leer in älteren v5-Ständen).
  final List<String> aktivePhasen;

  const Spielstand({
    this.version = spielstandVersion,
    required this.firmenname,
    required this.projektart,
    required this.startKapital,
    required this.projektTage,
    required this.sprintTage,
    required this.mitDailies,
    required this.mitTutorial,
    this.seed = '',
    this.gefuehrterSprint = false,
    this.abgeschlossen = false,
    required this.tag,
    required this.phaseIndex,
    required this.kapital,
    required this.ergebnis,
    required this.reputation,
    required this.quality,
    required this.debt,
    required this.techDebt,
    required this.openBugs,
    required this.merged,
    required this.reverted,
    required this.reviews,
    required this.ciGreen,
    required this.huerden,
    required this.verloreneTage,
    required this.blockiert,
    required this.releaseVerzug,
    required this.engineProjektTage,
    required this.zeremonienErsparnis,
    this.huerdenTitel = const [],
    this.getroffeneEntscheidungen = const [],
    this.beantworteteEntscheidungen = const [],
    this.gebuchteZeremonien = const [],
    required this.scrumTatsaechlicheTage,
    this.entwuerfe = const {},
    this.entwurfBacklogOverride = const {},
    this.fertig = const [],
    this.uebersprungen = const [],
    this.reviewErgebnisse = const {},
    this.reviewUrteile = const {},
    this.reviewGebucht = const [],
    this.belegUebernommen = const [],
    this.beleg = const [],
    this.erledigt = const [],
    this.zurueckgewandert = const [],
    this.offeneEntscheidungen = const [],
    this.verlieheneAchievements = const [],
    this.teamRegeln = const {},
    this.teamRegelnAktiv = false,
    this.repoVerlauf = const [],
    this.beantworteteRaetsel = const [],
    this.geloesteRaetsel = const [],
    this.raetselStufe = 1,
    this.raetselLetzterAufstiegSprint = -1,
    this.erledigteReviewTage = const [],
    this.teamAenderungen = const TeamAenderungen(),
    this.akademieFortschritt = const LernpfadFortschritt(),
    this.startTeam,
    this.letzterKaffeepauseTag,
    this.letzterHackathonSprint,
    this.letzterUeberraschungTag,
    this.aktiveRolle = 'ceo',
    this.geseheneRollenKarten = const [],
    this.ledger = const [],
    this.fixkostenNachlass = 0,
    this.aktivePhasen = const [],
  });

  // -------------------------------------------------------------------------
  // Fortsetzbarkeit
  // -------------------------------------------------------------------------

  /// Ist diese Partie noch im Gange (also automatisch fortsetzbar)?
  ///
  /// WICHTIG: Das ist die EINE Definition von "fortsetzbar" — die UI
  /// entscheidet NICHT selbst, ob beim Start direkt ins Spiel gesprungen
  /// wird. Kriterium: das Projekt laeuft noch. Abgeschlossen ist es, wenn
  /// der Spieltag die (tatsaechliche) Projektperiode erreicht hat.
  ///
  /// `engineProjektTage` ist die um Verzug verlaengerte Periode — dieselbe
  /// Zahl, die die Shell als [projektTage] fuehrt. Ein Stand, der rechnerisch
  /// ueber das Ende hinaus ist, gilt als beendet und wird NICHT fortgesetzt.
  bool get fortsetzbar {
    // SE-06: Ein beendeter Stand ist NIE fortsetzbar — auch wenn Tag und
    // Periode rechnerisch noch Luft liessen.
    if (abgeschlossen) return false;
    final ende = engineProjektTage > 0 ? engineProjektTage : projektTage;
    return tag < ende;
  }

  // -------------------------------------------------------------------------
  // Serialisierung
  // -------------------------------------------------------------------------

  /// Als JSON-taugliche Map. NUR Rohdaten — kein Token, keine Funktion.
  Map<String, Object?> toJson() => {
        'version': version,
        // Konfiguration
        'firmenname': firmenname,
        'projektart': projektart.name,
        'startKapital': startKapital,
        'projektTage': projektTage,
        'sprintTage': sprintTage,
        'mitDailies': mitDailies,
        'mitTutorial': mitTutorial,
        'seed': seed,
        'gefuehrterSprint': gefuehrterSprint,
        'abgeschlossen': abgeschlossen,
        // Zeiger
        'tag': tag,
        'phaseIndex': phaseIndex,
        // Engine-State
        'kapital': kapital,
        // OEK-03 (Review 5): Kasse (`kapital`) und Ergebnis sind getrennt.
        'ergebnis': ergebnis,
        'reputation': reputation,
        'quality': quality,
        'debt': debt,
        // OEK-05 (Review 5): Die technische Schuld (Kennzahl), getrennt von
        // der Finanzschuld (`debt`).
        'techDebt': techDebt,
        'openBugs': openBugs,
        'merged': merged,
        'reverted': reverted,
        'reviews': reviews,
        'ciGreen': ciGreen,
        'huerden': huerden,
        'verloreneTage': verloreneTage,
        'blockiert': blockiert,
        'releaseVerzug': releaseVerzug,
        'engineProjektTage': engineProjektTage,
        'zeremonienErsparnis': zeremonienErsparnis,
        'huerdenTitel': huerdenTitel,
        'getroffeneEntscheidungen': getroffeneEntscheidungen,
        'beantworteteEntscheidungen': beantworteteEntscheidungen,
        'gebuchteZeremonien': gebuchteZeremonien,
        // Kalender
        'scrumTatsaechlicheTage': scrumTatsaechlicheTage,
        // Planungs-Zyklus
        //
        // ACHTUNG: `jsonEncode` verlangt STRING-Schluessel. Die Maps des
        // Zyklus haben int-Schluessel (Sprint-Nummern) — sie werden hier
        // zu '${nr}' und beim Lesen (asEntwuerfe & Co.) wieder zu int.
        'entwuerfe': {
          for (final e in entwuerfe.entries) '${e.key}': e.value,
        },
        'entwurfBacklogOverride': {
          for (final e in entwurfBacklogOverride.entries) '${e.key}': e.value,
        },
        'fertig': fertig,
        'uebersprungen': uebersprungen,
        'reviewErgebnisse': {
          for (final e in reviewErgebnisse.entries) '${e.key}': e.value,
        },
        'reviewUrteile': {
          for (final e in reviewUrteile.entries)
            '${e.key}': [
              for (final u in e.value)
                <String, Object?>{
                  'storyId': u.storyId,
                  'fertig': u.fertig,
                  'grund': u.grund,
                },
            ],
        },
        'reviewGebucht': reviewGebucht,
        'belegUebernommen': belegUebernommen,
        'beleg': [
          for (final p in beleg)
            <String, Object?>{'x': p.x, 'y': p.y, 'label': p.label},
        ],
        'erledigt': erledigt,
        'zurueckgewandert': zurueckgewandert,
        // Offene Entscheidung: nur die IDs
        'offeneEntscheidungen': offeneEntscheidungen,
        'verlieheneAchievements': verlieheneAchievements,
        // SD-01: Team-Regeln und ihre Wirkbarkeit
        'teamRegeln': teamRegeln,
        'teamRegelnAktiv': teamRegelnAktiv,
        // GF-02: Git-Flow-Verlauf
        'repoVerlauf': [for (final e in repoVerlauf) e.toJson()],
        // CR-08: beantwortete Raetsel
        'beantworteteRaetsel': beantworteteRaetsel,
        // CR-10: geloeste Raetsel
        'geloesteRaetsel': geloesteRaetsel,
        // CR-07: Raetsel-Schwierigkeits-Stufe
        'raetselStufe': raetselStufe,
        // FIX-03: letzter Stufenaufstieg
        'raetselLetzterAufstiegSprint': raetselLetzterAufstiegSprint,
        // FIX-01: erledigte Review-Tage
        'erledigteReviewTage': erledigteReviewTage,
        // SPS-02: Team-Aenderungen, Akademie-Fortschritt und gewaehltes Start-Team
        'teamAenderungen': teamAenderungen.toJson(),
        'akademieFortschritt': akademieFortschritt.toJson(),
        if (startTeam != null) 'startTeam': [for (final r in startTeam!) r.id],
        if (letzterKaffeepauseTag != null)
          'letzterKaffeepauseTag': letzterKaffeepauseTag,
        if (letzterHackathonSprint != null)
          'letzterHackathonSprint': letzterHackathonSprint,
        if (letzterUeberraschungTag != null)
          'letzterUeberraschungTag': letzterUeberraschungTag,
        'aktiveRolle': aktiveRolle,
        'geseheneRollenKarten': geseheneRollenKarten,
        if (ledger.isNotEmpty) 'ledger': [for (final e in ledger) e.toJson()],
        if (fixkostenNachlass > 0) 'fixkostenNachlass': fixkostenNachlass,
        if (aktivePhasen.isNotEmpty) 'aktivePhasen': aktivePhasen,
      };

  /// JSON-Text — das, was [SpielstandSpeicher] ablegt.
  String toJsonString() => jsonEncode(toJson());

  /// Aus einer Map. ROBUST: fehlende Felder -> Default, unbekannte ignoriert,
  /// falsche Typen werden best-effort gelesen. Wirft NICHT.
  factory Spielstand.fromJson(Map<String, Object?> json) {
    int asInt(Object? v, int fallback) =>
        v is int ? v : (v is num ? v.toInt() : fallback);
    double asDouble(Object? v, double fallback) =>
        v is num ? v.toDouble() : fallback;
    bool asBool(Object? v, bool fallback) => v is bool ? v : fallback;
    String asString(Object? v, String fallback) => v is String ? v : fallback;

    List<String> asStringList(Object? v) => v is List
        ? [
            for (final e in v)
              if (e is String) e
          ]
        : const [];

    List<int> asIntList(Object? v) => v is List
        ? [
            for (final e in v)
              if (e is num) e.toInt()
          ]
        : const [];

    Projektart artVon(Object? v) {
      final name = v is String ? v : '';
      for (final a in Projektart.values) {
        if (a.name == name) return a;
      }
      return Projektart.software; // Default statt Exception
    }

    // Eine Liste von Anforderungen lesen. Liest NEU (Maps mit dem ganzen
    // Datensatz) UND alt (blosse String-IDs -> Katalog nachschlagen).
    List<Anforderung>? asAnforderungsListe(Object? wert) {
      if (wert is! List) return null;
      final out = <Anforderung>[];
      for (final e in wert) {
        if (e is Map) {
          final a = Anforderung.fromJson(
              {for (final x in e.entries) '${x.key}': x.value});
          if (a.id.isNotEmpty) out.add(a);
        } else if (e is String) {
          final a = backlogQuelleFinde(artVon(json['projektart']), e);
          if (a != null) out.add(a);
        }
      }
      return out;
    }

    Map<int, List<Anforderung>> asEntwuerfe(Object? v) {
      final out = <int, List<Anforderung>>{};
      if (v is Map) {
        v.forEach((k, wert) {
          final key = k is num ? k.toInt() : int.tryParse('$k');
          if (key != null) out[key] = asAnforderungsListe(wert) ?? [];
        });
      }
      return out;
    }

    Map<int, List<Anforderung>?> asOverride(Object? v) {
      final out = <int, List<Anforderung>?>{};
      if (v is Map) {
        v.forEach((k, wert) {
          final key = k is num ? k.toInt() : int.tryParse('$k');
          if (key == null) return;
          out[key] = asAnforderungsListe(wert);
        });
      }
      return out;
    }

    // SD-01: String->String-Map lesen (Team-Regeln: Regelart -> Haltung).
    Map<String, String> asStringString(Object? v) {
      final out = <String, String>{};
      if (v is Map) {
        v.forEach((k, wert) {
          if (wert is String) out['$k'] = wert;
        });
      }
      return out;
    }

    Map<int, String> asIntString(Object? v) {
      final out = <int, String>{};
      if (v is Map) {
        v.forEach((k, wert) {
          final key = k is num ? k.toInt() : int.tryParse('$k');
          if (key != null && wert is String) out[key] = wert;
        });
      }
      return out;
    }

    Map<int, List<({String storyId, bool fertig, String grund})>> asUrteile(
        Object? v) {
      final out = <int, List<({String storyId, bool fertig, String grund})>>{};
      if (v is Map) {
        v.forEach((k, wert) {
          final key = k is num ? k.toInt() : int.tryParse('$k');
          if (key == null || wert is! List) return;
          final liste = <({String storyId, bool fertig, String grund})>[];
          for (final e in wert) {
            if (e is Map) {
              liste.add((
                storyId: asString(e['storyId'], ''),
                fertig: asBool(e['fertig'], false),
                grund: asString(e['grund'], ''),
              ));
            }
          }
          out[key] = liste;
        });
      }
      return out;
    }

    List<({double x, double y, String label})> asBeleg(Object? v) {
      final out = <({double x, double y, String label})>[];
      if (v is List) {
        for (final e in v) {
          if (e is Map) {
            out.add((
              x: asDouble(e['x'], 0),
              y: asDouble(e['y'], 0),
              label: asString(e['label'], ''),
            ));
          }
        }
      }
      return out;
    }

    return Spielstand(
      version: asInt(json['version'], spielstandVersion),
      firmenname: asString(json['firmenname'], 'Unsere Firma'),
      projektart: artVon(json['projektart']),
      startKapital: asInt(json['startKapital'], 10000),
      projektTage: asInt(json['projektTage'], 90),
      sprintTage: asInt(json['sprintTage'], 10),
      mitDailies: asBool(json['mitDailies'], false),
      mitTutorial: asBool(json['mitTutorial'], false),
      seed: asString(json['seed'], ''),
      gefuehrterSprint: asBool(json['gefuehrterSprint'], false),
      abgeschlossen: asBool(json['abgeschlossen'], false),
      tag: asInt(json['tag'], 0),
      phaseIndex: asInt(json['phaseIndex'], 0),
      kapital: asDouble(json['kapital'], 10000),
      // OEK-03 (Review 5): Fehlt `ergebnis` (Stand der Version 1), faellt es
      // auf das Kapital zurueck — bis dahin waren Kasse und Ergebnis gleich.
      ergebnis: asDouble(json['ergebnis'], asDouble(json['kapital'], 10000)),
      reputation: asDouble(json['reputation'], 50),
      quality: asDouble(json['quality'], 60),
      debt: asDouble(json['debt'], 0),
      // OEK-05 (Review 5): Fehlt `techDebt` (Stand Version ≤ 2), ist die
      // Kennzahl 0 — die frueher als `debt` gefuehrte technische Schuld ist
      // mit dem Umbau nicht mehr eindeutig zuzuordnen und wird bewusst nicht
      // nachtraeglich erfunden.
      techDebt: asDouble(json['techDebt'], 0),
      openBugs: asInt(json['openBugs'], 0),
      merged: asInt(json['merged'], 0),
      reverted: asInt(json['reverted'], 0),
      reviews: asInt(json['reviews'], 0),
      ciGreen: asBool(json['ciGreen'], true),
      huerden: asInt(json['huerden'], 0),
      verloreneTage: asInt(json['verloreneTage'], 0),
      blockiert: asBool(json['blockiert'], false),
      releaseVerzug: asInt(json['releaseVerzug'], 0),
      engineProjektTage: asInt(json['engineProjektTage'], 90),
      zeremonienErsparnis: asDouble(json['zeremonienErsparnis'], 0),
      huerdenTitel: asStringList(json['huerdenTitel']),
      getroffeneEntscheidungen: asStringList(json['getroffeneEntscheidungen']),
      beantworteteEntscheidungen:
          asStringList(json['beantworteteEntscheidungen']),
      gebuchteZeremonien: asStringList(json['gebuchteZeremonien']),
      scrumTatsaechlicheTage:
          asInt(json['scrumTatsaechlicheTage'], asInt(json['projektTage'], 90)),
      entwuerfe: asEntwuerfe(json['entwuerfe']),
      entwurfBacklogOverride: asOverride(json['entwurfBacklogOverride']),
      fertig: asIntList(json['fertig']),
      uebersprungen: asIntList(json['uebersprungen']),
      reviewErgebnisse: asIntString(json['reviewErgebnisse']),
      reviewUrteile: asUrteile(json['reviewUrteile']),
      reviewGebucht: asIntList(json['reviewGebucht']),
      belegUebernommen: asIntList(json['belegUebernommen']),
      beleg: asBeleg(json['beleg']),
      erledigt: asStringList(json['erledigt']),
      zurueckgewandert: asStringList(json['zurueckgewandert']),
      offeneEntscheidungen: asStringList(json['offeneEntscheidungen']),
      verlieheneAchievements: asStringList(json['verlieheneAchievements']),
      teamRegeln: asStringString(json['teamRegeln']),
      teamRegelnAktiv: asBool(json['teamRegelnAktiv'], false),
      repoVerlauf: [
        for (final e in (json['repoVerlauf'] is List
            ? json['repoVerlauf'] as List
            : const []))
          if (e is Map)
            GitFlowEreignis.fromJson(
                {for (final x in e.entries) '${x.key}': x.value})
      ].whereType<GitFlowEreignis>().toList(),
      beantworteteRaetsel: asStringList(json['beantworteteRaetsel']),
      geloesteRaetsel: asStringList(json['geloesteRaetsel']),
      raetselStufe: asInt(json['raetselStufe'], 1).clamp(1, 3),
      raetselLetzterAufstiegSprint:
          asInt(json['raetselLetzterAufstiegSprint'], -1),
      erledigteReviewTage: asIntList(json['erledigteReviewTage']),
      teamAenderungen: json['teamAenderungen'] is Map
          ? TeamAenderungen.fromJson(
              Map<String, dynamic>.from(json['teamAenderungen'] as Map))
          : const TeamAenderungen(),
      akademieFortschritt: json['akademieFortschritt'] is Map
          ? LernpfadFortschritt.fromJson(
              Map<String, dynamic>.from(json['akademieFortschritt'] as Map))
          : const LernpfadFortschritt(),
      startTeam: json['startTeam'] is List
          ? [
              for (final id in json['startTeam'] as List)
                RollenKatalog.alle.firstWhere(
                  (r) => r.id == id,
                  orElse: () => RollenKatalog.alle.first,
                )
            ]
          : null,
      letzterKaffeepauseTag: json['letzterKaffeepauseTag'] is num
          ? (json['letzterKaffeepauseTag'] as num).toInt()
          : null,
      letzterHackathonSprint: json['letzterHackathonSprint'] is num
          ? (json['letzterHackathonSprint'] as num).toInt()
          : null,
      letzterUeberraschungTag: json['letzterUeberraschungTag'] is num
          ? (json['letzterUeberraschungTag'] as num).toInt()
          : null,
      aktiveRolle: asString(json['aktiveRolle'], 'ceo'),
      geseheneRollenKarten: asStringList(json['geseheneRollenKarten']),
      ledger: [
        for (final e
            in (json['ledger'] is List ? json['ledger'] as List : const []))
          if (e is Map)
            LedgerEntry.fromJson(
              {for (final x in e.entries) '${x.key}': x.value},
            )
      ].whereType<LedgerEntry>().toList(),
      fixkostenNachlass: asDouble(json['fixkostenNachlass'], 0),
      aktivePhasen: asStringList(json['aktivePhasen']),
    );
  }

  /// Aus dem JSON-Text. Wirft nur, wenn der TEXT kein gueltiges JSON ist —
  /// die Feld-Ebene ist robust (siehe [Spielstand.fromJson]).
  static Spielstand? ausJsonString(String text) {
    try {
      final decoded = jsonDecode(text);
      if (decoded is Map) {
        return Spielstand.fromJson(
            {for (final e in decoded.entries) '${e.key}': e.value});
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // -------------------------------------------------------------------------
  // Umwandlung zum Kern und zurueck
  // -------------------------------------------------------------------------

  /// Der Planungs-Zyklus, exakt aus dem gespeicherten Zustand rekonstruiert.
  ///
  /// Sprints und Zeremonien baut [ScrumPlan.fuer]/[ScrumPlan.verlaengertUm]
  /// deterministisch aus der Periodenlaenge — deshalb ueberlebt der Kalender
  /// den Round-Trip, ohne dass er Stueck fuer Stueck gespeichert wird.
  PlanungsZyklus zyklusWiederherstellen() {
    final basis = ScrumPlan.fuer(
      projektTage,
      sprintTage: sprintTage,
      mitDailies: mitDailies,
    );
    final plan = basis.tatsaechlicheTage < scrumTatsaechlicheTage
        ? basis.verlaengertUm(scrumTatsaechlicheTage - basis.tatsaechlicheTage)
        : basis;

    final zyklus = PlanungsZyklus.starten(
      plan,
      sprintTage: sprintTage,
      art: projektart,
    );

    // Entwuerfe (Zieh-Reihenfolge + Backlog-Override). Die Anforderungen
    // kommen jetzt FERTIG aus dem Spielstand (ganzer Datensatz) — inklusive
    // gepflegter Titel/Prioritaeten. Alte Staende mit blosser ID werden in
    // [asEntwuerfe]/[asOverride] ueber den Katalog aufgeloest.
    entwuerfe.forEach((sprint, gezogen) {
      zyklus.setzeEntwurf(
        sprint,
        SprintPlan(
          nummer: sprint,
          sprintTage: sprintTage,
          art: projektart,
          gezogen: gezogen,
          backlogOverride: entwurfBacklogOverride[sprint],
        ),
      );
    });

    for (final s in fertig) {
      zyklus.markiereFertig(s);
    }
    for (final s in uebersprungen) {
      zyklus.markiereUebersprungen(s);
    }
    reviewErgebnisse.forEach(zyklus.setzeErgebnis);
    reviewUrteile.forEach((sprint, urteile) {
      final storyUrteile = <StoryUrteil>[];
      for (final u in urteile) {
        final a = backlogQuelleFinde(projektart, u.storyId);
        if (a != null) storyUrteile.add(StoryUrteil(a, u.fertig, u.grund));
      }
      zyklus.setzeUrteil(
        sprint,
        ReviewUrteil(
          storyUrteile: storyUrteile,
          kundenfeedback: '', // Anzeigetext: nicht Teil des Stands
        ),
      );
    });
    for (final s in reviewGebucht) {
      zyklus.markiereReviewGebucht(s);
    }
    for (final p in beleg) {
      zyklus.fuegeBelegHinzu(SchaetzPunkt(p.x, p.y, label: p.label));
    }
    for (final s in belegUebernommen) {
      zyklus.markiereBelegUebernommen(s);
    }
    for (final id in erledigt) {
      zyklus.setzeErledigt(id);
    }
    for (final id in zurueckgewandert) {
      zyklus.setzeZurueckgewandert(id);
    }
    return zyklus;
  }

  /// Die Firma, exakt aus dem gespeicherten Zustand rekonstruiert.
  Firma firmaWiederherstellen() {
    final engine = EconomyEngine(
      const Balancing(),
      startKapital.toDouble(),
      projektTage,
    );
    // Den Zahlenkern in EINEM Zug setzen (kein Buchungsrauschen).
    engine.s.setzeFuerEngine(
      capital: kapital,
      reputation: reputation,
      quality: quality,
      debt: debt,
      techDebt: techDebt,
      openBugs: openBugs,
      merged: merged,
      reverted: reverted,
      reviews: reviews,
      ciGreen: ciGreen,
      huerden: huerden,
      verloreneTage: verloreneTage,
      blockiert: blockiert,
      releaseVerzug: releaseVerzug,
      projektTage: engineProjektTage,
      zeremonienErsparnis: zeremonienErsparnis,
      fixkostenNachlass: fixkostenNachlass,
      huerdenTitel: huerdenTitel,
      repoVerlauf: repoVerlauf,
    );
    for (final id in getroffeneEntscheidungen) {
      engine.s.ergaenzeEntscheidung(id);
    }
    for (final id in beantworteteEntscheidungen) {
      engine.markiereBeantwortet(id);
    }
    for (final id in beantworteteRaetsel) {
      engine.markiereRaetselBeantwortet(id);
    }
    for (final id in geloesteRaetsel) {
      engine.markiereRaetselGeloest(id);
    }
    engine.setzeRaetselStufe(raetselStufe, raetselLetzterAufstiegSprint);
    for (final t in erledigteReviewTage) {
      engine.markiereReviewTagErledigt(t);
    }
    for (final s in gebuchteZeremonien) {
      engine.markiereZeremonieGebucht(s);
    }
    if (ledger.isNotEmpty) {
      engine.stelleLedgerWiederHer(ledger);
    }

    final scrumBasis = ScrumPlan.fuer(
      projektTage,
      sprintTage: sprintTage,
      mitDailies: mitDailies,
    );
    final scrum = scrumBasis.tatsaechlicheTage < scrumTatsaechlicheTage
        ? scrumBasis.verlaengertUm(
            scrumTatsaechlicheTage - scrumBasis.tatsaechlicheTage)
        : scrumBasis;

    // SD-01: Die Team-Regeln aus dem Stand wiederherstellen. Leer/missing ->
    // Standard (gruendlich), genau wie beim frischen Start.
    final regeln = teamRegeln.isEmpty
        ? TeamRegelsatz.standard()
        : TeamRegelsatz.fromJson(
            {for (final e in teamRegeln.entries) e.key: e.value});

    return Firma(
      firmenname,
      engine,
      projektart: projektart,
      startKapital: startKapital.toDouble(),
      scrum: scrum,
      teamRegeln: regeln,
      letzterKaffeepauseTag: letzterKaffeepauseTag,
      letzterHackathonSprint: letzterHackathonSprint,
      letzterUeberraschungTag: letzterUeberraschungTag,
    );
  }

  /// Baut einen Spielstand AUS einer laufenden Partie. Die eine Stelle, an
  /// der UI-Zustand zu Rohdaten wird — symmetrisch zu [firmaWiederherstellen].
  factory Spielstand.aus({
    required String firmenname,
    required Projektart projektart,
    required int startKapital,
    required int projektTage,
    required int sprintTage,
    required bool mitDailies,
    required bool mitTutorial,
    required int tag,
    required int phaseIndex,
    required Firma firma,
    required PlanungsZyklus zyklus,
    List<String> offeneEntscheidungen = const [],
    List<String> verlieheneAchievements = const [],
    bool teamRegelnAktiv = false,
    bool abgeschlossen = false,
    TeamAenderungen teamAenderungen = const TeamAenderungen(),
    LernpfadFortschritt akademieFortschritt = const LernpfadFortschritt(),
    List<Rolle>? startTeam,
    String aktiveRolle = 'ceo',
    List<String> geseheneRollenKarten = const [],
    List<String> aktivePhasen = const [],
  }) {
    final s = firma.engine.s;
    return Spielstand(
      firmenname: firmenname,
      projektart: projektart,
      startKapital: startKapital,
      projektTage: projektTage,
      sprintTage: sprintTage,
      mitDailies: mitDailies,
      mitTutorial: mitTutorial,
      tag: tag,
      phaseIndex: phaseIndex,
      kapital: s.capital,
      ergebnis: s.ergebnisAus(firma.engine.ledger),
      reputation: s.reputation,
      quality: s.quality,
      debt: s.debt,
      techDebt: s.techDebt,
      openBugs: s.openBugs,
      merged: s.merged,
      reverted: s.reverted,
      reviews: s.reviews,
      ciGreen: s.ciGreen,
      huerden: s.huerden,
      verloreneTage: s.verloreneTage,
      blockiert: s.blockiert,
      releaseVerzug: s.releaseVerzug,
      engineProjektTage: s.projektTage,
      zeremonienErsparnis: s.zeremonienErsparnis,
      huerdenTitel: s.huerdenTitel.toList(),
      repoVerlauf: s.repoVerlauf.toList(),
      getroffeneEntscheidungen: s.entscheidungen.toList(),
      beantworteteEntscheidungen:
          firma.engine.beantworteteEntscheidungen.toList(),
      beantworteteRaetsel: firma.engine.beantworteteRaetsel.toList(),
      geloesteRaetsel: firma.engine.geloesteRaetsel.toList(),
      raetselStufe: firma.engine.raetselStufe,
      raetselLetzterAufstiegSprint: firma.engine.raetselLetzterAufstiegSprint,
      erledigteReviewTage: firma.engine.erledigteReviewTage.toList(),
      gebuchteZeremonien: firma.engine.gebuchteZeremonien,
      scrumTatsaechlicheTage: firma.scrum.tatsaechlicheTage,
      entwuerfe: {
        for (final nr in zyklus.bekannteSprints)
          nr: zyklus.entwurf(nr).gezogen.toList(),
      },
      entwurfBacklogOverride: {
        for (final nr in zyklus.bekannteSprints)
          if (zyklus.entwurfHatOverride(nr))
            nr: zyklus.entwurf(nr).backlog.toList(),
      },
      fertig: zyklus.fertigeSprints,
      uebersprungen: zyklus.uebersprungeneSprints,
      reviewErgebnisse: {
        for (final nr in zyklus.bekannteSprints)
          if (zyklus.ergebnis(nr) != null) nr: zyklus.ergebnis(nr)!,
      },
      reviewUrteile: {
        for (final nr in zyklus.bekannteSprints)
          if (zyklus.urteil(nr) != null)
            nr: [
              for (final u in zyklus.urteil(nr)!.storyUrteile)
                (storyId: u.story.id, fertig: u.fertig, grund: u.grund),
            ],
      },
      reviewGebucht: zyklus.reviewGebuchteSprints,
      belegUebernommen: zyklus.belegUebernommeneSprints,
      beleg: [
        for (final p in zyklus.beleg) (x: p.x, y: p.y, label: p.label),
      ],
      erledigt: zyklus.erledigt.toList(),
      zurueckgewandert: zyklus.zurueckgewandert.toList(),
      offeneEntscheidungen: offeneEntscheidungen,
      verlieheneAchievements: verlieheneAchievements,
      // SD-01: Die Team-Regeln und ihre Wirkbarkeit sichern.
      teamRegeln: firma.teamRegeln.toJson(),
      teamRegelnAktiv: teamRegelnAktiv,
      abgeschlossen: abgeschlossen,
      teamAenderungen: teamAenderungen,
      akademieFortschritt: akademieFortschritt,
      startTeam: startTeam,
      letzterKaffeepauseTag: firma.letzterKaffeepauseTag,
      letzterHackathonSprint: firma.letzterHackathonSprint,
      letzterUeberraschungTag: firma.letzterUeberraschungTag,
      aktiveRolle: aktiveRolle,
      geseheneRollenKarten: geseheneRollenKarten,
      ledger: List<LedgerEntry>.of(firma.engine.ledger),
      fixkostenNachlass: s.fixkostenNachlass,
      aktivePhasen: aktivePhasen,
    );
  }
}

/// Eine Anforderung per ID in der Projektart nachschlagen. Die Aufloesung
/// laeuft ueber die vorhandene [BacklogQuelle] — die eine Stelle, an der
/// die Backlogs der vier Projektarten liegen. Wird beim Wiederherstellen
/// gebraucht, um gespeicherte Story-IDs zurueck in Objekte zu wandeln.
Anforderung? backlogQuelleFinde(Projektart art, String id) =>
    BacklogQuelle.finde(art, id);

// ---------------------------------------------------------------------------
// Die Persistenz-Schnittstelle — genau das Muster aus spiel_dynamik.dart
// ---------------------------------------------------------------------------

/// Wo der Spielstand liegt — der Vertrag, den die UI kennt.
///
/// Wie [PersistenzSchnittstelle] (Meta-Loop) und [TokenSpeicher] eine reine
/// Dart-Abstraktion mit injizierbarer Ablage: die UI fragt nie, WIE
/// gespeichert wird; sie liest/schreibt nur. Damit bleibt der Kern headless
/// pruefbar (SIM-01) — kein Plugin, kein Plattform-Kanal.
abstract class SpielstandSpeicher {
  /// Der gespeicherte JSON-Text, oder null, wenn kein Stand da ist.
  Future<String?> lies();

  /// Legt den Stand als JSON-Text ab.
  Future<void> schreib(String json);

  /// Entfernt den Stand — fuer "Neues Spiel".
  Future<void> loesch();
}

/// In-Memory-Implementierung fuer Tests.
class SpeicherImSpeicher implements SpielstandSpeicher {
  String? _json;

  @override
  Future<String?> lies() async => _json;

  @override
  Future<void> schreib(String json) async => _json = json;

  @override
  Future<void> loesch() async => _json = null;
}

/// Eine Datei AUSSERHALB des Repositories.
///
/// Der Pfad kommt von aussen herein — diese Klasse kennt KEINEN
/// Standardpfad und kann deshalb nicht versehentlich ins Repository
/// schreiben (dasselbe Prinzip wie [DateiSpeicher] fuer das Token). Der
/// Stand ist KEIN Geheimnis, gehoert aber trotzdem nicht in die
/// Versionsverwaltung: er ist Spielerzustand, kein Quelltext.
class DateiSpielstand implements SpielstandSpeicher {
  final String pfad;

  const DateiSpielstand(this.pfad);

  @override
  Future<String?> lies() => liesPlattformText(pfad);

  @override
  Future<void> schreib(String json) => schreibPlattformText(pfad, json);

  @override
  Future<void> loesch() => loeschPlattformText(pfad);
}
