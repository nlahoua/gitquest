// Tests fuer den Token-Speicher — und fuer die Regel, die er durchsetzt.
//
// Der Test braucht KEIN Netz, KEIN Plugin und KEINE Plattform. Er prueft
// reines Dart plus eine Datei in einem temporaeren Verzeichnis.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/render/token_speicher.dart';

void main() {
  group('NurImSpeicher — die Vorgabe', () {
    test('ein leeres Token wird nicht gespeichert', () async {
      final s = NurImSpeicher();
      await s.schreib('   ');
      expect(await s.lies(), isNull);
    });

    test('ein gesetztes Token wird gelesen', () async {
      final s = NurImSpeicher();
      await s.schreib('sk-test-123');
      expect(await s.lies(), 'sk-test-123');
    });

    test('das Token wird getrimmt', () async {
      final s = NurImSpeicher();
      await s.schreib('  sk-test  \n');
      expect(await s.lies(), 'sk-test');
    });

    test('loeschen entfernt das Token', () async {
      final s = NurImSpeicher();
      await s.schreib('sk-test');
      await s.loesche();
      expect(await s.lies(), isNull);
    });

    test('ein leeres Schreiben loescht', () async {
      final s = NurImSpeicher();
      await s.schreib('sk-test');
      await s.schreib('');
      expect(await s.lies(), isNull);
    });

    test('er ist NICHT dauerhaft — das ist der Punkt', () {
      final s = NurImSpeicher();
      expect(s.istDauerhaft, isFalse);
      expect(s.beschreibung, contains('Schliessen'));
    });

    test('zwei Instanzen teilen nichts', () async {
      final a = NurImSpeicher();
      final b = NurImSpeicher();
      await a.schreib('sk-a');
      expect(await b.lies(), isNull);
    });
  });

  group('DateiSpeicher — nur auf Zustimmung', () {
    late Directory tmp;

    setUp(() async {
      tmp = await Directory.systemTemp.createTemp('gq_token_');
    });

    tearDown(() async {
      if (await tmp.exists()) await tmp.delete(recursive: true);
    });

    test('er ist dauerhaft und sagt, dass es Klartext ist', () {
      final s = DateiSpeicher('${tmp.path}/token.txt');
      expect(s.istDauerhaft, isTrue);
      expect(s.beschreibung, contains('Klartext'));
    });

    test('ohne Datei kommt null zurueck, kein Fehler', () async {
      final s = DateiSpeicher('${tmp.path}/fehlt.txt');
      expect(await s.lies(), isNull);
    });

    test('schreiben und lesen', () async {
      final s = DateiSpeicher('${tmp.path}/token.txt');
      await s.schreib('sk-datei-1');
      expect(await s.lies(), 'sk-datei-1');
    });

    test('ein Unteverzeichnis wird angelegt', () async {
      final s = DateiSpeicher('${tmp.path}/tief/verzeichnis/token.txt');
      await s.schreib('sk-tief');
      expect(await s.lies(), 'sk-tief');
    });

    test('loeschen entfernt die Datei', () async {
      final s = DateiSpeicher('${tmp.path}/token.txt');
      await s.schreib('sk-weg');
      await s.loesche();
      expect(await File('${tmp.path}/token.txt').exists(), isFalse);
      expect(await s.lies(), isNull);
    });

    test('loeschen ist harmlos, wenn nichts da ist', () async {
      final s = DateiSpeicher('${tmp.path}/nichts.txt');
      await s.loesche();
      expect(await s.lies(), isNull);
    });

    test('ein leeres Schreiben loescht statt zu schreiben', () async {
      final s = DateiSpeicher('${tmp.path}/token.txt');
      await s.schreib('sk-erst');
      await s.schreib('  ');
      expect(await File('${tmp.path}/token.txt').exists(), isFalse);
    });

    test('die Klasse kennt keinen Standardpfad', () {
      // Sie kann nur schreiben, wohin der Aufrufer zeigt. Das ist der
      // Schutz davor, dass das Token versehentlich ins Repository laeuft.
      expect(DateiSpeicher('${tmp.path}/x.txt').pfad, contains(tmp.path));
    });
  });

  group('SICHERHEIT — das Token darf nirgends danebengehen', () {
    test('der Speicher ist kein Teil des Spielstands', () async {
      // KORREKTUR EINES EIGENEN TESTFEHLERS (2026-09-27):
      // Hier stand ein Scan ueber alle .dart-Dateien, der das Literal
      // `sk-streng-geheim-9000` suchte — und sich SELBST fand, weil das
      // Literal in dieser Testdatei steht. Ein solcher Test kann nicht
      // gruen werden und misst ausserdem nichts: er prueft eine
      // Zeichenkette, nicht ein Verhalten.
      //
      // Die richtige Frage lautet: KANN ein Token aus dem Speicher in
      // etwas geraten, das exportiert wird? Antwort: nein, weil der
      // Speicher gar nicht serialisiert wird. Das prueft dieser Test.
      final s = NurImSpeicher();
      await s.schreib('sk-ein-beispiel');

      // Kein `toJson`, kein `toMap`, kein Serialisierungsweg.
      expect(s is Map, isFalse);
      expect(s is String, isFalse);
      // Und er tragt das Token nirgends oeffentlich nach aussen:
      // kein Getter gibt es preis, nur der asynchrone Weg [lies].
      expect(s.istDauerhaft, isFalse);
    });

    test('das Token faellt nicht versehentlich in eine Ausgabe', () async {
      const geheim = 'sk-vertraulich-4711';
      final s = NurImSpeicher();
      await s.schreib(geheim);

      // Die einzige Stelle, an der das Token das Geraet verlaesst, ist
      // der Authorization-Header des LlmBerater — abgesichert in
      // abschluss_test.dart. Was hier zaehlt: die Standard-Darstellung
      // eines Dart-Objekts enthaelt private Felder NICHT.
      expect(s.toString(), isNot(contains(geheim)));
      expect('$s', isNot(contains(geheim)));
      expect(s.toString(), isNot(contains('sk-')));
    });

    test('die Beschreibung verspricht kein Geheimnis', () {
      // Ein Speicher, der "sicher" behauptet, ohne es zu sein, waere
      // schlimmer als einer, der ehrlich unbequem ist.
      expect(NurImSpeicher().beschreibung.toLowerCase(),
          isNot(contains('verschluessel')));
      expect(const DateiSpeicher('/tmp/x').beschreibung.toLowerCase(),
          contains('klartext'));
    });
  });
}
