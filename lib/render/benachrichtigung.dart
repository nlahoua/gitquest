// Benachrichtigung — die schmale Schnittstelle fuer System-Hinweise (Punkt 3).
//
// GRENZE, ehrlich benannt:
//   Lokale Notifications wirken nur, solange die App laeuft bzw. im
//   Hintergrund. Ein echtes Push bei KOMPLETT geschlossener App braeuchte
//   einen Server/FCM — das wird hier bewusst NICHT gebaut.
//
// Deshalb ist die Schnittstelle absichtlich winzig: EINE Methode [zeigen].
// Der Kern und die Tests kennen NUR diese Schnittstelle, nie das Plugin
// `flutter_local_notifications`. Die echte Implementierung liegt getrennt in
// `benachrichtigung_lokal.dart`; im Test/Container laeuft [BenachrichtigungAus].

/// Ein System-Hinweis. Implementierungen: [BenachrichtigungAus] (No-Op) und
/// die echte, plugin-gestuetzte Variante (siehe `benachrichtigung_lokal.dart`).
abstract class Benachrichtigung {
  /// Zeigt einen Hinweis mit [titel] und [text]. Fehler duerfen die App
  /// NIE stoeren — eine Benachrichtigung ist Beiwerk, kein Spielfluss.
  Future<void> zeigen(String titel, String text);
}

/// No-Op: tut nichts. Der Standard im Kern, in Tests und im Container, wenn
/// das Plugin nicht eingebunden ist. So laufen Kern und Tests ohne Plattform.
class BenachrichtigungAus implements Benachrichtigung {
  const BenachrichtigungAus();

  @override
  Future<void> zeigen(String titel, String text) async {}
}

/// Merkt sich die letzten Hinweise statt sie zu zeigen — fuer Tests.
class BenachrichtigungMerker implements Benachrichtigung {
  final List<(String, String)> hinweise = [];

  @override
  Future<void> zeigen(String titel, String text) async {
    hinweise.add((titel, text));
  }
}
