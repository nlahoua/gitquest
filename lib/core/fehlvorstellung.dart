// LRN-06 — Fehlvorstellungen gezielt auflösen.
//
// WOZU
//
// Der Wissenscheck (LRN-05) sagt am Ende, WIE VIELE Fragen sassen und WELCHE
// Lernziele offen blieben (`offeneLernziele`). Das ist ehrlich, aber grob:
// "LZ-14 offen" hilft niemandem weiter. LRN-06 geht einen Schritt weiter und
// benennt den DENKFEHLER — und zwar den, den der Spieler WIRKLICH getippt hat.
//
// WARUM DAS OHNE RATEN GEHT
//
// Die Ablenkungen des Wissenschecks sind keine Zufallszahlen, sondern die
// NAHEN Verwechslungen: Umsatz statt Ergebnis, Schulden statt Eigenkapital,
// die Zahl der Hürden statt der verlorenen Tage. Wer den Umsatz tippt, hält
// den Umsatz für das Ergebnis — genau das ist die Fehlvorstellung. Jede
// falsche Option traegt deshalb schon ihre Kennung (`WissensFrage.
// fehlschluss`, LRN-05); dieses Modul uebersetzt sie in eine Korrektur.
//
// Eine Fehlvorstellung ist IMMER an das bestehende Modell gebunden: sie nennt
// die Regel und die Gegenmassnahme, die es im Spiel gibt. Keine zweite
// Wahrheit, kein erfundener Tipp. Ist ein Denkfehler NICHT benannt, bleibt
// die Korrektur beim Beleg der Frage — lieber der Beleg als eine erfundene
// Diagnose.
//
// SIM-01: reine Werte, kein Random, kein DateTime.

import 'wissenscheck.dart';

/// Eine benannte Fehlvorstellung: eine falsche Antwort, die einem ECHTEN
/// Denkfehler entspricht — nicht bloss "daneben getippt".
class Fehlvorstellung {
  /// Stabile Kennung, z. B. `umsatz-fuer-ergebnis`.
  final String id;

  /// Das Lernziel, zu dem die Fehlvorstellung gehoert (`LZ-14`).
  final String lernziel;

  /// Die beiden verwechselten Begriffe, z. B. `Ergebnis und Umsatz`.
  final String verwechslung;

  /// Was der Spieler angenommen hat — der Denkfehler in seinen Worten.
  final String annahme;

  /// Warum das falsch ist — die Korrektur.
  final String korrektur;

  /// Die Modellregel, aus der die richtige Antwort folgt.
  final String regel;

  /// Was im Spiel hilft, den Fehler kuenftig zu vermeiden.
  final String gegenmassnahme;

  const Fehlvorstellung({
    required this.id,
    required this.lernziel,
    required this.verwechslung,
    required this.annahme,
    required this.korrektur,
    required this.regel,
    required this.gegenmassnahme,
  });

  /// Die Lektion in einem Satz: falsche Annahme und Korrektur.
  String get lektion => '$annahme $korrektur';
}

/// Die bekannten Fehlvorstellungen (LRN-06).
///
/// Je Ablenkung des Wissenschecks genau eine Kennung — dieselbe Verwechslung
/// ergibt immer dieselbe Korrektur. Der Test
/// `test/unit/fehlvorstellung_test.dart` zwingt dazu, dass jede Ablenkung
/// einer Frage hier benannt ist und jede Kennung hier wirklich gebraucht wird.
abstract final class FehlvorstellungsKatalog {
  static const List<Fehlvorstellung> alle = [
    Fehlvorstellung(
      id: 'umsatz-fuer-ergebnis',
      lernziel: 'LZ-14',
      verwechslung: 'Ergebnis und Umsatz',
      annahme: 'Der Umsatz ist der Gewinn.',
      korrektur: 'Der Umsatz ist nur der Erlös — erst nach Abzug des '
          'Aufwands bleibt das Ergebnis.',
      regel: 'Ergebnis = Umsatz − Aufwand.',
      gegenmassnahme: 'In der Firmenakte die Gewinn-und-Verlust-Rechnung '
          'lesen: Ertrag und Aufwand stehen dort getrennt.',
    ),
    Fehlvorstellung(
      id: 'aufwand-fuer-ergebnis',
      lernziel: 'LZ-14',
      verwechslung: 'Ergebnis und Aufwand',
      annahme: 'Der Aufwand ist das Ergebnis.',
      korrektur: 'Der Aufwand ist nur die eine Seite der Rechnung. Das '
          'Ergebnis ist der Saldo aus Umsatz und Aufwand.',
      regel: 'Ergebnis = Umsatz − Aufwand.',
      gegenmassnahme: 'Umsatz und Aufwand getrennt notieren und erst dann '
          'subtrahieren.',
    ),
    Fehlvorstellung(
      id: 'firmenwert-fuer-ergebnis',
      lernziel: 'LZ-14',
      verwechslung: 'Ergebnis und Firmenwert',
      annahme: 'Der Firmenwert ist der Kontostand der Partie.',
      korrektur: 'Der Firmenwert bewertet die Firma (Substanz und Ertrag) — '
          'er ist kein Ergebnis der Periode.',
      regel: 'Ergebnis = Umsatz − Aufwand; der Firmenwert ist eine '
          'Bewertung, kein Konto.',
      gegenmassnahme: 'Firmenwert und Ergebnis nebeneinander lesen und ihre '
          'Herkunft unterscheiden.',
    ),
    Fehlvorstellung(
      id: 'deckung-verneint',
      lernziel: 'LZ-09',
      verwechslung: 'Deckung und ein grosser Abstand',
      annahme: 'Gedeckt ist erst, wenn der Umsatz den Aufwand deutlich '
          'übersteigt.',
      korrektur: 'Die Break-even-Marke ist 100 %: schon bei gleichem Umsatz '
          'wie Aufwand ist gedeckt.',
      regel: 'Gedeckt, sobald Umsatz ≥ Aufwand (Deckungsgrad ≥ 100 %).',
      gegenmassnahme: 'Den Deckungsgrad als Verhältnis rechnen, nicht am '
          'Abstand messen.',
    ),
    Fehlvorstellung(
      id: 'deckung-behauptet',
      lernziel: 'LZ-09',
      verwechslung: 'Deckung und Umsatzhöhe',
      annahme: 'Ein hoher Umsatz deckt jeden Aufwand.',
      korrektur: 'Nicht die Höhe des Umsatzes entscheidet, sondern sein '
          'Verhältnis zum Aufwand.',
      regel: 'Gedeckt, sobald Umsatz ≥ Aufwand (Deckungsgrad ≥ 100 %).',
      gegenmassnahme: 'Umsatz und Aufwand ins Verhältnis setzen, statt nur '
          'auf den Umsatz zu schauen.',
    ),
    Fehlvorstellung(
      id: 'huerdenzahl-fuer-tage',
      lernziel: 'LZ-13',
      verwechslung: 'Zahl der Hürden und verlorene Tage',
      annahme: 'Jede Hürde kostet genau einen Tag.',
      korrektur: 'Eine Hürde ist ein Ereignis, kein Tag. Ihre Kosten stehen '
          'als verlorene Arbeitstage im Spielstand.',
      regel: 'Verlorene Tage = Summe der je Hürde verlorenen Arbeitstage.',
      gegenmassnahme: 'Im Spielstand die verlorenen Tage ablesen, statt die '
          'Hürden zu zählen.',
    ),
    Fehlvorstellung(
      id: 'verzug-fuer-huerdentage',
      lernziel: 'LZ-13',
      verwechslung: 'Verzug und Hürdenzeit',
      annahme: 'Der Verzug ist die von den Hürden verlorene Zeit.',
      korrektur: 'Der Verzug ist der Abstand zwischen geplanter und '
          'tatsächlicher Dauer — die Hürdenzeit ist nur ein Teil davon.',
      regel: 'Verzug = tatsächliche Dauer − geplante Dauer.',
      gegenmassnahme: 'Verzug und Hürdenverlust getrennt ausweisen.',
    ),
    Fehlvorstellung(
      id: 'dauer-fuer-huerdentage',
      lernziel: 'LZ-13',
      verwechslung: 'Projektdauer und Hürdenzeit',
      annahme: 'Die Projektdauer ist die Hürdenzeit.',
      korrektur: 'Die Projektdauer ist die Gesamtzeit des Projekts; die '
          'Hürdenzeit ist nur der darin verlorene Teil.',
      regel: 'Projektdauer = geplante Dauer + Verzug.',
      gegenmassnahme: 'Die Projektdauer und die verlorenen Tage getrennt '
          'lesen.',
    ),
    Fehlvorstellung(
      id: 'schulden-fuer-eigenkapital',
      lernziel: 'LZ-06',
      verwechslung: 'Eigenkapital und Schulden',
      annahme: 'Das Eigenkapital sind die Schulden.',
      korrektur: 'Schulden sind geliehenes Fremdkapital — es gehört dem '
          'Gläubiger, nicht dem Eigentümer.',
      regel: 'Eigenkapital = Aktiva − Verbindlichkeiten.',
      gegenmassnahme: 'In der Bilanz Fremdkapital und Eigenkapital trennen.',
    ),
    Fehlvorstellung(
      id: 'rueckstellungen-fuer-eigenkapital',
      lernziel: 'LZ-06',
      verwechslung: 'Eigenkapital und Rückstellungen',
      annahme: 'Rückstellungen gehören dem Eigentümer.',
      korrektur: 'Rückstellungen sind Fremdkapital: zurückgelegtes Geld für '
          'künftige Verpflichtungen.',
      regel: 'Rückstellungen sind Fremdkapital und mindern das Eigenkapital.',
      gegenmassnahme: 'Rückstellungen in der Bilanz auf der Passivseite zum '
          'Fremdkapital zählen.',
    ),
    Fehlvorstellung(
      id: 'kasse-fuer-eigenkapital',
      lernziel: 'LZ-06',
      verwechslung: 'Eigenkapital und Kasse',
      annahme: 'Die Kasse ist das Eigenkapital.',
      korrektur: 'Die Kasse steht auf der Aktivseite — sie ist, was da ist, '
          'nicht, was gehört.',
      regel: 'Eigenkapital = Aktiva − Verbindlichkeiten; die Kasse ist ein '
          'Aktivum.',
      gegenmassnahme: 'In der Bilanz die Kasse und das Eigenkapital getrennt '
          'lesen.',
    ),
  ];

  /// Nachschlagen ueber die Kennung.
  static Fehlvorstellung? nachId(String id) {
    for (final f in alle) {
      if (f.id == id) return f;
    }
    return null;
  }

  /// Alle bekannten Fehlvorstellungen eines Lernziels.
  static List<Fehlvorstellung> fuerLernziel(String lernziel) =>
      alle.where((f) => f.lernziel == lernziel).toList();
}

/// Ein aufgeloester Denkfehler: die Frage, die getippte Antwort und die
/// Korrektur dazu.
class FehlvorstellungsBefund {
  /// Die Frage, an der es hakte.
  final WissensFrage frage;

  /// Der Index der getippten (falschen) Option.
  final int gewaehlt;

  /// Die benannte Fehlvorstellung — `null`, wenn die Ablenkung (noch) keine
  /// Kennung traegt. Dann wird nichts erfunden.
  final Fehlvorstellung? fehlvorstellung;

  const FehlvorstellungsBefund({
    required this.frage,
    required this.gewaehlt,
    required this.fehlvorstellung,
  });

  /// Der Text der getippten Antwort.
  String get getippt => frage.optionen[gewaehlt];

  /// Der Text der richtigen Antwort.
  String get richtigText => frage.richtigeOption;

  /// Die Korrektur als Spieler-Text (echte Umlaute).
  ///
  /// Ist der Denkfehler benannt, nennt sie Verwechslung, Korrektur, Merkregel
  /// und Gegenmassnahme. Sonst bleibt sie beim Beleg der Frage.
  String get text {
    final kopf = 'Du hast „$getippt" gewählt — richtig war „$richtigText".';
    final f = fehlvorstellung;
    if (f == null) {
      return '$kopf $richtigText folgt aus dem Modell: ${frage.beleg}';
    }
    return '$kopf Offenbar hast du ${f.verwechslung} verwechselt: '
        '${f.annahme} ${f.korrektur} Merkregel: ${f.regel} '
        'So vermeidest du es: ${f.gegenmassnahme}';
  }
}

/// LRN-06: zu jedem falsch beantworteten Check die gezielte Korrektur.
///
/// Richtige Antworten erzeugen KEINEN Befund — wer es weiss, braucht keine
/// Aufloesung. Unbeantwortete Fragen ebenso wenig. Die Reihenfolge ist die der
/// Fragen (deterministisch).
List<FehlvorstellungsBefund> loeseFehlvorstellungenAuf(
  List<WissensFrage> fragen,
  WissenscheckErgebnis ergebnis,
) {
  final befunde = <FehlvorstellungsBefund>[];
  for (final f in fragen) {
    final gewaehlt = ergebnis.gewaehlteAntwort(f.id);
    if (gewaehlt == null) continue; // nicht beantwortet
    if (f.istRichtig(gewaehlt)) continue; // richtig — nichts aufzuloesen
    final id = f.fehlschluss[gewaehlt];
    befunde.add(FehlvorstellungsBefund(
      frage: f,
      gewaehlt: gewaehlt,
      fehlvorstellung: id == null ? null : FehlvorstellungsKatalog.nachId(id),
    ));
  }
  return befunde;
}

/// Die Korrekturen als EIN Text (Spieler-Text, echte Umlaute).
///
/// Sind keine Befunde da, gibt es nichts aufzuloesen — dann sagt der Text das
/// auch, statt eine leere Zeile zu lassen.
String fehlvorstellungsText(List<FehlvorstellungsBefund> befunde) {
  if (befunde.isEmpty) {
    return 'Keine Fehlvorstellung zu korrigieren — die Antworten sassen.';
  }
  return befunde.map((b) => b.text).join('\n');
}
