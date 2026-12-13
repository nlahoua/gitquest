// Commit & Co. — App-Einstieg (Platform-Layer).
//
// AV-01: main.dart ist BEWUSST schlank. Der Bildschirm-Apparat (App-Wurzel,
// Spiel-Shell, Zustand, Overlays, Ansichten) lebt in `spiel/spiel_shell.dart`
// und den weiteren `spiel/`-Modulen. Hier steht nur, was der Plattform-
// Einstieg braucht: der Startpunkt und die oeffentliche App-Wurzel.
//
// Die oeffentlichen Namen werden RE-EXPORTIERT (`export`), damit
// bestehende Importe `package:gitquest/main.dart` unveraendert weiter
// funktionieren (Tests und andere Stellen bauen `CommitCoApp`/`SpielShell`).
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/fehler_protokoll.dart';
import 'spiel/app_wurzel.dart';

export 'spiel/app_wurzel.dart';
export 'spiel/spiel_shell.dart';

void initialisiereApp() {
  WidgetsFlutterBinding.ensureInitialized();

  // BAU-05: Schriftlizenz für JetBrains Mono über LicenseRegistry registrieren
  LicenseRegistry.addLicense(() async* {
    try {
      final license = await rootBundle.loadString('assets/fonts/OFL.txt');
      yield LicenseEntryWithLineBreaks(['JetBrains Mono'], license);
    } catch (_) {
      yield const LicenseEntryWithLineBreaks(
        ['JetBrains Mono'],
        'SIL Open Font License, Version 1.1\nCopyright 2020 The JetBrains Mono Project Authors',
      );
    }
  });

  // ARC-04: Fehler sichtbar machen, ohne die App zu verlieren
  FlutterError.onError = (details) {
    fehlerProtokoll.erfasse(
      details.exception,
      details.stack,
      details.context?.toString(),
    );
    FlutterError.presentError(details);
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    fehlerProtokoll.erfasse(error, stack, 'PlatformDispatcher');
    return true;
  };

  ErrorWidget.builder = (details) => FehlerKarteWidget(details: details);
}

void main() {
  initialisiereApp();
  runApp(const CommitCoApp());
}
