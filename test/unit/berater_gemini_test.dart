import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/berater.dart';
import 'package:gitquest/core/lernziele.dart';
import 'package:gitquest/core/llm_transport.dart';

class _FakeTransport implements LlmTransport {
  Uri? lastUri;
  String? lastToken;
  final int statusCode;
  final String body;

  _FakeTransport({required this.statusCode, required this.body});

  @override
  Future<LlmAntwort> postJson({
    required Uri uri,
    required String token,
    required String body,
    required Duration timeout,
  }) async {
    lastUri = uri;
    lastToken = token;
    return LlmAntwort(statusCode: statusCode, body: this.body);
  }
}

void main() {
  group('Wave 1 Fixes — LlmBerater & Kennzahl', () {
    test('normalizes bare Gemini base URL to OpenAI-compatible chat endpoint',
        () async {
      final t = _FakeTransport(
        statusCode: 200,
        body: jsonEncode({
          'choices': [
            {
              'message': {'content': 'OK'},
            },
          ],
        }),
      );
      final b = LlmBerater(
        baseUrl: 'https://generativelanguage.googleapis.com/v1beta/',
        modell: 'gemini-flash-lite-latest',
        token: 'dummy-test-tok',
        transport: t,
      );
      final res = await b.pruefeVerbindung();
      expect(res.ok, isTrue);
      expect(
        t.lastUri.toString(),
        'https://generativelanguage.googleapis.com/v1beta/openai/chat/completions',
      );
    });

    test('surfaces sanitized Gemini JSON error message and masks token',
        () async {
      final t = _FakeTransport(
        statusCode: 404,
        body: jsonEncode([
          {
            'error': {
              'code': 404,
              'message':
                  'Model not found for key dummy-test-tok, use gemini-flash-lite-latest',
            },
          },
        ]),
      );
      final b = LlmBerater(
        baseUrl: 'https://generativelanguage.googleapis.com/v1beta/openai',
        modell: 'old-model',
        token: 'dummy-test-tok',
        transport: t,
      );
      final res = await b.pruefeVerbindung();
      expect(res.ok, isFalse);
      expect(res.meldung, contains('404'));
      expect(res.meldung, contains('***'));
      expect(res.meldung, isNot(contains('dummy-test-tok')));
    });

    test('Kennzahl.bezeichnung liefert lesbare deutsche Namen ohne camelCase',
        () {
      expect(
          Kennzahl.reichweiteTage.bezeichnung, 'Liquiditäts-Reichweite (Tage)');
      expect(Kennzahl.deckungsbeitrag.bezeichnung, 'Deckungsbeitrag');
      expect(Kennzahl.qualitaet.bezeichnung, 'Produktqualität');
      expect(Kennzahl.kapazitaet.bezeichnung, 'Sprint-Kapazität');
      for (final k in Kennzahl.values) {
        expect(k.bezeichnung, isNotEmpty);
        expect(k.bezeichnung, isNot(equals('reichweiteTage')));
      }
    });
  });
}
