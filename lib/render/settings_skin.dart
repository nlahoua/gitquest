// SettingsSkin — die Einstellungen des Spielers.
//
// VIER FELDER, MEHR NICHT:
//   1. Base-URL des OpenAI-kompatiblen Endpunkts
//   2. Modellname
//   3. Token (obscureText — nie im Klartext auf dem Schirm)
//   4. "Verbindung testen" — probiert es EINMAL, mit Rueckmeldung
//
// WAS HIER NICHT PASSIERT:
//   * Das Token wird nirgends angezeigt, geloggt oder serialisiert.
//     Es geht in [TokenSpeicher] und von dort direkt in den
//     Authorization-Header des [LlmBerater].
//   * Die Ansicht liest NICHTS aus der Engine (#102). Sie kennt nur
//     TokenSpeicher und Berater — beides wird hereingereicht.
//
// WARUM DER TEST MIT EINEM GEFaelschten BERATER LAEUFT:
//   Ein Widget-Test, der echtes HTTP ruft, ist nicht deterministisch
//   (SIM-01) und faellt im CI ohne Netz um. Deshalb bekommt [SettingsSkin]
//   seinen [Berater] als Parameter — im Test ein Doppel, im Spiel der
//   echte. Genau dieselbe Trennung wie Report/Berater im Kern.

import 'package:flutter/material.dart';

import '../core/abschluss.dart';
import '../core/berater.dart';
import '../core/llm_transport.dart';
import 'token_speicher.dart';
import 'marke.dart';
import '../ui/komponenten/komponenten.dart';
import '../ui/tokens/tokens.dart';

/// #116 (Teil 4): Wo Base-URL und Modell liegen — getrennt vom Token.
///
/// Das Token hat einen eigenen, strengen Speicher ([TokenSpeicher]). URL und
/// Modell sind keine Geheimnisse; sie duerfen im selben Speicher wie das
/// Token oder daneben liegen. Diese schmale Schnittstelle macht das testbar.
///
/// Punkt 3: Dazu kommt das bool-Feld "Benachrichtigungen an/aus". Es ist
/// DEFAULT AN — fehlend/null bedeutet an, damit ein altes gespeichertes
/// Profil die Hinweise nicht still abschaltet.
abstract class EinstellungSpeicher {
  Future<String?> liesBaseUrl();
  Future<String?> liesModell();
  Future<void> schreibBaseUrl(String url);
  Future<void> schreibModell(String modell);

  /// Punkt 3: Benachrichtigungen an/aus. null = noch nie gesetzt = AN.
  Future<bool?> liesBenachrichtigungen();
  Future<void> schreibBenachrichtigungen(bool an);

  /// UI-02: Animationen an/aus (Geld-Bewegung, Szene-Leerlauf).
  /// null = noch nie gesetzt = AN.
  Future<bool?> liesAnimationen();
  Future<void> schreibAnimationen(bool an);

  /// UI-09: Ton an/aus (System-Ton bei wichtigen Ereignissen).
  /// null = noch nie gesetzt = AN.
  Future<bool?> liesTon();
  Future<void> schreibTon(bool an);

  /// UI-09: Haptik an/aus (Vibration bei wichtigen Ereignissen).
  /// null = noch nie gesetzt = AN.
  Future<bool?> liesHaptik();
  Future<void> schreibHaptik(bool an);

  /// VK-19: Trainermodus für Schulungen (alle 7 Module freigeschaltet).
  /// Default AUS.
  Future<bool?> liesTrainermodus() async => false;
  Future<void> schreibTrainermodus(bool an) async {}

  /// ROL-06: Bevorzugte Rollenperspektive über Partien hinweg (Standard 'ceo').
  Future<String?> liesBevorzugteRolle() async => null;
  Future<void> schreibBevorzugteRolle(String rolle) async {}

  /// ROL-04 / ROL-06: Bereits gesehene Rollen-Karten über Partien hinweg.
  Future<List<String>> liesGeseheneRollenKarten() async => const [];
  Future<void> schreibGeseheneRollenKarten(List<String> rollen) async {}
}

/// Vorgabe: haelt URL und Modell nur im Arbeitsspeicher — wie das Token.
class EinstellungImSpeicher implements EinstellungSpeicher {
  String? _baseUrl;
  String? _modell;
  bool? _benachrichtigungen;
  bool? _animationen;
  bool? _ton;
  bool? _haptik;
  bool? _trainermodus;
  String? _bevorzugteRolle;
  List<String> _geseheneRollenKarten = const [];

  @override
  Future<String?> liesBaseUrl() async => _baseUrl;

  @override
  Future<String?> liesModell() async => _modell;

  @override
  Future<void> schreibBaseUrl(String url) async {
    final s = url.trim();
    _baseUrl = s.isEmpty ? null : s;
  }

  @override
  Future<void> schreibModell(String modell) async {
    final s = modell.trim();
    _modell = s.isEmpty ? null : s;
  }

  @override
  Future<bool?> liesBenachrichtigungen() async => _benachrichtigungen;

  @override
  Future<void> schreibBenachrichtigungen(bool an) async {
    _benachrichtigungen = an;
  }

  @override
  Future<bool?> liesAnimationen() async => _animationen;

  @override
  Future<void> schreibAnimationen(bool an) async {
    _animationen = an;
  }

  @override
  Future<bool?> liesTon() async => _ton;

  @override
  Future<void> schreibTon(bool an) async {
    _ton = an;
  }

  @override
  Future<bool?> liesHaptik() async => _haptik;

  @override
  Future<void> schreibHaptik(bool an) async {
    _haptik = an;
  }

  @override
  Future<bool?> liesTrainermodus() async => _trainermodus;

  @override
  Future<void> schreibTrainermodus(bool an) async {
    _trainermodus = an;
  }

  @override
  Future<String?> liesBevorzugteRolle() async => _bevorzugteRolle;

  @override
  Future<void> schreibBevorzugteRolle(String rolle) async {
    _bevorzugteRolle = rolle.trim().isEmpty ? null : rolle.trim();
  }

  @override
  Future<List<String>> liesGeseheneRollenKarten() async =>
      List<String>.unmodifiable(_geseheneRollenKarten);

  @override
  Future<void> schreibGeseheneRollenKarten(List<String> rollen) async {
    _geseheneRollenKarten = List<String>.from(rollen);
  }
}

/// Ein Berater, der nichts tut ausser zu melden, dass er da ist.
///
/// NUR noch fuer Tests der BEDIENUNG (Knopf, Zustand, Rueckmeldung) — im
/// Spiel wird der Verbindungstest ueber den ECHTEN [LlmBerater] gefahren
/// (#116, Teil 1). Dieses Doppel braucht kein Netz und keine Plattform.
class PruefBerater implements Berater {
  /// Was der Test zurueckmeldet. Aenderbar, damit Tests beide Wege
  /// pruefen koennen: erreichbar und nicht erreichbar.
  final bool erreichbar;

  const PruefBerater({this.erreichbar = true});

  @override
  Future<Beratung> berate(AbschlussReport report) async {
    if (!erreichbar) {
      return const Beratung(
        zusammenfassung: '',
        zusatz: ['Der Dienst antwortete nicht. Bitte URL und Token prüfen.'],
        quelle: 'lokal',
      );
    }
    return const Beratung(
      zusammenfassung: 'Verbindung steht. Der Dienst hat geantwortet.',
      zusatz: [
        'Dies war ein Test mit einer Beispiel-Anfrage. Es wurden keine '
            'Spieldaten übertragen.',
      ],
      quelle: 'llm',
    );
  }
}

class SettingsSkin extends StatefulWidget {
  /// Wo das Token liegt. Die Ansicht entscheidet NICHT, wie gespeichert
  /// wird — sie fragt nur.
  final TokenSpeicher speicher;

  /// #116 (Teil 4): Speicher fuer Base-URL und Modell (keine Geheimnisse).
  /// Null bedeutet: nur im Arbeitsspeicher dieser Ansicht.
  final EinstellungSpeicher? einstellungen;

  /// Der Berater, der beim Test gefragt wird. Im Spiel der echte,
  /// im Test ein Doppel.
  final Berater berater;

  /// #116 (Teil 1): Der echte HTTP-Transport fuer den Verbindungstest.
  /// Hereingereicht, damit der Kern frei von dart:io bleibt und Tests
  /// ohne Netz laufen koennen.
  final LlmTransport? transport;

  /// Wird gerufen, wenn sich die Einstellungen geaendert haben — damit
  /// die Abschluss-Ansicht den neuen Berater benutzt.
  final void Function(Berater)? onBeraterGeaendert;

  /// GP-PAY-05/10: Zusaetzliche Karten, die UNTEN in die Einstellungen
  /// gehaengt werden (Gruendungs-Angebot, Datenschutz-Zusage). Sie liegen
  /// in DIESER Liste, damit kein verschachteltes Scrollable entsteht.
  final List<Widget> zusatzKarten;

  /// UX-11: Im Spiel nur Spieleinstellungen anzeigen (keine Berater-Felder).
  final bool nurSpielEinstellungen;

  const SettingsSkin({
    super.key,
    required this.speicher,
    this.einstellungen,
    required this.berater,
    this.transport,
    this.onBeraterGeaendert,
    this.zusatzKarten = const [],
    this.nurSpielEinstellungen = false,
  });

  @override
  State<SettingsSkin> createState() => _SettingsSkinState();
}

class _SettingsSkinState extends State<SettingsSkin> {
  final _urlController = TextEditingController();
  final _modellController = TextEditingController();
  final _tokenController = TextEditingController();

  /// #116 (Teil 4): Der Speicher fuer URL und Modell. Wenn das Widget
  /// keinen hereingereicht hat, haelt diese Instanz die Werte bis zum
  /// Schliessen — genau wie das Token im Standardfall.
  late final EinstellungSpeicher _einst =
      widget.einstellungen ?? EinstellungImSpeicher();

  /// Versteckt das Token. Der Standard — und der Schalter bleibt sichtbar,
  /// weil ein Feld, das man nicht pruefen kann, beim Tippen aergert.
  bool _versteckt = true;

  /// Punkt 3: Benachrichtigungen an/aus. DEFAULT AN — fehlend/null = an.
  bool _benachrichtigungen = true;
  // UI-02: Animationen an/aus — Default AN.
  bool _animationen = true;
  // UI-09: Ton und Haptik an/aus — Default AN.
  bool _ton = true;
  bool _haptik = true;
  // VK-19: Trainermodus für Schulungen — Default AUS.
  bool _trainermodus = false;

  /// Der Zustand des letzten Tests. null = noch nicht getestet.
  bool? _testOk;
  String _testMeldung = '';
  bool _laeuft = false;

  @override
  void initState() {
    super.initState();
    _ladeGespeichertes();
  }

  Future<void> _ladeGespeichertes() async {
    final t = await widget.speicher.lies();
    final url = await _einst.liesBaseUrl();
    final modell = await _einst.liesModell();
    final benach = await _einst.liesBenachrichtigungen();
    final anim = await _einst.liesAnimationen();
    final ton = await _einst.liesTon();
    final haptik = await _einst.liesHaptik();
    final trainer = await _einst.liesTrainermodus();
    if (!mounted) return;
    setState(() {
      _tokenController.text = t ?? '';
      _urlController.text = url ?? '';
      _modellController.text = modell ?? '';
      // Fehlend/null bedeutet AN (Default).
      _benachrichtigungen = benach ?? true;
      _animationen = anim ?? true;
      _ton = ton ?? true;
      _haptik = haptik ?? true;
      _trainermodus = trainer ?? false;
    });
  }

  @override
  void dispose() {
    _urlController.dispose();
    _modellController.dispose();
    _tokenController.dispose();
    super.dispose();
  }

  /// Sammelt die drei Felder zu einem Berater. Kein Feld → lokaler Berater.
  /// #116 (Teil 5): der echte Transport wird hereingereicht, damit dieses
  /// Widget selbst kein dart:io braucht.
  Berater _baueBerater() {
    final url = _urlController.text.trim();
    final token = _tokenController.text.trim();
    final modell = _modellController.text.trim();
    if (url.isEmpty || token.isEmpty) return const LokalerBerater();
    return LlmBerater(
      baseUrl: url,
      modell: modell,
      token: token,
      transport: widget.transport,
    );
  }

  /// #116 (Teil 4): speichert ALLE drei Felder — Token, Base-URL und Modell.
  /// Vorher blieb nur das Token erhalten, URL und Modell waren nach dem
  /// Neustart weg.
  Future<void> _speichern() async {
    await widget.speicher.schreib(_tokenController.text);
    await _einst.schreibBaseUrl(_urlController.text);
    await _einst.schreibModell(_modellController.text);
    await _einst.schreibBenachrichtigungen(_benachrichtigungen);
    await _einst.schreibAnimationen(_animationen);
    await _einst.schreibTon(_ton);
    await _einst.schreibHaptik(_haptik);
    await _einst.schreibTrainermodus(_trainermodus);
    if (!mounted) return;
    setState(() {});
    widget.onBeraterGeaendert?.call(_baueBerater());
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: Farben.flaeche2,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(KitRadien.chip),
          side: const BorderSide(color: Farben.rahmenHoch),
        ),
        content: const Text(
          'Einstellungen gespeichert',
          style: TextStyle(color: Farben.textPrimaer, fontSize: typoTextKlein),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _trainermodusUmschalten() async {
    final aktiv = _trainermodus;
    final bestaetigt = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        key: const Key('trainermodus-bestaetigen-dialog'),
        title: Text(
          aktiv ? 'Trainermodus deaktivieren?' : 'Trainermodus aktivieren?',
        ),
        content: Text(
          aktiv
              ? 'Die Module werden wieder nach dem regulären Lernfortschritt freigeschaltet.'
              : 'Dadurch werden alle 7 Module freigeschaltet und Einstufungsprüfungen übersprungen.',
        ),
        actions: [
          TextButton(
            key: const Key('trainermodus-abbrechen'),
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Abbrechen'),
          ),
          TextButton(
            key: const Key('trainermodus-bestaetigen'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(aktiv ? 'Deaktivieren' : 'Aktivieren'),
          ),
        ],
      ),
    );
    if (bestaetigt == true && mounted) {
      final neu = !_trainermodus;
      setState(() => _trainermodus = neu);
      await _einst.schreibTrainermodus(neu);
    }
  }

  /// #116 (Teil 1): "Verbindung testen" schickt eine ECHTE, minimale
  /// Anfrage an den konfigurierten Dienst — und meldet ehrlich Erfolg,
  /// Statuscode oder Timeout. Vorher wurde immer ein [PruefBerater]
  /// gefragt, der per Konstruktion Erfolg meldete.
  Future<void> _testen() async {
    setState(() {
      _laeuft = true;
      _testOk = null;
      _testMeldung = '';
    });

    final url = _urlController.text.trim();
    final token = _tokenController.text.trim();
    final modell = _modellController.text.trim();

    // Ein Test-Doppel (PruefBerater) wird weiterhin respektiert, damit die
    // BEDIENUNG ohne Netz pruefbar bleibt. Im Spiel kommt der echte Berater.
    if (widget.berater is PruefBerater) {
      final ergebnis = await widget.berater.berate(_leererReport);
      if (!mounted) return;
      setState(() {
        _laeuft = false;
        _testOk = ergebnis.quelle == 'llm';
        _testMeldung = ergebnis.zusatz.isEmpty
            ? ergebnis.zusammenfassung
            : ergebnis.zusatz.first;
      });
      return;
    }

    // Der echte Weg: ein LlmBerater mit dem echten Transport.
    final llm = LlmBerater(
      baseUrl: url,
      modell: modell,
      token: token,
      transport: widget.transport,
    );
    final test = await llm.pruefeVerbindung();
    if (!mounted) return;
    if (test.ok) {
      await widget.speicher.schreib(token);
      await _einst.schreibBaseUrl(url);
      await _einst.schreibModell(modell);
      widget.onBeraterGeaendert?.call(llm);
    }
    if (!mounted) return;
    setState(() {
      _laeuft = false;
      _testOk = test.ok;
      _testMeldung = test.ok ? '${test.meldung} (aktiviert)' : test.meldung;
    });
  }

  static const _leererReport = AbschlussReport(
    firmenname: '',
    projektart: '',
    startKapital: 0,
    endKapital: 0,
    umsatz: 0,
    aufwand: 0,
    ergebnis: 0,
    firmenwert: 0,
    geplanteTage: 0,
    tatsaechlicheTage: 0,
    huerden: 0,
    verloreneTage: 0,
    endQualitaet: 0,
    endReputation: 0,
    offeneBugs: 0,
    merges: 0,
    zeremonienGehalten: 0,
    zeremonienUebersprungen: 0,
    kosten: [],
    einnahmen: [],
    lehren: [],
  );

  void _setzePreset(String url, String modell) {
    setState(() {
      _urlController.text = url;
      _modellController.text = modell;
      _testOk = null;
      _testMeldung = '';
    });
  }

  Widget _presetLeiste() => Wrap(
        spacing: Abstaende.s,
        runSpacing: Abstaende.xs,
        children: [
          _presetChip(
            key: const Key('llm-preset-gemini'),
            label: 'Google Gemini (Flash-Lite)',
            url: 'https://generativelanguage.googleapis.com/v1beta/openai',
            modell: 'gemini-flash-lite-latest',
          ),
          _presetChip(
            key: const Key('llm-preset-openai'),
            label: 'OpenAI (gpt-4o-mini)',
            url: 'https://api.openai.com/v1',
            modell: 'gpt-4o-mini',
          ),
          _presetChip(
            key: const Key('llm-preset-ollama'),
            label: 'Lokal (Ollama)',
            url: 'http://localhost:11434/v1',
            modell: 'llama3.2',
          ),
        ],
      );

  Widget _presetChip({
    required Key key,
    required String label,
    required String url,
    required String modell,
  }) {
    final aktiv = _urlController.text.trim() == url &&
        _modellController.text.trim() == modell;
    return Semantics(
      button: true,
      selected: aktiv,
      label: 'Vorlage $label',
      child: InkWell(
        key: key,
        borderRadius: BorderRadius.circular(KitRadien.kreis),
        onTap: () => _setzePreset(url, modell),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: Abstaende.m,
            vertical: Abstaende.xs,
          ),
          decoration: BoxDecoration(
            color:
                aktiv ? Farben.akzent.withValues(alpha: 0.16) : Farben.flaeche2,
            borderRadius: BorderRadius.circular(KitRadien.kreis),
            border: Border.all(
              color: aktiv ? Farben.akzent : Farben.rahmenKarte,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: aktiv ? Farben.akzentHell : Farben.textSekundaer,
              fontSize: typoMikro,
              fontWeight: aktiv ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: ListView(
          padding: const EdgeInsets.all(Abstaende.l),
          children: [
            if (!widget.nurSpielEinstellungen) ...[
              _titel('Erweitert: Berater (optional)'),
              _hinweis(
                'Ohne Token bleibt alles lokal: der Report rechnet und erklärt '
                'sich selbst. Mit Token formuliert ein Modell die Analyse aus. '
                'Übertragen werden NUR die Zahlen des Reports.',
              ),
              const SizedBox(height: Abstaende.s),
              _hinweis(
                'Das Token wird ${widget.speicher.beschreibung} gehalten. Es '
                'verlässt dieses Gerät nur als Authorization-Header an die '
                'eingetragene Adresse.',
                farbe: Farben.akzent,
              ),
              const SizedBox(height: Abstaende.m),
              _presetLeiste(),
              const SizedBox(height: Abstaende.m),
              _feld('Base-URL', _urlController,
                  'https://generativelanguage.googleapis.com/v1beta/openai'),
              const SizedBox(height: Abstaende.m),
              _feld(
                  'Modell', _modellController, 'z.B. gemini-flash-lite-latest'),
              const SizedBox(height: Abstaende.m),
              _tokenFeld(),
              const SizedBox(height: Abstaende.l),
              Row(
                children: [
                  Expanded(
                    child: SpielKnopf.kompakt(
                      key: const Key('llm-verbindung-testen'),
                      beschriftung: _laeuft ? 'Teste…' : 'Verbindung testen',
                      rolle: KnopfRolle.sekundaer,
                      onDruck: _laeuft ? null : _testen,
                    ),
                  ),
                  const SizedBox(width: Abstaende.s),
                  Expanded(
                    child: SpielKnopf.kompakt(
                      key: const Key('einstellungen-speichern'),
                      beschriftung: 'Speichern',
                      onDruck: _speichern,
                    ),
                  ),
                ],
              ),
              if (_testOk != null) ...[
                const SizedBox(height: Abstaende.m),
                _rueckmeldung(),
              ],
              const SizedBox(height: Abstaende.xl),
            ],
            // UI-02: Animationen (Geld-Bewegung, Szene-Leerlauf) an/aus.
            // Default AN; wer keine Bewegung moechte, schaltet hier ab.
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Animationen an',
                    style: TextStyle(
                        color: Farben.textPrimaer, fontSize: typoLabel),
                  ),
                ),
                Semantics(
                  label: 'Animationen an',
                  child: Switch(
                    key: const Key('animationenSchalter'),
                    value: _animationen,
                    activeThumbColor: Farben.akzent,
                    onChanged: (v) {
                      setState(() => _animationen = v);
                      // ignore: discarded_futures
                      _einst.schreibAnimationen(v);
                    },
                  ),
                ),
              ],
            ),
            // UI-09: Ton bei wichtigen Ereignissen (Situation, Insolvenz,
            // Sterne-Feier, bestaetigte Entscheidung). Default AN.
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Ton an',
                    style: TextStyle(
                        color: Farben.textPrimaer, fontSize: typoLabel),
                  ),
                ),
                Semantics(
                  label: 'Ton an',
                  child: Switch(
                    key: const Key('tonSchalter'),
                    value: _ton,
                    activeThumbColor: Farben.akzent,
                    onChanged: (v) {
                      setState(() => _ton = v);
                      // ignore: discarded_futures
                      _einst.schreibTon(v);
                    },
                  ),
                ),
              ],
            ),
            // UI-09: Haptik (Vibration) bei wichtigen Ereignissen. Default AN.
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Haptik an',
                    style: TextStyle(
                        color: Farben.textPrimaer, fontSize: typoLabel),
                  ),
                ),
                Semantics(
                  label: 'Haptik an',
                  child: Switch(
                    key: const Key('haptikSchalter'),
                    value: _haptik,
                    activeThumbColor: Farben.akzent,
                    onChanged: (v) {
                      setState(() => _haptik = v);
                      // ignore: discarded_futures
                      _einst.schreibHaptik(v);
                    },
                  ),
                ),
              ],
            ),
            // VK-19: Trainermodus nur über die Einstellungen (mit Rückfrage).
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Trainermodus für Schulungen',
                    style: TextStyle(
                        color: Farben.textPrimaer, fontSize: typoLabel),
                  ),
                ),
                Semantics(
                  label: 'Trainermodus für Schulungen',
                  child: Switch(
                    key: const Key('einstellungen-trainermodus-schalter'),
                    value: _trainermodus,
                    activeThumbColor: Farben.warnung,
                    onChanged: (_) => _trainermodusUmschalten(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Abstaende.xs),
            _hinweis(
              'Hinweis zu Benachrichtigungen: Lokale Meldungen wirken nur, '
              'solange die App geöffnet ist oder im Hintergrund läuft.',
              farbe: Farben.textGedaempft2,
            ),
            // GP-PAY-05/10: Zusaetzliche Karten (Gruendungs-Angebot,
            // Datenschutz-Zusage) liegen IN dieser Liste — kein verschachteltes
            // Scrollable.
            if (widget.zusatzKarten.isNotEmpty) ...[
              const SizedBox(height: Abstaende.xl),
              for (final k in widget.zusatzKarten) k,
            ],
          ],
        ),
      ),
    );
  }

  Widget _tokenFeld() => TextField(
        key: const Key('llm-token-feld'),
        controller: _tokenController,
        obscureText: _versteckt,
        autocorrect: false,
        enableSuggestions: false,
        style: const TextStyle(color: Farben.textPrimaer, fontSize: typoLabel),
        decoration: InputDecoration(
          labelText: 'Token',
          labelStyle: const TextStyle(color: Farben.textSekundaer),
          floatingLabelBehavior: FloatingLabelBehavior.always,
          filled: true,
          fillColor: Marke.kartenFlaeche,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(Radien.klein),
            borderSide: const BorderSide(color: Farben.rahmenKarte),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(Radien.klein),
            borderSide: const BorderSide(color: Farben.rahmenKarte),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(Radien.klein),
            borderSide: const BorderSide(color: Farben.akzent),
          ),
          hintText: 'API-Schlüssel einfügen',
          hintStyle: const TextStyle(color: Farben.textGedaempft),
          suffixIconConstraints:
              const BoxConstraints(minWidth: 52, minHeight: 44),
          suffixIcon: Padding(
            padding: const EdgeInsets.only(right: Abstaende.xs),
            child: SizedBox(
              width: 44,
              height: 44,
              child: SpielKnopf.icon(
                key: const Key('llm-token-sichtbarkeit'),
                beschriftung: _versteckt ? 'Token anzeigen' : 'Token verbergen',
                iconData: _versteckt ? Icons.visibility_off : Icons.visibility,
                rolle: KnopfRolle.sekundaer,
                onDruck: () => setState(() => _versteckt = !_versteckt),
              ),
            ),
          ),
        ),
      );

  Widget _feld(String label, TextEditingController c, String hinweis) =>
      TextField(
        controller: c,
        style: const TextStyle(color: Farben.textPrimaer, fontSize: typoLabel),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Farben.textSekundaer),
          floatingLabelBehavior: FloatingLabelBehavior.always,
          filled: true,
          fillColor: Marke.kartenFlaeche,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(Radien.klein),
            borderSide: const BorderSide(color: Farben.rahmenKarte),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(Radien.klein),
            borderSide: const BorderSide(color: Farben.rahmenKarte),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(Radien.klein),
            borderSide: const BorderSide(color: Farben.akzent),
          ),
          hintText: hinweis,
          hintStyle: const TextStyle(color: Farben.textGedaempft),
        ),
      );

  Widget _rueckmeldung() {
    final ok = _testOk == true;
    final farbe = ok ? Farben.erfolgText : Farben.gefahr;
    return Container(
      key: const Key('llm-test-rueckmeldung'),
      width: double.infinity,
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: BoxDecoration(
        color: farbe.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(Radien.klein),
        border: Border.all(color: farbe.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            ok ? 'Verbindung steht' : 'Keine Verbindung',
            style: TextStyle(
              color: farbe,
              fontSize: typoBestandFliess,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: Abstaende.xs),
          Text(
            _testMeldung,
            style: const TextStyle(
                color: Farben.textSekundaer, fontSize: typoMetaHalbfein),
          ),
        ],
      ),
    );
  }

  Widget _titel(String t) => Padding(
        padding: const EdgeInsets.only(bottom: Abstaende.xs),
        child: Text(
          t,
          style: const TextStyle(
            color: Farben.textPrimaer,
            fontSize: typoText,
            fontWeight: FontWeight.w600,
          ),
        ),
      );

  Widget _hinweis(String t, {Color farbe = Farben.textSekundaer}) => Text(
        t,
        style:
            TextStyle(color: farbe, fontSize: typoMetaHalbfein, height: 1.35),
      );
}
