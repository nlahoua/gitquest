// Architekturtest (#114, #115): Jede Datei unter lib/ muss von
// lib/main.dart aus ERREICHBAR sein — ueber den Import-Graphen.
//
// WARUM: abschluss.dart, berater.dart, settings_skin.dart und
// token_speicher.dart (#114) sowie kunde.dart, vertrag.dart, team.dart,
// kapazitaet.dart und zulassung.dart (#115) waren gebaut und getestet,
// aber aus main.dart nicht erreichbar — rund 3.200 Zeilen Produktcode,
// die Spieler:innen nie sahen. Dieser Test verhindert, dass das Muster
// wiederkommt.
//
// Eine Datei darf bewusst AUSGENOMMEN werden, wenn sie noch nicht
// eingebunden ist — dann steht sie mit Begruendung in der Ausnahmeliste.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Dateien unter lib/, die (noch) NICHT aus main.dart erreichbar sind.
///
/// #115: Auftrag/Vertrag/Team/Kapazitaet sind gebaut und getestet, aber
/// NICHT ins Spiel eingebunden. Der Grund ist eine bewusste Reihenfolge-
/// Entscheidung, kein Versehen:
///   * `team.dart`/`vertrag.dart` rechnen EIGENE Personalkosten. Die Engine
///     bucht heute `tagesFixkosten` (Miete + Gehaelter) als eine Summe.
///     Beides zusammen wuerde Gehaelter DOPPELT buchen. Die Einbindung
///     braucht deshalb zuerst die Aufteilung "Miete" vs. "Gehaelter" und
///     die Schwierigkeits-Stufen (#105: Auftrag/Vertrag ab Stufe 3,
///     Team/Fluktuation ab Stufe 2).
///   * `kunde.dart`/`kapazitaet.dart` brauchen verhandelbare Meilensteine
///     im Spielverlauf; `zulassung.dart` braucht Item-IDs in den Events
///     (die Events tragen heute nur Titel, keine Backlog-IDs).
/// Solange sie nicht eingebunden sind, stehen sie hier mit Begruendung —
/// statt stillschweigend ungenutzt zu verrotten.
const Map<String, String> _ausnahmen = {
  'lib/core/kunde.dart': '#115: verhandelbare Meilensteine fehlen noch.',
  'lib/core/kapazitaet.dart': '#115: haengt an kunde.dart.',
  'lib/core/vertrag.dart': '#115: sonst doppelte Gehaltsbuchung.',
  'lib/core/team.dart': '#115: sonst doppelte Gehaltsbuchung.',
  'lib/core/zulassung.dart': '#115: Events tragen noch keine Item-IDs.',
  'lib/render/buero_ansicht.dart': '#94: Bueransicht (BER-01) noch nicht '
      'eingebunden — eigenes Ticket.',
  // UI-01 (Review 3): Die Buero-Szene gehoert zur (noch nicht eingebundenen)
  // BueroAnsicht und wird nur von dort importiert. Grund siehe buero_ansicht.
  'lib/render/buero_szene.dart': '#94: Zeichnung der BueroAnsicht (BER-01), '
      'haengt an buero_ansicht.dart — eigenes Ticket.',
  // UI-03 (Review 3): Die Ereignisse laufen jetzt ueber ereignis_karte.dart.
  // EntscheidungsKarte/render/entscheidung_skin und wirkung_farbe bleiben als
  // Bausteine liegen, sind aber nicht mehr der Dialog der Spielereignisse.
  'lib/render/entscheidung_skin.dart': 'UI-03: abgeloest durch '
      'render/ereignis_karte.dart; bleibt als Baustein (EntscheidungsKarte) '
      'liegen — Wiedereinbindung offen.',
  'lib/core/wirkung_farbe.dart': 'Wird nur von render/entscheidung_skin.dart '
      'importiert (siehe dort).',
  // PROF-01 (P2): spiel_dynamik.dart ist jetzt ueber das Hauptmenue
  // (Freischaltungen) aus main.dart erreichbar — der Meta-Loop ist damit
  // kein toter Kern mehr. Der Eintrag entfaellt bewusst; der
  // Erreichbarkeits-Test haelt das fest.
  'lib/render/benachrichtigung_lokal.dart': 'Plugin-gestuetzte lokale '
      'Benachrichtigung; flutter_local_notifications liess sich im Container '
      'nicht von pub.dev laden (TLS-Fehler). Bewusst nicht instanziiert — die '
      'App laeuft auf BenachrichtigungAus, bis das Plugin verfuegbar ist.',
  'lib/core/ab_test.dart': 'GP-DATA-04: Die A/B-Zuordnung ist gebaut und '
      'getestet, aber die Experimente sind noch nicht in die Views verdrahtet '
      '(die zwei Fragen betreffen Kopfzeile/Paywall-Text, deren Varianten erst '
      'nach einer Auswertung entschieden werden). Bewusst als reiner Kern — '
      'eigenes Ticket fuer die Verdrahtung.',
  'lib/core/feedback_regel.dart': 'GP-DATA-05: Die Prompt-REGEL ist gebaut '
      'und getestet, aber der native Store-Prompt braucht in_app_review (ein '
      'Plugin, das im Container nicht ladbar ist) und bleibt ein externer '
      'Schritt. Bis dahin ist die Regel bewusst nicht instanziiert.',
  'lib/core/lern_spass_metriken.dart': 'QA-02: Werkzeug zur Messung von '
      'Lern- und Spassmetriken; wird von tool/ und test/ verwendet.',
};

/// Zieht die relativen Imports einer Dart-Datei.
///
/// TEC-06: Eine Datei ist auch dann erreichbar, wenn sie ein `part` einer
/// erreichbaren Bibliothek ist. Die Erweiterungs-Teile der Spiel-Shell
/// (lib/spiel/spiel_shell_teil_*.dart) werden NIRGENDS importiert — sie
/// gehoeren per `part` zu spiel_shell.dart. Ohne diese Kante meldete der
/// Test sie als „unerreichbar", obwohl sie im selben Bibliotheksrumpf
/// gebaut werden.
Set<String> _imports(String pfad) {
  final inhalt = File(pfad).readAsStringSync();
  final treffer = <String>{};
  final dir = File(pfad).parent.path;
  void fuegeHinzu(String ziel) {
    if (ziel.startsWith('dart:') || ziel.startsWith('package:')) return;
    treffer.add(_normalisiere('$dir/$ziel'));
  }

  final re = RegExp(r"""(?:import|export)\s+['"]([^'"]+)['"]""");
  for (final m in re.allMatches(inhalt)) {
    fuegeHinzu(m.group(1)!);
  }
  final reCond = RegExp(r"""if\s*\([^)]+\)\s*['"]([^'"]+)['"]""");
  for (final m in reCond.allMatches(inhalt)) {
    fuegeHinzu(m.group(1)!);
  }
  // `part '…';` — aber NICHT `part of '…';` (das zeigt nach oben).
  final reTeil = RegExp(r"""part\s+['"]([^'"]+)['"]""");
  for (final m in reTeil.allMatches(inhalt)) {
    fuegeHinzu(m.group(1)!);
  }
  return treffer;
}

/// Loest `.` und `..` in einem Pfad auf, ohne das Dateisystem zu fragen.
String _normalisiere(String pfad) {
  final norm = pfad.replaceAll(r'\', '/');
  final teile = <String>[];
  for (final t in norm.split('/')) {
    if (t == '.' || t.isEmpty) continue;
    if (t == '..') {
      if (teile.isNotEmpty) teile.removeLast();
      continue;
    }
    teile.add(t);
  }
  return teile.join('/');
}

/// Alle erreichbaren lib/-Dateien ab [start] ueber den Import-Graphen.
Set<String> _erreichbar(String start) {
  final besucht = <String>{};
  final stapel = <String>[_normalisiere(start)];
  while (stapel.isNotEmpty) {
    final datei = stapel.removeLast();
    if (besucht.contains(datei)) continue;
    besucht.add(datei);
    if (!File(datei).existsSync()) continue;
    for (final i in _imports(datei)) {
      if (!besucht.contains(i)) stapel.add(i);
    }
  }
  return besucht;
}

/// AV-03: Oeffentliche Widget-Klassen in lib/render/, die absichtlich NICHT
/// von einer anderen Datei gebaut werden.
///
/// Kein stiller Durchlauf: jede Ausnahme nennt ihren Grund. Eine Klasse
/// hier einzutragen heisst „sie ist Baustein und wird bewusst nur
/// innerfilelich bzw. gar nicht gebaut" — nicht „ich habe sie vergessen".
const Map<String, String> _renderAusnahmen = {
  // UI-03: EntscheidungsKarte liegt bewusst als Baustein in
  // entscheidung_skin.dart. Die Spielereignisse laufen ueber
  // ereignis_karte.dart; eine Wiedereinbindung ist offen.
  'EntscheidungsKarte': 'UI-03: abgeloest durch ereignis_karte.dart, bleibt '
      'als Baustein liegen (siehe _ausnahmen: render/entscheidung_skin.dart).',
  // Bausteine, die INNERHALB ihrer eigenen Datei gebaut werden. Sie sind
  // kein totes Widget: die Datei liefert eine zusammenhaengende Anmutung
  // (Menue-Kachel, gezeichnetes Piktogramm) und setzt die Teile selbst
  // zusammen. Ein Import von aussen gibt es nicht.
  'MenueKachel': 'Binnenbaustein von Hauptmenue (gleiche Datei).',
  'Piktogramm': 'Binnenbaustein von EreignisKarte (gleiche Datei).',
  'EreignisKopfbild': 'Binnenbaustein von EreignisKarte (gleiche Datei).',
  // Restschuld, hier EHRLICH benannt statt still durchgelaufen: diese
  // Widgets sind gebaut und getestet, aber (noch) nicht in eine Ansicht
  // verdrahtet. Sie sind KEIN toter Code (Widget-Tests decken sie ab),
  // aber auch keine sichtbare Oberflaeche — ein eigenes Ticket.
  'PlanungSkin': 'Restschuld: Ticket-Board-Anmutung, nur in Widget-/Golden-'
      'Tests gebaut; nicht in eine Ansicht verdrahtet — eigenes Ticket.',
  'KontostandPuls': 'Restschuld: Kontostand-Animation (UI-02), nur im '
      'Widget-Test gebaut; nicht in eine Ansicht verdrahtet — eigenes Ticket.',
  'KapitalVignette': 'Restschuld: Warn-Vignette, nirgends gebaut '
      '(nur kommentiert) — eigenes Ticket fuer die Einbindung.',
  'LeichteHuerdeZeile': 'BAL-05 / Juice-Skin: Zeilen-Komponente fuer '
      'leichte Huerden (in Tests abgedeckt).',
};

/// Zieht die oeffentlichen Widget-Klassen aus EINER Datei.
Set<String> _widgetKlassen(String pfad) {
  final inhalt = File(pfad).readAsStringSync();
  final re = RegExp(
      r'^class ([A-Z][A-Za-z0-9_]*)\s+extends\s+(StatelessWidget|StatefulWidget)\b',
      multiLine: true);
  return {for (final m in re.allMatches(inhalt)) m.group(1)!};
}

void main() {
  test('#114/#115 jede lib/-Datei ist von main.dart aus erreichbar', () {
    final libDateien = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .map((f) => _normalisiere(f.path))
        .toSet();

    final erreicht = _erreichbar('lib/main.dart');

    final unerreicht = <String>[];
    for (final d in libDateien) {
      if (erreicht.contains(d)) continue;
      if (_ausnahmen.containsKey(d)) continue;
      unerreicht.add(d);
    }

    expect(
      unerreicht,
      isEmpty,
      reason: 'Diese lib/-Dateien sind aus main.dart NICHT erreichbar und '
          'stehen nicht in der Ausnahmeliste:\n${unerreicht.join("\n")}\n'
          'Entweder einbinden oder mit Begruendung in _ausnahmen aufnehmen.',
    );
  });

  test('AV-03: jedes oeffentliche render/-Widget wird woanders GEBAUT', () {
    // Alle lib/-Quellen einlesen — ein Widget darf in JEDER Datei gebaut
    // werden, nur nicht NUR in seiner eigenen Definitionsdatei.
    final quellen = <String, String>{};
    for (final f in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))) {
      quellen[_normalisiere(f.path)] = f.readAsStringSync();
    }

    final renderDateien = Directory('lib/render')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .map((f) => _normalisiere(f.path))
        .toList();

    final nieGebaut = <String>[];
    for (final def in renderDateien) {
      for (final klasse in _widgetKlassen(def)) {
        if (_renderAusnahmen.containsKey(klasse)) continue;
        final aufruf = RegExp('\\b$klasse\\s*\\(');
        // Gebaut, wenn irgendeine ANDERE Datei den Konstruktor aufruft.
        final gebaut = quellen.entries
            .where((e) => e.key != def)
            .any((e) => aufruf.hasMatch(e.value));
        if (!gebaut) nieGebaut.add('$klasse ($def)');
      }
    }

    expect(
      nieGebaut,
      isEmpty,
      reason: 'Diese oeffentlichen render/-Widgets werden von KEINER '
          'anderen Datei gebaut. Entweder einbinden oder mit Begruendung '
          'in _renderAusnahmen aufnehmen:\n${nieGebaut.join("\n")}',
    );
  });

  test('ARC-07: jede lib/-Datei hat maximal 1.500 Zeilen', () {
    final zuGross = <String>[];
    for (final f in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))) {
      final zeilen = f.readAsLinesSync().length;
      if (zeilen > 1500) {
        zuGross.add('${_normalisiere(f.path)} ($zeilen Zeilen)');
      }
    }
    expect(
      zuGross,
      isEmpty,
      reason:
          'Folgende Dateien ueberschreiten das ARC-07-Limit von 1.500 Zeilen:\n'
          '${zuGross.join("\n")}',
    );
  });
}
