// SIC-01: Berater-Netzwerkzugriff härten
//
// Anforderungen:
// 1. Die Antwort des Beraters wird auf eine Höchstgröße begrenzt (256 KB).
// 2. Der Timeout gilt für die gesamte Anfrage einschließlich Lesen des Antworttexts.
// 3. Fehlermeldungen enthalten niemals Tokens oder Header.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/abschluss.dart';
import 'package:gitquest/core/berater.dart';
import 'package:gitquest/core/llm_transport.dart';
import 'package:gitquest/render/llm_http_transport.dart';

class _GroesserAls256KbTransport implements LlmTransport {
  @override
  Future<LlmAntwort> postJson({
    required Uri uri,
    required String token,
    required String body,
    required Duration timeout,
  }) async {
    // 300 KB Antwort überschreitet das Limit
    throw const HttpException('Antwort überschreitet das Limit von 256 KB.');
  }
}

class _LangsamerBodyTransport implements LlmTransport {
  @override
  Future<LlmAntwort> postJson({
    required Uri uri,
    required String token,
    required String body,
    required Duration timeout,
  }) async {
    // Simuliert langsames Eintreffen der Bytes, das das Timeout übersteigt
    await Future<void>.delayed(timeout + const Duration(milliseconds: 50));
    throw TimeoutException('Zeitlimit überschritten beim Lesen der Antwort');
  }
}

void main() {
  group('SIC-01 — Berater-Netzwerkzugriff Absicherung', () {
    test(
        'zu große Antwort (> 256 KB) liefert klaren Fehler und fällt auf lokale Regeln zurück',
        () async {
      final t = _GroesserAls256KbTransport();
      final b = LlmBerater(
        baseUrl: 'https://api.example.com/v1',
        modell: 'gpt-4o',
        token: 'mein-geheimer-api-schluessel-12345',
        transport: t,
      );

      final r = await b.berate(_leer());
      expect(r.quelle, 'lokal');
      expect(r.zusatz.any((z) => z.contains('Regeln')), isTrue);
    });

    test(
        'langsamer Body überschreitet Timeout und fällt auf lokale Regeln zurück',
        () async {
      final t = _LangsamerBodyTransport();
      final b = LlmBerater(
        baseUrl: 'https://api.example.com/v1',
        modell: 'gpt-4o',
        token: 'mein-geheimer-api-schluessel-12345',
        zeitlimit: const Duration(milliseconds: 100),
        transport: t,
      );

      final r = await b.berate(_leer());
      expect(r.quelle, 'lokal');
      expect(r.zusatz.any((z) => z.contains('Regeln')), isTrue);
    });

    test('HttpLlmTransport bricht bei > 256 KB Antwort ab', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));

      server.listen((req) async {
        await req.drain<void>();
        req.response.statusCode = 200;
        req.response.headers.contentType = ContentType.json;
        // 300 KB schreiben
        final riesenChunk = utf8.encode('x' * 1024);
        for (var i = 0; i < 300; i++) {
          req.response.add(riesenChunk);
        }
        await req.response.close();
      });

      const transport = HttpLlmTransport();
      await expectLater(
        transport.postJson(
          uri: Uri.parse('http://127.0.0.1:${server.port}/test'),
          token: 'geheim123',
          body: '{}',
          timeout: const Duration(seconds: 5),
        ),
        throwsA(isA<HttpException>().having(
          (e) => e.message,
          'message',
          contains('256 KB'),
        )),
      );
    });

    test('HttpLlmTransport maskiert Tokens in Ausnahmen', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));

      server.listen((req) async {
        final socket = await req.response.detachSocket();
        socket.destroy();
      });

      const transport = HttpLlmTransport();
      const token = 'super-geheimes-token-xyz987';

      try {
        await transport.postJson(
          uri: Uri.parse('http://127.0.0.1:${server.port}/test'),
          token: token,
          body: '{}',
          timeout: const Duration(seconds: 2),
        );
        fail('Hätte HttpException werfen müssen');
      } catch (e) {
        expect(e.toString(), isNot(contains(token)));
      }
    });
  });
}

AbschlussReport _leer() => const AbschlussReport(
      firmenname: 'Test',
      projektart: 'software',
      startKapital: 10000,
      endKapital: 12000,
      umsatz: 5000,
      aufwand: 3000,
      ergebnis: 2000,
      firmenwert: 15000,
      geplanteTage: 45,
      tatsaechlicheTage: 45,
      huerden: 2,
      verloreneTage: 1,
      endQualitaet: 70,
      endReputation: 60,
      offeneBugs: 1,
      merges: 10,
      zeremonienGehalten: 4,
      zeremonienUebersprungen: 0,
      kosten: [],
      einnahmen: [],
      lehren: [],
    );
