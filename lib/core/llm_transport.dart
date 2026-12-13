// #116 (Teil 5): Die schmale Schnittstelle, ueber die der [LlmBerater]
// HTTP spricht — ohne dart:io in lib/core.
//
// WARUM: lib/core soll plattformunabhaengig bleiben (SIM-01, Kapselung).
// `dart:io` (HttpClient) bindet an eine Plattform mit Sockets. Mit dieser
// Schnittstelle haengt der Kern an einem VERTRAG, nicht an einer Bibliothek:
//   * Die Umsetzung mit echtem HTTP lebt in lib/render (dort ist dart:io
//     ohnehin zu Hause) — siehe render/llm_http_transport.dart.
//   * Im Test gibt es eine reine Doppel-Umsetzung, die kein Netz braucht.
//
// Damit ist der LlmBerater vollstaendig testbar und lib/core bleibt frei
// von Plattform-Importen.

/// Das Ergebnis eines HTTP-Aufrufs, reduziert auf das, was der Berater
/// braucht: Statuscode und Koerper. Mehr weiss der Kern nicht und mehr
/// braucht er nicht.
class LlmAntwort {
  final int statusCode;
  final String body;

  const LlmAntwort({required this.statusCode, required this.body});
}

/// Wie der Berater HTTP spricht. Eine Umsetzung pro Plattform; der Kern
/// kennt nur diese Methode.
abstract class LlmTransport {
  /// Sendet einen POST mit JSON-Koerper und Bearer-Token.
  ///
  /// Wirft bei Netz-/Zeitfehlern eine Exception — der Berater faengt sie
  /// und faellt auf die lokale Analyse zurueck. [timeout] begrenzt den
  /// Versuch; das Modell ist Bonus, nicht blockierend.
  Future<LlmAntwort> postJson({
    required Uri uri,
    required String token,
    required String body,
    required Duration timeout,
  });
}
