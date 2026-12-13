// Web-Implementierung der App-Pfade (feste Storage-Schluessel, keine Temp-Migration).

class AppPfade {
  static Future<String> spielstandPfad() async => 'gitquest_spielstand';

  static Future<String> rekordePfad() async => 'gitquest_rekorde';

  static Future<String> profilPfad() async => 'gitquest_profil';

  static String tempSpielstandPfad() => 'gitquest_spielstand';

  static String tempRekordePfad() => 'gitquest_rekorde';

  static Future<void> migriereDateiAusTemp({
    required String tempPfad,
    required String zielPfad,
  }) async {}

  static Future<void> migriereAusTempFallsVorhanden() async {}
}
