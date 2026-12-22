// Berater: die optionale LLM-Schicht auf dem Abschluss-Report.
//
// TRENNUNG, DIE WICHTIG IST:
//   * Der REPORT (abschluss.dart) rechnet aus dem Hauptbuch. Er braucht
//     kein Netz und funktioniert immer.
//   * Der BERATER formuliert den Report in Prosa und ergaenzt Ideen.
//     Er BRAUCHT ein Netz und ein Token — und darf fehlen.
//
// Deshalb gibt es ZWEI Umsetzungen desselben Vertrags:
//   * [LokalerBerater] — reine Regeln, kein Netz. Liefert IMMER etwas.
//   * [LlmBerater]     — HTTP an einen OpenAI-kompatiblen Endpunkt.
//
// Die App entscheidet: ohne Token (oder bei Fehler) faellt sie auf den
// lokalen Berater zurueck. Der Spieler bekommt also nie einen leeren
// Report, bloss weil kein Token gesetzt ist.
//
// SICHERHEIT (das Token des Spielers):
//   * Das Token lebt NUR zur Laufzeit in [LlmBerater] und wird nie
//     serialisiert, nie geloggt, nie in den Report geschrieben.
//   * Das Token geht ausschliesslich als Bearer-Header an eine HTTPS-URL.
//     Klartext-http:// ist gesperrt (#116, Teil 2) — nur http://localhost
//     bzw. http://127.0.0.1 bleibt als Ausnahme fuer lokale Server erlaubt.
//   * Der Report haengt [OhneToken]-Traegt-nur-Zahlen an: das LLM sieht
//     ausschliesslich Zahlen und Titel, keine personenbezogenen Daten.
//     Es gibt in diesem Spiel ohnehin keine Personendaten (DAT-05).
//
// #116 (Teil 5): lib/core importiert KEIN dart:io mehr. Der HTTP-Zugriff
// laeuft ueber die schmale Schnittstelle [LlmTransport] (core/llm_transport.dart);
// die echte Umsetzung liegt in render/llm_http_transport.dart.

import 'dart:convert';

import 'abschluss.dart';
import 'llm_transport.dart';
import 'format.dart';

/// Was der Berater liefert: Prosa plus optionale Zusatz-Ideen.
class Beratung {
  /// Die erzaehlte Zusammenfassung — 3 bis 6 Saetze.
  final String zusammenfassung;

  /// Zusaetzliche Beobachtungen, die der Report nicht ausrechnet —
  /// z. B. "das erinnert an den Klassiker: erst bauen, dann planen".
  final List<String> zusatz;

  /// Woher die Beratung stammt: 'lokal' oder 'llm'. Die UI kennzeichnet
  /// das — der Spieler soll wissen, ob er mit einem Modell spricht.
  final String quelle;

  const Beratung({
    required this.zusammenfassung,
    this.zusatz = const [],
    required this.quelle,
  });
}

/// Der Vertrag beider Berater.
abstract class Berater {
  /// Formuliert den Report. Wirft NICHT — Fehler werden zur Beratung
  /// mit [Beratung.quelle] == 'lokal' und einem Hinweis.
  Future<Beratung> berate(AbschlussReport report);
}

/// Der lokale Berater: Regeln statt Modell. Liefert immer eine Antwort.
///
/// Er ist KEIN Notnagel, sondern der Standard. Ein Report, der aus Zahlen
/// gebaut ist, braucht fuer den Kern keine KI — die Rechnung erklaert sich
/// selbst. Das Modell ist die Zugabe, nicht die Grundlage.
class LokalerBerater implements Berater {
  const LokalerBerater();

  @override
  Future<Beratung> berate(AbschlussReport r) async {
    final teile = <String>[];

    // 1. Das Ergebnis in einem Satz — das Wichtigste zuerst.
    if (r.imPlus) {
      teile.add('Das Projekt endete mit ${_eur(r.ergebnis)} Ueberschuss '
          'bei ${r.deckung.toStringAsFixed(0)}% Deckung. Der Auftrag hat '
          'sich getragen.');
    } else {
      teile.add('Das Projekt endete mit ${_eur(r.ergebnis.abs())} Verlust '
          'bei ${r.deckung.toStringAsFixed(0)}% Deckung — es wurde mehr '
          'ausgegeben als eingenommen.');
    }

    // 2. Der Verlauf in einem Satz.
    if (r.verzugTage > 0) {
      teile.add('Geplant waren ${r.geplanteTage} Tage, gebraucht wurden '
          '${r.tatsaechlicheTage}: ${r.huerden} Hürden kosteten '
          '${r.verloreneTage} Arbeitstage und schoben das Release um '
          '${r.verzugTage} Tage.');
    } else {
      teile.add('Der Termin wurde gehalten: ${r.tatsaechlicheTage} Tage '
          'wie geplant, bei ${r.huerden} Hürden ohne Verzug.');
    }

    // 3. Der groesste Hebel — der eine Posten, der am meisten kostete.
    final top = r.groessterPosten;
    if (top != null) {
      teile.add('Der größte Kostenblock waren ${top.titel} mit '
          '${_eur(top.betrag)} — rund ${_anteil(top.betrag, r.aufwand)}% '
          'des Gesamtaufwands.');
    }

    // 4. Der Stand der Software.
    teile.add('Zum Release: Qualität ${r.endQualitaet.toStringAsFixed(0)}, '
        'Reputation ${r.endReputation.toStringAsFixed(0)}, '
        '${r.merges} Merges, ${r.offeneBugs} offene Bugs, '
        '${r.zeremonienGehalten} gehaltene gegen '
        '${r.zeremonienUebersprungen} übersprungene Zeremonien.');

    // 5. AN-06: Die getroffenen ENTSCHEIDUNGEN beim Namen nennen.
    //
    // WARUM ES DIESEN ABSCHNITT GIBT:
    //   Der lokale Berater bekommt die Situations-/Entscheidungs-HISTORIE
    //   als Eingabe (ueber den Report) und wird dadurch konkreter: statt
    //   nur Zahlen zu wiederholen, benennt er die Wahlen, die wirklich
    //   gefallen sind. Die Abnahme verlangt mindestens ZWEI getroffene
    //   Entscheidungen namentlich.
    //
    // WOHER DIE NAMEN KOMMEN:
    //   Aus [AbschlussReport.entscheidungsGeschichte] — dieselbe Quelle,
    //   die der Report schon nutzt. Nichts wird erfunden: nur die Titel
    //   der tatsaechlich gebuchten Optionen, nach Tragweite sortiert.
    final wahlen = r.entscheidungsGeschichte;
    if (wahlen.isNotEmpty) {
      final namen = [for (final s in wahlen) s.titel];
      if (namen.length == 1) {
        teile.add('Eine Entscheidung praegte den Verlauf besonders: '
            '„${namen.first}".');
      } else {
        // Mindestens zwei Namen konkret — so verlangt es die Abnahme.
        teile.add('Zwei Entscheidungen praegten den Verlauf besonders: '
            '„${namen[0]}" und „${namen[1]}".');
      }
    }

    // 6. Die wirksamste Lehre.
    final lehre = r.wirksamsteLehre;
    if (lehre != null) {
      teile.add('Der größte Hebel für einen zweiten Durchlauf: '
          '${lehre.titel}. ${lehre.empfehlung}');
    }

    return Beratung(
      zusammenfassung: teile.join(' '),
      zusatz: [
        // AN-06: Die getroffenen Entscheidungen als Zusatz auflisten — je
        // Entscheidung Titel und Haltung, damit der Spieler sie wiedererkennt.
        for (final s in r.entscheidungsGeschichte)
          'Entscheidung: ${s.titel} (${s.zweigLabel})',
        for (final l in r.lehren) '${l.titel}: ${l.empfehlung}',
      ],
      quelle: 'lokal',
    );
  }
}

/// Der LLM-Berater: OpenAI-kompatibler HTTP-Endpunkt.
///
/// Frei konfigurierbar (Base-URL + Modell), damit OpenAI, DeepSeek,
/// Mistral und lokale Server (Ollama, LM Studio) mit EINEM Code-Pfad
/// bedient werden. Kein Anbieter ist eingebaut — keiner ist bevorzugt.
class LlmBerater implements Berater {
  final String baseUrl;
  final String modell;
  final String token;

  /// Wie lange auf die Antwort gewartet wird. Kurz: der Report steht
  /// lokal schon bereit, das Modell ist Bonus — nicht blockierend.
  final Duration zeitlimit;

  /// #116 (Teil 5): Wie HTTP gesprochen wird. Hereingereicht, damit der
  /// Kern nicht an dart:io haengt und Tests ohne Netz laufen. Der einzige
  /// Standard-Wert ist null; die UI setzt die echte Umsetzung.
  final LlmTransport? transport;

  const LlmBerater({
    required this.baseUrl,
    required this.modell,
    required this.token,
    this.zeitlimit = const Duration(seconds: 25),
    this.transport,
  });

  /// Steht genug Konfiguration bereit, um es ueberhaupt zu versuchen?
  bool get istBereit => baseUrl.trim().isNotEmpty && token.trim().isNotEmpty;

  /// #116 (Teil 2): Nur HTTPS ist erlaubt, damit das Token nicht im
  /// Klartext ueber das Netz geht. Ausnahme: lokale Server
  /// (http://localhost, http://127.0.0.1), bei denen nichts das Geraet
  /// verlaesst. Gibt null zurueck, wenn die URL zulaessig ist — sonst
  /// den Klartextgrund.
  static String? urlProblem(String baseUrl) {
    final roh = baseUrl.trim();
    if (roh.isEmpty) return 'keine URL eingetragen';
    final uri = Uri.tryParse(roh);
    if (uri == null || !uri.hasScheme) return 'ungültige URL';
    final schema = uri.scheme.toLowerCase();
    if (schema == 'https') return null;
    if (schema == 'http') {
      final host = uri.host.toLowerCase();
      if (host == 'localhost' || host == '127.0.0.1' || host == '::1') {
        return null; // lokaler Server — verlaesst das Geraet nicht
      }
      return 'http:// ist nur für localhost/127.0.0.1 erlaubt — für '
          'alles andere wird https:// gebraucht, sonst geht das Token im '
          'Klartext übers Netz.';
    }
    return 'Nur https:// (oder http://localhost) wird unterstützt.';
  }

  /// Ob die konfigurierte URL ueberhaupt zulaessig ist (#116, Teil 2).
  bool get urlOk => urlProblem(baseUrl) == null;

  /// HTTPS (oder lokales http) UND Token vorhanden?
  bool get istVersandbereit => istBereit && urlOk;

  /// Der Anfrage-Koerper: NUR Zahlen aus dem Report, keine Personendaten.
  String _koerper(AbschlussReport r) => jsonEncode({
        'model': modell,
        'messages': [
          {
            'role': 'system',
            'content': 'Du bist ein erfahrener Projektleiter und Coach. '
                'Analysiere den folgenden Projektabschluss eines '
                'Softwareprojekts. Antworte auf Deutsch, sachlich, ohne '
                'Floskeln. Gliedere kurz mit Überschriften (### Was gut lief, '
                '### Was nicht gut lief, ### Zwei Hebel) und knappen '
                'Stichpunkten. Verwende keine horizontalen Trennlinien (---). '
                'Erfinde KEINE Zahlen — nutze nur die gelieferten.',
          },
          {
            'role': 'user',
            'content': 'Hier die Abschlusszahlen als JSON:\n'
                '${jsonEncode(r.toJson())}',
          },
        ],
        'temperature': 0.3,
      });

  @override
  Future<Beratung> berate(AbschlussReport report) async {
    if (!istBereit) {
      // Kein Token/keine URL: kein Fehler, nur der lokale Weg.
      final lokal = await const LokalerBerater().berate(report);
      return Beratung(
        zusammenfassung: lokal.zusammenfassung,
        zusatz: lokal.zusatz,
        quelle: 'lokal',
      );
    }
    // #116 (Teil 2): Klartext-http:// (ausser localhost) wird gar nicht
    // erst versucht — das Token darf nicht unverschluesselt raus.
    final problem = urlProblem(baseUrl);
    if (problem != null) {
      final lokal = await const LokalerBerater().berate(report);
      return Beratung(
        zusammenfassung: lokal.zusammenfassung,
        zusatz: [
          'Die Base-URL wurde abgelehnt: $problem',
          ...lokal.zusatz,
        ],
        quelle: 'lokal',
      );
    }
    final t = transport;
    if (t == null) {
      // Kein Transport hereingereicht (z. B. im reinen Kern-Test):
      // kein Fehler, nur der lokale Weg.
      final lokal = await const LokalerBerater().berate(report);
      return Beratung(
        zusammenfassung: lokal.zusammenfassung,
        zusatz: lokal.zusatz,
        quelle: 'lokal',
      );
    }
    try {
      final antwort = await t.postJson(
        uri: _endpunkt,
        token: token,
        body: _koerper(report),
        timeout: zeitlimit,
      );
      if (antwort.statusCode != 200) {
        // Fehler werden zur lokalen Beratung — mit ehrlichem Hinweis.
        final grund = _fehlerHinweis(antwort.body, token);
        final lokal = await const LokalerBerater().berate(report);
        return Beratung(
          zusammenfassung: lokal.zusammenfassung,
          zusatz: [
            'Der Modell-Dienst antwortete mit Status ${antwort.statusCode}'
                '${grund.isEmpty ? "" : " ($grund)"} — '
                'die Analyse stammt daher aus den Regeln, nicht vom Modell.',
            ...lokal.zusatz,
          ],
          quelle: 'lokal',
        );
      }
      final text = _leseText(antwort.body);
      if (text == null || text.trim().isEmpty) {
        throw const FormatException('Leere Antwort vom Modell');
      }
      return Beratung(
        zusammenfassung: text.trim(),
        zusatz: [
          'Erzeugt von ${modell.isEmpty ? "dem Modell" : modell}. '
              'Die Zahlen stammen aus dem Spiel, die Formulierung vom Modell.',
        ],
        quelle: 'llm',
      );
    } catch (e) {
      // JEDER Fehler (Netz, Zeit, Format) faellt auf die Regeln zurueck.
      final lokal = await const LokalerBerater().berate(report);
      return Beratung(
        zusammenfassung: lokal.zusammenfassung,
        zusatz: [
          'Das Modell war nicht erreichbar (${e.runtimeType}) — die '
              'Analyse stammt daher aus den Regeln.',
          ...lokal.zusatz,
        ],
        quelle: 'lokal',
      );
    }
  }

  /// Der chat/completions-Endpunkt zur konfigurierten Base-URL.
  /// Normalisiert Google-AI-Studio-URLs automatisch auf den
  /// OpenAI-kompatiblen `/v1beta/openai/chat/completions`-Pfad.
  Uri get _endpunkt {
    final roh = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.tryParse(roh);
    if (uri != null &&
        uri.host.toLowerCase() == 'generativelanguage.googleapis.com' &&
        !uri.path.toLowerCase().contains('/openai')) {
      return Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/openai/chat/completions',
      );
    }
    return Uri.parse('$roh/chat/completions');
  }

  /// Liest einen kurzen, bereinigten Fehlerhinweis aus JSON-Fehlerantworten.
  static String _fehlerHinweis(String body, String token) {
    try {
      final decoded = jsonDecode(body);
      Map<String, dynamic>? errMap;
      if (decoded is List && decoded.isNotEmpty && decoded.first is Map) {
        final first = decoded.first as Map;
        if (first['error'] is Map) {
          errMap = (first['error'] as Map).cast<String, dynamic>();
        }
      } else if (decoded is Map && decoded['error'] is Map) {
        errMap = (decoded['error'] as Map).cast<String, dynamic>();
      }
      var msg = (errMap?['message'] as String?)?.trim() ?? '';
      if (msg.isEmpty) return '';
      if (token.trim().isNotEmpty) {
        msg = msg.replaceAll(token.trim(), '***');
      }
      msg = msg.replaceAll(RegExp(r'\s+'), ' ');
      return msg.length > 140 ? '${msg.substring(0, 139)}…' : msg;
    } catch (_) {
      return '';
    }
  }

  /// Der Inhalt der ersten Antwort (oder null).
  static String? _leseText(String body) {
    final daten = jsonDecode(body) as Map<String, dynamic>;
    final wahl = (daten['choices'] as List?)?.first as Map<String, dynamic>?;
    return (wahl?['message'] as Map<String, dynamic>?)?['content'] as String?;
  }

  /// #116 (Teil 1): EIN echter Verbindungstest gegen den konfigurierten
  /// Dienst — mit minimaler Anfrage, ehrlicher Rueckmeldung (Statuscode,
  /// Timeout). Liefert das Ergebnis als [Verbindungstest]; es geht NICHTS
  /// aus dem Spielstand mit ausser einem kurzen „ping".
  Future<Verbindungstest> pruefeVerbindung() async {
    if (baseUrl.trim().isEmpty) {
      return const Verbindungstest(
        ok: false,
        meldung: 'Keine Base-URL eingetragen.',
      );
    }
    if (token.trim().isEmpty) {
      return const Verbindungstest(
        ok: false,
        meldung: 'Kein Token eingetragen.',
      );
    }
    final problem = urlProblem(baseUrl);
    if (problem != null) {
      return Verbindungstest(ok: false, meldung: 'URL abgelehnt: $problem');
    }
    final t = transport;
    if (t == null) {
      return const Verbindungstest(
        ok: false,
        meldung: 'Kein Transport verfügbar — der Test kann nicht senden.',
      );
    }
    final uhr = Stopwatch()..start();
    try {
      final antwort = await t.postJson(
        uri: _endpunkt,
        token: token,
        body: jsonEncode({
          'model': modell,
          'messages': [
            {'role': 'user', 'content': 'ping'},
          ],
          'max_tokens': 1,
        }),
        timeout: zeitlimit,
      );
      uhr.stop();
      if (antwort.statusCode == 200) {
        return Verbindungstest(
          ok: true,
          meldung: 'Dienst antwortete mit Status 200 '
              '(${uhr.elapsedMilliseconds} ms).',
          statusCode: antwort.statusCode,
        );
      }
      final grund = _fehlerHinweis(antwort.body, token);
      return Verbindungstest(
        ok: false,
        meldung: 'Dienst antwortete mit Status ${antwort.statusCode} '
            '(${uhr.elapsedMilliseconds} ms)'
            '${grund.isEmpty ? "." : ": $grund"}',
        statusCode: antwort.statusCode,
      );
    } catch (e) {
      uhr.stop();
      final zeit = e.runtimeType.toString().contains('Timeout')
          ? ' Zeitlimit ${zeitlimit.inSeconds}s ueberschritten.'
          : '';
      return Verbindungstest(
        ok: false,
        meldung: 'Nicht erreichbar (${e.runtimeType}).$zeit',
      );
    }
  }
}

/// #116 (Teil 1): Das ehrliche Ergebnis eines Verbindungstests.
class Verbindungstest {
  /// true nur, wenn der Dienst mit Status 200 geantwortet hat.
  final bool ok;

  /// Was der Test zurueckmeldet — Statuscode, Dauer oder den Fehlergrund.
  final String meldung;

  /// Der HTTP-Statuscode, falls einer vorliegt.
  final int? statusCode;

  const Verbindungstest({
    required this.ok,
    required this.meldung,
    this.statusCode,
  });
}

String _eur(double v) => formatGeld(v);

String _anteil(double teil, double ganzes) =>
    ganzes <= 0 ? '0' : (teil / ganzes * 100).toStringAsFixed(0);
