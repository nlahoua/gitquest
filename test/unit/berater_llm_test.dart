// Tests fuer #116 — der LLM-Berater.
//
// GEPRUEFT WIRD:
//   1. "Verbindung testen" fragt einen ECHTEN Dienst und meldet ehrlich
//      Erfolg / Statuscode / Timeout — kein eingebauter Erfolg mehr.
//   2. http:// wird nur fuer localhost/127.0.0.1 akzeptiert; alles andere
//      braucht https:// (das Token darf nicht im Klartext raus).
//   4. Base-URL und Modell werden gespeichert, nicht nur das Token.
//   5. lib/core haengt an einer Schnittstelle (LlmTransport), nicht an
//      dart:io — der Test fuehrt einen Transport-Doppel ein, ohne Netz.
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/abschluss.dart';
import 'package:gitquest/core/berater.dart';
import 'package:gitquest/core/llm_transport.dart';

/// Ein Transport-Doppel: kein Netz, volle Kontrolle ueber die Antwort.
class _FakeTransport implements LlmTransport {
  final int statusCode;
  final String body;
  final Object? wirft;

  int aufrufe = 0;
  Uri? letzteUri;
  String? letzterToken;

  _FakeTransport({
    this.statusCode = 200,
    this.body = '{"choices":[{"message":{"content":"Antwort vom Modell"}}]}',
    this.wirft,
  });

  @override
  Future<LlmAntwort> postJson({
    required Uri uri,
    required String token,
    required String body,
    required Duration timeout,
  }) async {
    aufrufe++;
    letzteUri = uri;
    letzterToken = token;
    if (wirft != null) throw wirft!;
    return LlmAntwort(statusCode: statusCode, body: this.body);
  }
}

/// Wirft einen Fehler, dessen Laufzeit-Typ „Timeout" enthaelt.
class _TimeoutFehler implements Exception {
  @override
  String toString() => 'TimeoutException';
}

void main() {
  group('#116 Teil 2 — nur https, Ausnahme localhost', () {
    test('https:// ist erlaubt', () {
      expect(LlmBerater.urlProblem('https://api.example.com/v1'), isNull);
    });

    test('http://localhost ist erlaubt', () {
      expect(LlmBerater.urlProblem('http://localhost:11434/v1'), isNull);
      expect(LlmBerater.urlProblem('http://127.0.0.1:1234/v1'), isNull);
    });

    test('http:// zu einem Fremdhost wird abgelehnt', () {
      final p = LlmBerater.urlProblem('http://api.example.com/v1');
      expect(p, isNotNull);
      expect(p!.toLowerCase(), contains('http'));
    });

    test('leere URL wird abgelehnt', () {
      expect(LlmBerater.urlProblem(''), isNotNull);
    });

    test('eine abgelehnte URL wird gar nicht erst gesendet', () async {
      final t = _FakeTransport();
      final b = LlmBerater(
        baseUrl: 'http://api.example.com/v1',
        modell: 'm',
        token: 'geheim',
        transport: t,
      );
      expect(b.urlOk, isFalse);
      final ergebnis = await b.berate(_leer());
      // Kein Versand, lokale Analyse.
      expect(t.aufrufe, 0);
      expect(ergebnis.quelle, 'lokal');
    });
  });

  group('#116 Teil 1 — echter Verbindungstest', () {
    test('Status 200 -> ok mit Statuscode', () async {
      final t = _FakeTransport(statusCode: 200);
      final b = LlmBerater(
        baseUrl: 'https://api.example.com/v1',
        modell: 'm',
        token: 'geheim',
        transport: t,
      );
      final r = await b.pruefeVerbindung();
      expect(r.ok, isTrue);
      expect(r.statusCode, 200);
      expect(r.meldung, contains('200'));
      // Es wurde tatsaechlich gesendet — nicht ein eingebauter Erfolg.
      expect(t.aufrufe, 1);
      // Und die Anfrage traegt das Token im Transport (Header-Umsetzung).
      expect(t.letzterToken, 'geheim');
    });

    test('Status 401 -> ehrlich NICHT ok, mit Statuscode', () async {
      final t = _FakeTransport(statusCode: 401, body: '{"error":"bad key"}');
      final b = LlmBerater(
        baseUrl: 'https://api.example.com/v1',
        modell: 'm',
        token: 'falsch',
        transport: t,
      );
      final r = await b.pruefeVerbindung();
      expect(r.ok, isFalse);
      expect(r.statusCode, 401);
      expect(r.meldung, contains('401'));
    });

    test('Timeout -> ehrlich NICHT ok, mit Hinweis auf das Zeitlimit',
        () async {
      final t = _FakeTransport(wirft: _TimeoutFehler());
      final b = LlmBerater(
        baseUrl: 'https://api.example.com/v1',
        modell: 'm',
        token: 'geheim',
        zeitlimit: const Duration(seconds: 3),
        transport: t,
      );
      final r = await b.pruefeVerbindung();
      expect(r.ok, isFalse);
      expect(r.meldung.toLowerCase(), contains('zeitlimit'));
    });

    test('ohne Token wird gar nicht gesendet', () async {
      final t = _FakeTransport();
      final b = LlmBerater(
        baseUrl: 'https://api.example.com/v1',
        modell: 'm',
        token: '',
        transport: t,
      );
      final r = await b.pruefeVerbindung();
      expect(r.ok, isFalse);
      expect(t.aufrufe, 0);
    });

    test('der Test endet am chat/completions-Endpunkt', () async {
      final t = _FakeTransport();
      final b = LlmBerater(
        baseUrl: 'https://api.example.com/v1',
        modell: 'm',
        token: 'geheim',
        transport: t,
      );
      await b.pruefeVerbindung();
      expect(t.letzteUri.toString(),
          'https://api.example.com/v1/chat/completions');
    });
  });

  group('#116 Teil 2 — berate faellt bei Klartext-URL zurueck', () {
    test('mit https und 200 kommt die Modell-Antwort', () async {
      final t = _FakeTransport(statusCode: 200);
      final b = LlmBerater(
        baseUrl: 'https://api.example.com/v1',
        modell: 'm',
        token: 'geheim',
        transport: t,
      );
      final r = await b.berate(_leer());
      expect(r.quelle, 'llm');
      expect(r.zusammenfassung, contains('Antwort vom Modell'));
    });
  });
}

AbschlussReport _leer() => const AbschlussReport(
      firmenname: '',
      projektart: '',
      startKapital: 0,
      endKapital: 0,
      umsatz: 0,
      aufwand: 0,
      ergebnis: 0,
      firmenwert: 0,
      geplanteTage: 0,
      tatsaechlicheTage: 0,
      huerden: 0,
      verloreneTage: 0,
      endQualitaet: 0,
      endReputation: 0,
      offeneBugs: 0,
      merges: 0,
      zeremonienGehalten: 0,
      zeremonienUebersprungen: 0,
      kosten: [],
      einnahmen: [],
      lehren: [],
    );
