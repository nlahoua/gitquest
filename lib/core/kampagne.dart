// SD-07 — Kampagne und Rekorde (Review 3).
//
// WARUM DIESE DATEI:
//   [szenario.dart] beschreibt Szenarien als BAUSTEINE (Art, Kunde, Vertrag,
//   Team) — aber es gab keinen WEG: man konnte jedes Szenario jederzeit
//   starten, ohne etwas dafuer getan zu haben. Und es gab kein GEDAECHTNIS:
//   ein Ergebnis war nach dem Schliessen des Berichts weg. Beides zusammen
//   macht aus dem Spiel keine Kampagne, sondern eine Sammlung von Einzelproben.
//
//   Diese Datei baut die beiden fehlenden Teile als reinen, headless
//   pruefbaren Kern (Flutter-frei, SIM-01):
//
//     * [Kampagne] — die Szenarien als WEG. Das erste ist offen, jedes
//       weitere schaltet sich frei, sobald im VORGEFANGENEN genug Sterne
//       erreicht sind. Sterne SIND damit der Fortschritt, nicht eine
//       Endnote.
//     * [Rekordbuch] — REKORDE je Szenario UND Seed, persistent ueber eine
//       injizierte [RekordSpeicher]-Ablage (dasselbe Muster wie der
//       Meta-Loop in [spiel_dynamik.dart]). Ein neuer Rekord wird ERKANNT
//       ([RekordEintrag.istNeuerRekord]) — die Ansicht feiert ihn mit der
//       vorhandenen Sterne-Feier-Mechanik.
//
// REINES Dart (keine Flutter-Abhaengigkeit) — headless testbar.

import 'szenario.dart';
import 'sterne.dart';

// ---------------------------------------------------------------------------
// Rekorde je Szenario und Seed
// ---------------------------------------------------------------------------

/// Ein abgelegter Rekord: die BESTE je erreichte Sternzahl und das beste
/// Ergebnis (Score in EUR) fuer ein Szenario unter einem Seed.
///
/// WARUM JE SEED: derselbe Seed laeuft identisch (SIM-01). Ein Rekord ohne
/// Seed waere nicht vergleichbar — zwei Partien mit verschiedenen Seeds sind
/// verschiedene Aufgaben. Der Seed gehoert damit in den Schluessel.
class RekordEintrag {
  /// Wie viele Sterne wurden im besten Lauf erreicht (0..3).
  final int sterne;

  /// Das beste Ergebnis (Report-Score / Endstand) in EUR.
  final double score;

  const RekordEintrag({required this.sterne, required this.score});

  /// Der leere Rekord (noch nie gespielt).
  static const RekordEintrag leer = RekordEintrag(sterne: 0, score: 0);

  /// Ein neuer Lauf ist ein NEUER REKORD, wenn er mehr Sterne hat ODER
  /// (bei gleicher Sternzahl) ein besseres Ergebnis. Sterne wiegen schwerer
  /// als Geld: sie sind das eigentliche Mass des Wegs.
  bool istNeuerRekord(int neueSterne, double neuerScore) {
    if (neueSterne > sterne) return true;
    if (neueSterne < sterne) return false;
    return neuerScore > score;
  }

  /// Die beste Fassung aus altem Rekord und neuem Lauf.
  RekordEintrag besserVon(int neueSterne, double neuerScore) {
    if (istNeuerRekord(neueSterne, neuerScore)) {
      return RekordEintrag(sterne: neueSterne, score: neuerScore);
    }
    return this;
  }

  Map<String, Object?> toJson() => {'sterne': sterne, 'score': score};

  static RekordEintrag fromJson(Map<String, Object?> json) => RekordEintrag(
        sterne: (json['sterne'] as num?)?.toInt() ?? 0,
        score: (json['score'] as num?)?.toDouble() ?? 0,
      );

  @override
  String toString() =>
      'RekordEintrag($sterne★, ${score.toStringAsFixed(0)} EUR)';
}

/// Das Ergebnis EINES Laufs, wie das Rekordbuch es aufnimmt.
class LaufErgebnis {
  final String szenarioId;
  final String seed;
  final Sterne sterne;
  final double score;

  const LaufErgebnis({
    required this.szenarioId,
    required this.seed,
    required this.sterne,
    required this.score,
  });

  /// Der Schluessel, unter dem der Rekord abgelegt wird.
  String get schluessel => Rekordbuch.schluessel(szenarioId, seed);
}

/// Die Ablage der Rekorde — injizierbar, damit der Kern headless pruefbar
/// bleibt (kein Plugin, kein Plattform-Kanal; Muster wie der Meta-Loop).
abstract class RekordSpeicher {
  /// Der gespeicherte JSON-Text, oder null, wenn nichts da ist.
  Future<String?> lies();

  /// Legt die Rekorde als JSON-Text ab.
  Future<void> schreib(String json);
}

/// In-Memory-Implementierung fuer Tests.
class RekordSpeicherImSpeicher implements RekordSpeicher {
  String? _json;
  @override
  Future<String?> lies() async => _json;
  @override
  Future<void> schreib(String json) async => _json = json;
}

/// Das Rekordbuch: die besten Ergebnisse je Szenario und Seed.
///
/// Es kennt KEINE Zeit und keinen Zufall — nur ein Nachschlagewerk, das
/// waechst, wenn der Spieler besser wird.
class Rekordbuch {
  final Map<String, RekordEintrag> _eintraege;

  Rekordbuch([Map<String, RekordEintrag>? eintraege])
      : _eintraege = {...?eintraege};

  /// Der Schluessel aus Szenario und Seed. Ein leerer Seed ist ein gueltiger
  /// Seed (das Standardspiel) — er bekommt den Platzhalter 'standard'.
  static String schluessel(String szenarioId, String seed) {
    final s = seed.trim().isEmpty ? 'standard' : seed.trim();
    return '$szenarioId::$s';
  }

  /// Der Rekord zu einem Schluessel — leer, wenn noch nie gespielt.
  RekordEintrag fuer(String schluessel) =>
      _eintraege[schluessel] ?? RekordEintrag.leer;

  /// Der Rekord fuer Szenario und Seed (bequeme Fassung von [fuer]).
  RekordEintrag fuerSzenario(String szenarioId, String seed) =>
      fuer(schluessel(szenarioId, seed));

  /// Nimmt ein Lauf-Ergebnis auf und meldet, ob es ein NEUER REKORD war.
  ///
  /// Das ist die eine Stelle, an der das Rekordbuch waechst — die Ansicht
  /// ruft sie nach dem Abschluss und feiert bei `true`.
  bool aufnehmen(LaufErgebnis e) {
    final k = e.schluessel;
    final alt = fuer(k);
    final neu = alt.istNeuerRekord(e.sterne.anzahl, e.score);
    if (neu) {
      _eintraege[k] = alt.besserVon(e.sterne.anzahl, e.score);
    }
    return neu;
  }

  /// Alle Rekorde (nur lesbar) — fuer Anzeige und Tests.
  Map<String, RekordEintrag> get alle => Map.unmodifiable(_eintraege);

  /// Die beste je erreichte Sternzahl eines Szenarios ueber ALLE Seeds —
  /// das ist die Zahl, die ueber das Freischalten entscheidet.
  int besteSterne(String szenarioId) {
    var beste = 0;
    for (final e in _eintraege.entries) {
      if (e.key.startsWith('$szenarioId::')) {
        if (e.value.sterne > beste) beste = e.value.sterne;
      }
    }
    return beste;
  }

  Map<String, Object?> toJson() => {
        for (final e in _eintraege.entries) e.key: e.value.toJson(),
      };

  static Rekordbuch fromJson(Map<String, Object?> json) => Rekordbuch({
        for (final e in json.entries)
          e.key:
              RekordEintrag.fromJson((e.value as Map).cast<String, Object?>()),
      });
}

// ---------------------------------------------------------------------------
// Kampagne: die Szenarien als Weg
// ---------------------------------------------------------------------------

/// Der Stand eines Szenarios im Weg.
class KampagnenPosten {
  final Szenario szenario;

  /// Ist dieses Szenario spielbar? Das erste ist immer offen, jedes weitere
  /// erst, wenn das VORHERIGE die geforderte Sternzahl erreicht hat.
  final bool offen;

  /// Die beste je erreichte Sternzahl im vorherigen Szenario (fuer die
  /// Anzeige „x von y Sternen").
  final int besteSterne;

  /// Wie viele Sterne im vorherigen Szenario noetig waren (0 fuers erste).
  final int schwelle;

  const KampagnenPosten({
    required this.szenario,
    required this.offen,
    required this.besteSterne,
    required this.schwelle,
  });

  /// Wie viele Sterne fehlen noch zum Freischalten (0 = offen).
  int get fehlendeSterne =>
      offen ? 0 : (schwelle - besteSterne).clamp(0, Sterne.maximum);
}

/// Die Kampagne: Szenarien als Weg, Sterne schalten frei.
///
/// Die Autoritaet ueber „wie viele Sterne noetig sind" liegt hier, an EINER
/// Stelle. Standard ist EIN Stern je Stufe: wer das vorige Szenario
/// ueberhaupt schafft (Release), darf weiter. Ein hoeheres Ziel waere eine
/// haertere Kampagne — die Schwelle ist deshalb konfigurierbar.
class Kampagne {
  /// Wie viele Sterne im vorigen Szenario noetig sind, um weiterzukommen.
  final int schwelleProStufe;

  /// Die Szenarien in Weg-Reihenfolge (aus dem Katalog).
  final List<Szenario> weg;

  const Kampagne({this.schwelleProStufe = 1, this.weg = SzenarioKatalog.alle});

  /// Die Kampagne aus einem Rekordbuch ableiten — der Weg mit Offen/zu.
  List<KampagnenPosten> wegMitStand(Rekordbuch buch) {
    final posten = <KampagnenPosten>[];
    var vorherBeste = 0;
    var vorherSchwelle = 0;
    var offen = true; // das erste Szenario ist immer offen
    for (var i = 0; i < weg.length; i++) {
      final s = weg[i];
      if (i > 0) {
        // Offen, wenn das VORHERIGE Szenario genug Sterne hat.
        offen = vorherBeste >= schwelleProStufe;
        vorherSchwelle = schwelleProStufe;
      } else {
        vorherSchwelle = 0;
      }
      posten.add(KampagnenPosten(
        szenario: s,
        offen: i == 0 || offen,
        besteSterne: buch.besteSterne(s.id),
        schwelle: vorherSchwelle,
      ));
      vorherBeste = buch.besteSterne(s.id);
    }
    return posten;
  }

  /// Das NAECHSTE offene, aber noch nicht gemeisterte Szenario — der
  /// Vorschlag fuer „weiter spielen". Meisterhaft = 3 Sterne.
  Szenario naechstesOffenes(Rekordbuch buch) {
    for (final p in wegMitStand(buch)) {
      if (p.offen && p.besteSterne < Sterne.maximum) return p.szenario;
    }
    return weg.last;
  }

  /// Ist die Kampagne durchgespielt? Alle Szenarien offen UND gemeistert.
  bool durchgespielt(Rekordbuch buch) {
    final p = wegMitStand(buch);
    return p.every((x) => x.offen && x.besteSterne >= Sterne.maximum) &&
        p.length == weg.length;
  }

  /// Wie viele Sterne die ganze Kampagne bisher gesammelt hat (Summe je
  /// Szenario, bestes Ergebnis ueber alle Seeds).
  int gesammelteSterne(Rekordbuch buch) =>
      weg.fold(0, (s, sz) => s + buch.besteSterne(sz.id));

  /// Die maximal moegliche Sternzahl der Kampagne.
  int get maximalSterne => weg.length * Sterne.maximum;

  /// Baut die Kampagne aus dem echten Katalog.
  static Kampagne standard({int schwelleProStufe = 1}) =>
      Kampagne(schwelleProStufe: schwelleProStufe);
}
