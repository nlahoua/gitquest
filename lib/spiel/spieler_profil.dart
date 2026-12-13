// SPS-03: Dauerhaftes Spielerprofil fuer partieuebergreifenden Fortschritt.
//
// Haelt Freischaltungen (MetaLoop), Akademie-Fortschritt und Einstellungen
// ueber Partien hinweg in einer Datei im App-Support-Verzeichnis.

import 'dart:convert';

import '../core/akademie.dart';
import '../core/datei_speicher_plattform.dart';
import '../core/spiel_dynamik.dart';
import '../render/settings_skin.dart';
import 'app_pfade.dart';

class SpielerProfil {
  LernpfadFortschritt akademie;
  Map<String, Object?> freischaltungen;
  Map<String, Object?> einstellungen;

  SpielerProfil({
    this.akademie = const LernpfadFortschritt(),
    Map<String, Object?>? freischaltungen,
    Map<String, Object?>? einstellungen,
  })  : freischaltungen = freischaltungen != null
            ? Map<String, Object?>.from(freischaltungen)
            : {'punkte': 0, 'frei': <String>[]},
        einstellungen = einstellungen != null
            ? Map<String, Object?>.from(einstellungen)
            : {};

  Map<String, dynamic> toJson() => {
        'akademie': akademie.toJson(),
        'freischaltungen': freischaltungen,
        'einstellungen': einstellungen,
      };

  factory SpielerProfil.fromJson(Map<String, dynamic> json) {
    return SpielerProfil(
      akademie: json['akademie'] is Map
          ? LernpfadFortschritt.fromJson(
              Map<String, dynamic>.from(json['akademie'] as Map))
          : const LernpfadFortschritt(),
      freischaltungen: json['freischaltungen'] is Map
          ? Map<String, Object?>.from(json['freischaltungen'] as Map)
          : null,
      einstellungen: json['einstellungen'] is Map
          ? Map<String, Object?>.from(json['einstellungen'] as Map)
          : null,
    );
  }
}

abstract interface class SpielerProfilSpeicher {
  Future<SpielerProfil> lade();
  Future<void> speichere(SpielerProfil profil);
}

class DateiSpielerProfilSpeicher implements SpielerProfilSpeicher {
  final Future<String> Function() pfadErmittler;

  const DateiSpielerProfilSpeicher({
    this.pfadErmittler = AppPfade.profilPfad,
  });

  @override
  Future<SpielerProfil> lade() async {
    try {
      final pfad = await pfadErmittler();
      final inhalt = await liesPlattformText(pfad);
      if (inhalt == null) return SpielerProfil();
      final decoded = jsonDecode(inhalt);
      if (decoded is Map<String, dynamic>) {
        return SpielerProfil.fromJson(decoded);
      } else if (decoded is Map) {
        return SpielerProfil.fromJson(Map<String, dynamic>.from(decoded));
      }
      return SpielerProfil();
    } catch (_) {
      return SpielerProfil();
    }
  }

  @override
  Future<void> speichere(SpielerProfil profil) async {
    try {
      final pfad = await pfadErmittler();
      final json = jsonEncode(profil.toJson());
      await schreibPlattformText(pfad, json);
    } catch (_) {}
  }
}

class SpielerProfilSpeicherImSpeicher implements SpielerProfilSpeicher {
  SpielerProfil profil;

  SpielerProfilSpeicherImSpeicher([SpielerProfil? initial])
      : profil = initial ?? SpielerProfil();

  @override
  Future<SpielerProfil> lade() async => profil;

  @override
  Future<void> speichere(SpielerProfil p) async {
    profil = p;
  }
}

/// Adapter fuer MetaLoop-Persistenz, verknuepft mit dem Spielerprofil.
class ProfilMetaLoopSpeicher implements PersistenzSchnittstelle {
  final SpielerProfil profil;
  final void Function() onGeaendert;

  const ProfilMetaLoopSpeicher(this.profil, {required this.onGeaendert});

  @override
  Map<String, Object?>? lese() =>
      profil.freischaltungen.isEmpty ? null : {...profil.freischaltungen};

  @override
  void schreibe(Map<String, Object?> daten) {
    profil.freischaltungen = {...daten};
    onGeaendert();
  }
}

/// Adapter fuer EinstellungSpeicher, verknuepft mit dem Spielerprofil.
class ProfilEinstellungSpeicher implements EinstellungSpeicher {
  final SpielerProfil profil;
  final void Function() onGeaendert;

  const ProfilEinstellungSpeicher(this.profil, {required this.onGeaendert});

  @override
  Future<String?> liesBaseUrl() async =>
      profil.einstellungen['baseUrl'] as String?;

  @override
  Future<String?> liesModell() async =>
      profil.einstellungen['modell'] as String?;

  @override
  Future<bool?> liesAnimationen() async =>
      profil.einstellungen['animationen'] as bool?;

  @override
  Future<bool?> liesTon() async => profil.einstellungen['ton'] as bool?;

  @override
  Future<bool?> liesHaptik() async => profil.einstellungen['haptik'] as bool?;

  @override
  Future<bool?> liesBenachrichtigungen() async =>
      profil.einstellungen['benachrichtigungen'] as bool?;

  @override
  Future<bool?> liesTrainermodus() async => profil.akademie.trainermodusAktiv;

  @override
  Future<void> schreibTrainermodus(bool an) async {
    profil.akademie = profil.akademie.mitTrainermodus(aktiv: an);
    onGeaendert();
  }

  @override
  Future<void> schreibBaseUrl(String url) async {
    final s = url.trim();
    if (s.isEmpty) {
      profil.einstellungen.remove('baseUrl');
    } else {
      profil.einstellungen['baseUrl'] = s;
    }
    onGeaendert();
  }

  @override
  Future<void> schreibModell(String modell) async {
    final s = modell.trim();
    if (s.isEmpty) {
      profil.einstellungen.remove('modell');
    } else {
      profil.einstellungen['modell'] = s;
    }
    onGeaendert();
  }

  @override
  Future<void> schreibAnimationen(bool an) async {
    profil.einstellungen['animationen'] = an;
    onGeaendert();
  }

  @override
  Future<void> schreibTon(bool an) async {
    profil.einstellungen['ton'] = an;
    onGeaendert();
  }

  @override
  Future<void> schreibHaptik(bool an) async {
    profil.einstellungen['haptik'] = an;
    onGeaendert();
  }

  @override
  Future<void> schreibBenachrichtigungen(bool an) async {
    profil.einstellungen['benachrichtigungen'] = an;
    onGeaendert();
  }

  @override
  Future<String?> liesBevorzugteRolle() async =>
      profil.einstellungen['bevorzugteRolle'] as String?;

  @override
  Future<void> schreibBevorzugteRolle(String rolle) async {
    final s = rolle.trim();
    if (s.isEmpty) {
      profil.einstellungen.remove('bevorzugteRolle');
    } else {
      profil.einstellungen['bevorzugteRolle'] = s;
    }
    onGeaendert();
  }

  @override
  Future<List<String>> liesGeseheneRollenKarten() async {
    final roh = profil.einstellungen['geseheneRollenKarten'];
    if (roh is List) {
      return [
        for (final e in roh)
          if (e is String) e,
      ];
    }
    return const [];
  }

  @override
  Future<void> schreibGeseheneRollenKarten(List<String> rollen) async {
    profil.einstellungen['geseheneRollenKarten'] = List<String>.from(rollen);
    onGeaendert();
  }
}
