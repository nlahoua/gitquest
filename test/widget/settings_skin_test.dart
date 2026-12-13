// Widget-Tests fuer #116 — die Einstellungen (_speichern, Verbindungstest).
//
// GEPRUEFT:
//   * Teil 4: Base-URL und Modell werden persistiert, nicht nur das Token.
//   * Teil 1: Der Verbindungstest nutzt einen ECHTEN Berater mit
//     hereingereichtem Transport — und meldet ehrlich.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/berater.dart';
import 'package:gitquest/core/llm_transport.dart';
import 'package:gitquest/render/settings_skin.dart';
import 'package:gitquest/render/token_speicher.dart';

/// Transport-Doppel: antwortet mit festem Status, kein Netz.
class _FakeTransport implements LlmTransport {
  final int statusCode;
  int aufrufe = 0;

  _FakeTransport({this.statusCode = 200});

  @override
  Future<LlmAntwort> postJson({
    required Uri uri,
    required String token,
    required String body,
    required Duration timeout,
  }) async {
    aufrufe++;
    return LlmAntwort(
      statusCode: statusCode,
      body: '{"choices":[{"message":{"content":"ok"}}]}',
    );
  }
}

/// Speicher-Doppel fuer URL und Modell, damit der Test persistieren kann.
class _FakeEinstellungen implements EinstellungSpeicher {
  String? url;
  String? modell;
  bool? benachrichtigungen;
  bool? animationen;
  bool? ton;
  bool? haptik;
  bool? trainermodus;

  @override
  Future<String?> liesBaseUrl() async => url;

  @override
  Future<String?> liesModell() async => modell;

  @override
  Future<void> schreibBaseUrl(String u) async => url = u.trim();

  @override
  Future<void> schreibModell(String m) async => modell = m.trim();

  @override
  Future<bool?> liesBenachrichtigungen() async => benachrichtigungen;

  @override
  Future<void> schreibBenachrichtigungen(bool an) async =>
      benachrichtigungen = an;

  @override
  Future<bool?> liesAnimationen() async => animationen;

  @override
  Future<void> schreibAnimationen(bool an) async => animationen = an;

  @override
  Future<bool?> liesTon() async => ton;

  @override
  Future<void> schreibTon(bool an) async => ton = an;

  @override
  Future<bool?> liesHaptik() async => haptik;

  @override
  Future<void> schreibHaptik(bool an) async => haptik = an;

  @override
  Future<bool?> liesTrainermodus() async => trainermodus;

  @override
  Future<void> schreibTrainermodus(bool an) async => trainermodus = an;

  String? bevorzugteRolle;
  List<String> geseheneRollen = [];

  @override
  Future<String?> liesBevorzugteRolle() async => bevorzugteRolle;

  @override
  Future<void> schreibBevorzugteRolle(String rolle) async =>
      bevorzugteRolle = rolle;

  @override
  Future<List<String>> liesGeseheneRollenKarten() async => geseheneRollen;

  @override
  Future<void> schreibGeseheneRollenKarten(List<String> rollen) async =>
      geseheneRollen = List<String>.from(rollen);
}

Widget _huelle({
  required TokenSpeicher speicher,
  EinstellungSpeicher? einst,
  Berater berater = const LokalerBerater(),
  LlmTransport? transport,
}) =>
    MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: Scaffold(
        body: SettingsSkin(
          speicher: speicher,
          einstellungen: einst,
          berater: berater,
          transport: transport,
        ),
      ),
    );

void main() {
  group('#116 Teil 4 — Base-URL und Modell werden gespeichert', () {
    testWidgets('Speichern legt alle drei Werte ab', (tester) async {
      final tokenSpeicher = NurImSpeicher();
      final einst = _FakeEinstellungen();

      await tester.pumpWidget(_huelle(speicher: tokenSpeicher, einst: einst));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Base-URL'),
        'https://api.example.com/v1',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Modell'),
        'gpt-test',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Token'),
        'sk-geheim',
      );

      await tester.tap(find.text('Speichern'));
      await tester.pumpAndSettle();

      expect(await tokenSpeicher.lies(), 'sk-geheim');
      expect(einst.url, 'https://api.example.com/v1');
      expect(einst.modell, 'gpt-test');
    });

    testWidgets('Gespeicherte Werte werden beim Oeffnen geladen',
        (tester) async {
      final einst = _FakeEinstellungen()
        ..url = 'https://vorher.example.com'
        ..modell = 'vorher-modell';

      await tester.pumpWidget(
        _huelle(speicher: NurImSpeicher(), einst: einst),
      );
      await tester.pumpAndSettle();

      expect(find.text('https://vorher.example.com'), findsOneWidget);
      expect(find.text('vorher-modell'), findsOneWidget);
    });
  });

  group('#116 Teil 1 — Verbindungstest ist ehrlich', () {
    testWidgets('Status 200 -> "Verbindung steht"', (tester) async {
      final transport = _FakeTransport(statusCode: 200);
      await tester.pumpWidget(_huelle(
        speicher: NurImSpeicher(),
        berater: const LokalerBerater(),
        transport: transport,
      ));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Base-URL'),
        'https://api.example.com/v1',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Token'),
        'sk-x',
      );

      await tester.tap(find.text('Verbindung testen'));
      await tester.pumpAndSettle();

      expect(find.text('Verbindung steht'), findsOneWidget);
      expect(transport.aufrufe, 1);
    });

    testWidgets('Status 401 -> "Keine Verbindung" mit Statuscode',
        (tester) async {
      final transport = _FakeTransport(statusCode: 401);
      await tester.pumpWidget(_huelle(
        speicher: NurImSpeicher(),
        berater: const LokalerBerater(),
        transport: transport,
      ));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Base-URL'),
        'https://api.example.com/v1',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Token'),
        'sk-falsch',
      );

      await tester.tap(find.text('Verbindung testen'));
      await tester.pumpAndSettle();

      expect(find.text('Keine Verbindung'), findsOneWidget);
      expect(find.textContaining('401'), findsOneWidget);
    });

    testWidgets('ohne URL/Token meldet der Test ehrlich einen Fehler',
        (tester) async {
      final transport = _FakeTransport(statusCode: 200);
      await tester.pumpWidget(_huelle(
        speicher: NurImSpeicher(),
        berater: const LokalerBerater(),
        transport: transport,
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Verbindung testen'));
      await tester.pumpAndSettle();

      expect(find.text('Keine Verbindung'), findsOneWidget);
      // Ohne Konfiguration wird gar nicht gesendet.
      expect(transport.aufrufe, 0);
    });
  });
}
