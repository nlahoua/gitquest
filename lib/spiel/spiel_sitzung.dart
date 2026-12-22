// ARC-01: Spielzustand aus der Shell lösen.
//
// [SpielSitzung] kapselt den veränderlichen Zustand einer Partie
// (Tag, Takt, Sprung-Zusammenfassung, Meldungs-Feed, Team-Änderungen,
// Akademie-Fortschritt, offene Entscheidungen, Beratungs-Caches).
// Sie ist ein [ChangeNotifier], kann headless ohne Widget-Baum getestet
// werden und serialisiert bitgleich zu [Spielstand].

import 'package:flutter/foundation.dart';

import '../core/akademie.dart';
import '../core/firma.dart';
import '../core/huerden.dart';
import '../core/juice.dart';
import '../core/planung_zyklus.dart';
import '../core/projektart.dart';
import '../core/spielstand.dart';
import '../core/takt.dart';
import '../core/teamwahl.dart';
import '../core/vertrag.dart';
import 'spiel_shell_fusszeile.dart' show SprungZusammenfassung;

/// Die Session einer laufenden Partie (ARC-01 / ARC-05).
class SpielSitzung extends ChangeNotifier {
  int _tag;
  final Takt _takt;
  final Firma _firma;
  PlanungsZyklus _zyklus;
  TeamAenderungen _teamAenderungen;
  LernpfadFortschritt _akademieFortschritt;
  final List<Huerde> _leichteHuerdenFeed;
  List<Huerde> _letzteHuerden;
  TagesZusammenfassung? _letzteZusammenfassung;
  SprungZusammenfassung? _sprungZusammenfassung;
  String? _offeneEntscheidungId;
  final Map<String, dynamic> _beratungsCache;
  int _kartenHeuteGezeigt;
  int _kartenHeuteTag;
  List<Rolle>? _startTeam;
  final int _projektTage;
  final int _sprintTage;
  final bool _mitDailies;
  final bool _mitTutorial;
  final String _firmenname;
  final Projektart _projektart;
  final int _startKapital;
  String _aktiveRolle;
  List<String> _geseheneRollenKarten;

  SpielSitzung({
    required String firmenname,
    required Firma firma,
    required PlanungsZyklus zyklus,
    int tag = 0,
    Takt? takt,
    TeamAenderungen teamAenderungen = const TeamAenderungen(),
    LernpfadFortschritt akademieFortschritt = const LernpfadFortschritt(),
    List<Huerde>? leichteHuerdenFeed,
    List<Huerde> letzteHuerden = const [],
    TagesZusammenfassung? letzteZusammenfassung,
    SprungZusammenfassung? sprungZusammenfassung,
    String? offeneEntscheidungId,
    Map<String, dynamic>? beratungsCache,
    int kartenHeuteGezeigt = 0,
    int kartenHeuteTag = -1,
    List<Rolle>? startTeam,
    int projektTage = 45,
    int sprintTage = 10,
    bool mitDailies = true,
    bool mitTutorial = false,
    Projektart projektart = Projektart.software,
    int startKapital = 15000,
    String aktiveRolle = 'ceo',
    List<String> geseheneRollenKarten = const [],
  })  : _firmenname = firmenname,
        _firma = firma,
        _zyklus = zyklus,
        _tag = tag,
        _takt = takt ?? Takt(),
        _teamAenderungen = teamAenderungen,
        _akademieFortschritt = akademieFortschritt,
        _leichteHuerdenFeed = leichteHuerdenFeed ?? [],
        _letzteHuerden = letzteHuerden,
        _letzteZusammenfassung = letzteZusammenfassung,
        _sprungZusammenfassung = sprungZusammenfassung,
        _offeneEntscheidungId = offeneEntscheidungId,
        _beratungsCache = beratungsCache ?? {},
        _kartenHeuteGezeigt = kartenHeuteGezeigt,
        _kartenHeuteTag = kartenHeuteTag,
        _startTeam = startTeam,
        _projektTage = projektTage,
        _sprintTage = sprintTage,
        _mitDailies = mitDailies,
        _mitTutorial = mitTutorial,
        _projektart = projektart,
        _startKapital = startKapital,
        _aktiveRolle = aktiveRolle,
        _geseheneRollenKarten = List<String>.from(geseheneRollenKarten);

  // --- Getter ---
  int get tag => _tag;
  Takt get takt => _takt;
  Firma get firma => _firma;
  PlanungsZyklus get zyklus => _zyklus;
  TeamAenderungen get teamAenderungen => _teamAenderungen;
  LernpfadFortschritt get akademieFortschritt => _akademieFortschritt;
  List<Huerde> get leichteHuerdenFeed => List.unmodifiable(_leichteHuerdenFeed);
  List<Huerde> get letzteHuerden => _letzteHuerden;
  TagesZusammenfassung? get letzteZusammenfassung => _letzteZusammenfassung;
  SprungZusammenfassung? get sprungZusammenfassung => _sprungZusammenfassung;
  String? get offeneEntscheidungId => _offeneEntscheidungId;
  int get kartenHeuteGezeigt => _kartenHeuteGezeigt;
  int get kartenHeuteTag => _kartenHeuteTag;
  List<Rolle> get startTeam => List.unmodifiable(_startTeam ?? const []);
  List<Rolle>? get startTeamOrNull =>
      (_startTeam == null || _startTeam!.isEmpty)
          ? null
          : List.unmodifiable(_startTeam!);
  int get projektTage => _projektTage;
  int get sprintTage => _sprintTage;
  bool get mitDailies => _mitDailies;
  bool get mitTutorial => _mitTutorial;
  String get firmenname => _firmenname;
  Projektart get projektart => _projektart;
  int get startKapital => _startKapital;
  String get aktiveRolle => _aktiveRolle;
  List<String> get geseheneRollenKarten =>
      List.unmodifiable(_geseheneRollenKarten);

  void setzeAktiveRolle(String rolle) {
    if (_aktiveRolle != rolle) {
      _aktiveRolle = rolle;
      notifyListeners();
    }
  }

  void markiereRollenKarteGesehen(String rolle) {
    if (!_geseheneRollenKarten.contains(rolle)) {
      _geseheneRollenKarten = [..._geseheneRollenKarten, rolle];
      notifyListeners();
    }
  }

  // --- Mutationen ---
  void setzeTag(int neuerTag) {
    if (_tag != neuerTag) {
      _tag = neuerTag;
      notifyListeners();
    }
  }

  void setzeZyklus(PlanungsZyklus neu) {
    _zyklus = neu;
    notifyListeners();
  }

  void setzeStartTeam(List<Rolle>? neu) {
    _startTeam = neu;
    notifyListeners();
  }

  void aktualisiereTeam(TeamAenderungen neu) {
    _teamAenderungen = neu;
    notifyListeners();
  }

  void aktualisiereAkademie(LernpfadFortschritt neu) {
    _akademieFortschritt = neu;
    notifyListeners();
  }

  /// BUG-01 / SD-02: Fuegt dem Feed eine leichte Huerde hinzu (ohne Dublette)
  /// und begrenzt ihn auf [maxEintraege].
  void fuegeLeichteHuerdeHinzu(Huerde huerde, {int maxEintraege = 20}) {
    final schonDa = _leichteHuerdenFeed.any(
      (e) =>
          e.day == huerde.day && e.art == huerde.art && e.titel == huerde.titel,
    );
    if (schonDa) return;
    _leichteHuerdenFeed.add(huerde);
    while (_leichteHuerdenFeed.length > maxEintraege) {
      _leichteHuerdenFeed.removeAt(0);
    }
    notifyListeners();
  }

  /// BUG-01: Leert den Feed.
  void leereLeichteHuerdenFeed() {
    if (_leichteHuerdenFeed.isNotEmpty) {
      _leichteHuerdenFeed.clear();
      notifyListeners();
    }
  }

  void setzeLetzteZusammenfassung(TagesZusammenfassung? neu) {
    _letzteZusammenfassung = neu;
    notifyListeners();
  }

  void setzeSprungZusammenfassung(SprungZusammenfassung? neu) {
    _sprungZusammenfassung = neu;
    notifyListeners();
  }

  void setzeLetzteHuerden(List<Huerde> huerden) {
    _letzteHuerden = huerden;
    notifyListeners();
  }

  void setzeOffeneEntscheidung(String? id) {
    _offeneEntscheidungId = id;
    notifyListeners();
  }

  void setzeKartenHeute({int? gezeigt, int? tag}) {
    if (gezeigt != null) _kartenHeuteGezeigt = gezeigt;
    if (tag != null) _kartenHeuteTag = tag;
  }

  void merkeKarteGezeigt(int tag) {
    if (_kartenHeuteTag == tag) {
      _kartenHeuteGezeigt++;
    } else {
      _kartenHeuteTag = tag;
      _kartenHeuteGezeigt = 1;
    }
    notifyListeners();
  }

  void cacheBeratung(String key, dynamic wert) {
    _beratungsCache[key] = wert;
  }

  dynamic getCachedBeratung(String key) => _beratungsCache[key];

  void leereBeratungsCache() {
    _beratungsCache.clear();
  }

  // --- Serialisierung (SPS-02 & ARC-01 & ARC-05) ---

  /// Erzeugt den [Spielstand] aus dieser Sitzung.
  Spielstand zuSpielstand({
    int phaseIndex = 0,
    List<String>? offeneEntscheidungen,
    List<String> verlieheneAchievements = const [],
    bool teamRegelnAktiv = false,
    bool abgeschlossen = false,
    List<String> aktivePhasen = const [],
  }) =>
      Spielstand.aus(
        firmenname: _firmenname,
        projektart: _projektart,
        startKapital: _firma.startKapital.toInt(),
        projektTage: _projektTage,
        sprintTage: _sprintTage,
        mitDailies: _mitDailies,
        mitTutorial: _mitTutorial,
        tag: _tag,
        phaseIndex: phaseIndex,
        firma: _firma,
        zyklus: _zyklus,
        offeneEntscheidungen: offeneEntscheidungen ??
            (_offeneEntscheidungId != null
                ? [_offeneEntscheidungId!]
                : const []),
        verlieheneAchievements: verlieheneAchievements,
        teamRegelnAktiv: teamRegelnAktiv,
        abgeschlossen: abgeschlossen,
        teamAenderungen: _teamAenderungen,
        akademieFortschritt: _akademieFortschritt,
        startTeam: startTeamOrNull,
        aktiveRolle: _aktiveRolle,
        geseheneRollenKarten: _geseheneRollenKarten,
        aktivePhasen: aktivePhasen,
      );

  Map<String, Object?> toJson({int phaseIndex = 0}) =>
      zuSpielstand(phaseIndex: phaseIndex).toJson();

  /// Rekonstruiert eine Sitzung aus einem [Spielstand].
  static SpielSitzung ausSpielstand(Spielstand stand) {
    final firma = stand.firmaWiederherstellen();
    final zyklus = stand.zyklusWiederherstellen();
    return SpielSitzung(
      firmenname: stand.firmenname,
      firma: firma,
      zyklus: zyklus,
      tag: stand.tag,
      teamAenderungen: stand.teamAenderungen,
      akademieFortschritt: stand.akademieFortschritt,
      startTeam: stand.startTeam,
      projektTage: stand.projektTage,
      sprintTage: stand.sprintTage,
      mitDailies: stand.mitDailies,
      mitTutorial: stand.mitTutorial,
      projektart: stand.projektart,
      startKapital: stand.startKapital,
      offeneEntscheidungId: stand.offeneEntscheidungen.isNotEmpty
          ? stand.offeneEntscheidungen.first
          : null,
      aktiveRolle: stand.aktiveRolle,
      geseheneRollenKarten: stand.geseheneRollenKarten,
    );
  }

  /// Rekonstruiert eine Sitzung direkt aus JSON.
  static SpielSitzung? ausJson(Map<String, Object?> json) {
    final stand = Spielstand.fromJson(json);
    return ausSpielstand(stand);
  }
}
