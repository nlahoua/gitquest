// Token-Speicher: wo das LLM-Token des Spielers liegt — und wo nicht.
//
// DIE REGEL, DIE NICHT VERHANDELBAR IST:
//   Das Token des Spielers darf NIRGENDS landen, wo es das Geraet
//   verlaesst oder wo es ein anderer lesen kann:
//     * nicht ins Spiel-Repository,
//     * nicht in den Spielstand / den Export,
//     * nicht in die Logs,
//     * nicht in eine Klartext-Datei ohne ausdrueckliche Zustimmung.
//
// DESHALB KEIN `shared_preferences`:
//   Das Paket klingt harmlos, ist aber ein Plugin mit Plattform-Kanal und
//   nativem Code (Android/iOS/Web) — und es legt Werte KLARTEXT ab
//   (Android: XML, iOS: .plist). Fuer ein Geheimnis ist das die falsche
//   Ablage, und wir braeuchten dafuer drei Plattform-Implementierungen.
//
// DIE LOESUNG STATTDESSEN:
//   Ein reines Dart-Interface mit zwei Umsetzungen.
//     * [NurImSpeicher] — Standard. Das Token lebt im Arbeitsspeicher und
//       ist beim Schliessen der App weg. Ein Neustart heisst: neu eingeben.
//       Das ist unbequem und genau deshalb richtig als Vorgabe.
//     * [DateiSpeicher] — optional, nur auf ausdrueckliche Zustimmung, und
//       legt die Datei AUSSERHALB des Repositories ab.
//
//   Beide sind ohne Plattform testbar (SIM-01): kein Kanal, kein Netz,
//   kein Plugin. Der Test kann den Speicher befragen, ohne die App zu
//   starten.

import '../core/datei_speicher_plattform.dart';

/// Wo das Token liegt — der Vertrag, den die UI kennt.
///
/// Die UI fragt nie, WIE gespeichert wird; sie liest und schreibt nur.
abstract class TokenSpeicher {
  /// Das gespeicherte Token, oder null, wenn keines da ist.
  Future<String?> lies();

  /// Legt das Token ab. Ein leerer Wert loescht es.
  Future<void> schreib(String token);

  /// Entfernt das Token — fuer den "Abmelden"-Knopf.
  Future<void> loesche();

  /// Kurze Beschreibung fuer die UI, damit der Spieler weiss, worauf er
  /// sich einlaesst. Z. B. "nur bis zum Schliessen der App".
  String get beschreibung;

  /// Ob dieser Speicher das Token ueber einen Neustart hinweg behaelt.
  bool get istDauerhaft;
}

/// Der Standard: das Token lebt nur im Arbeitsspeicher.
///
/// Beim Schliessen der App ist es weg. Unbequem — und die richtige
/// Vorgabe, weil ein Geheimnis im RAM nichts hinterlaesst, was man
/// spaeter finden koennte.
class NurImSpeicher implements TokenSpeicher {
  String? _token;

  @override
  Future<String?> lies() async => _token;

  @override
  Future<void> schreib(String token) async {
    final sauber = token.trim();
    _token = sauber.isEmpty ? null : sauber;
  }

  @override
  Future<void> loesche() async => _token = null;

  @override
  String get beschreibung => 'nur bis zum Schliessen der App';

  @override
  bool get istDauerhaft => false;
}

/// Optional: eine Datei AUSSERHALB des Repositories.
///
/// Nur, wenn der Spieler ausdruecklich zustimmt. Der Pfad wird von aussen
/// hereingereicht — diese Klasse kennt KEINEN Standardpfad und kann
/// deshalb nicht versehentlich ins Repository schreiben.
///
/// Die Datei ist Klartext. Das ist ein bewusster Kompromiss: wer sein
/// Token behalten will, bezahlt ihn mit einer lesbaren Datei auf dem
/// eigenen Geraet. Deshalb ist [istDauerhaft] true und [beschreibung]
/// sagt es klar.
class DateiSpeicher implements TokenSpeicher {
  /// Der volle Pfad. Muss ausserhalb des Repositories liegen; die Klasse
  /// prueft das NICHT selbst — sie kann es nicht wissen. Der Aufrufer
  /// traegt die Verantwortung, und die UI fragt vorher nach.
  final String pfad;

  const DateiSpeicher(this.pfad);

  @override
  Future<String?> lies() => liesPlattformText(pfad, sessionOnly: true);

  @override
  Future<void> schreib(String token) async {
    final sauber = token.trim();
    if (sauber.isEmpty) return loesche();
    await schreibPlattformText(pfad, sauber, sessionOnly: true);
  }

  @override
  Future<void> loesche() => loeschPlattformText(pfad, sessionOnly: true);

  @override
  String get beschreibung => 'in einer Datei auf diesem Geraet (Klartext)';

  @override
  bool get istDauerhaft => true;
}
