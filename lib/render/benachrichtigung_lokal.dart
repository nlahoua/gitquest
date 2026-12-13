// BenachrichtigungLokal — die ECHTE, plugin-gestuetzte System-Benachrichtigung.
//
// GETRENNT vom Kern: diese Datei ist die EINZIGE Stelle, die
// `flutter_local_notifications` kennt. Sie wird nur eingebunden, wenn das
// Plugin in `pubspec.yaml` steht; Kern, Guard und Tests bleiben plugin-frei.
//
// GRENZE (ehrlich): Lokale Notifications wirken nur, solange die App laeuft
// bzw. im Hintergrund. Ein Hinweis bei komplett geschlossener App braeuchte
// Server/FCM — bewusst NICHT gebaut.
//
// STATUS IM CONTAINER: Das Plugin konnte hier NICHT von pub.dev geladen
// werden (TLS-Fehler: "Got TLS error trying to find package ... at
// https://pub.dev"). Deshalb ist `pubspec.yaml` unveraendert und diese
// Implementierung wird nirgends instanziiert — im APK ist die App auf
// [BenachrichtigungAus] (No-Op). Sobald das Plugin verfuegbar ist, genuegt
// `flutter pub add flutter_local_notifications` und das Einkommentieren des
// `_plugin`-Blocks unten; die Schnittstelle bleibt unveraendert.
//
// VORBEREITETE EINBINDUNG (bewusst auskommentiert, damit der Build ohne
// Plugin gruen bleibt):
//
//   import 'package:flutter_local_notifications/flutter_local_notifications.dart';
//
//   class BenachrichtigungLokal implements Benachrichtigung {
//     final _plugin = FlutterLocalNotificationsPlugin();
//     bool _bereit = false;
//
//     Future<void> _init() async {
//       if (_bereit) return;
//       const android = AndroidInitializationSettings('@mipmap/ic_launcher');
//       await _plugin.initialize(
//         const InitializationSettings(android: android),
//       );
//       _bereit = true;
//     }
//
//     @override
//     Future<void> zeigen(String titel, String text) async {
//       await _init();
//       const details = NotificationDetails(
//         android: AndroidNotificationDetails(
//           'ereignisse', 'Ereignisse',
//           importance: Importance.high, priority: Priority.high,
//         ),
//       );
//       await _plugin.show(0, titel, text, details);
//     }
//   }

import 'benachrichtigung.dart';

/// Platzhalter, bis das Plugin eingebunden ist: faellt ehrlich auf den
/// No-Op zurueck, statt zu luegen. So kann die App bereits die echte Klasse
/// referenzieren, ohne dass der Build bricht.
class BenachrichtigungLokal implements Benachrichtigung {
  const BenachrichtigungLokal();

  @override
  Future<void> zeigen(String titel, String text) async {
    // Kein Plugin geladen -> keine System-Benachrichtigung. Der Dialog in
    // der App kommt unabhaengig davon (siehe main.dart).
  }
}
