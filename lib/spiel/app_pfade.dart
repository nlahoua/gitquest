// SPS-01: Spielerdaten im App-Support-Verzeichnis (IO) bzw. Web-Storage (Web).
//
// Spielstand, Rekorde und Profildaten liegen auf IO im persistenten
// App-Support-Verzeichnis (Android: filesDir, iOS: Application Support) und
// im Web unter festen localStorage-Schluesseln.
// Das Schreiben erfolgt auf IO atomar (ueber temporaere Datei und Umbenennung).

import '../core/kampagne.dart';
import '../core/spielstand.dart';
import '../render/kampagne_skin.dart';
import 'app_pfade_io.dart' if (dart.library.js_interop) 'app_pfade_web.dart';

export 'app_pfade_io.dart' if (dart.library.js_interop) 'app_pfade_web.dart'
    show AppPfade;

/// SPS-01: Dauerhafter Spielstandspeicher mit automatischer Pfad-Ermittlung
/// und Migration alter Staende.
class DauerhafterSpielstandSpeicher implements SpielstandSpeicher {
  final Future<String> Function() pfadErmittler;

  const DauerhafterSpielstandSpeicher({
    this.pfadErmittler = AppPfade.spielstandPfad,
  });

  @override
  Future<String?> lies() async {
    final pfad = await pfadErmittler();
    await AppPfade.migriereDateiAusTemp(
      tempPfad: AppPfade.tempSpielstandPfad(),
      zielPfad: pfad,
    );
    return DateiSpielstand(pfad).lies();
  }

  @override
  Future<void> schreib(String json) async {
    final pfad = await pfadErmittler();
    return DateiSpielstand(pfad).schreib(json);
  }

  @override
  Future<void> loesch() async {
    final pfad = await pfadErmittler();
    return DateiSpielstand(pfad).loesch();
  }
}

/// SPS-01: Dauerhafter Rekordspeicher im App-Support-Verzeichnis.
class DauerhafterRekordSpeicher implements RekordSpeicher {
  final Future<String> Function() pfadErmittler;

  const DauerhafterRekordSpeicher({
    this.pfadErmittler = AppPfade.rekordePfad,
  });

  @override
  Future<String?> lies() async {
    final pfad = await pfadErmittler();
    await AppPfade.migriereDateiAusTemp(
      tempPfad: AppPfade.tempRekordePfad(),
      zielPfad: pfad,
    );
    return DateiRekordSpeicher(pfad).lies();
  }

  @override
  Future<void> schreib(String json) async {
    final pfad = await pfadErmittler();
    return DateiRekordSpeicher(pfad).schreib(json);
  }
}
