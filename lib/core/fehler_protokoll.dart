// ARC-04: Lokaler Ringpuffer für technische Fehler und Abstürze.
//
// Erfasst die letzten 50 Ausnahmen im Speicher, damit Tester und Nutzer
// bei unerwarteten Problemen über die Über-Seite ein strukturiertes Protokoll
// in die Zwischenablage kopieren können, ohne dass Telemetrie-Dienste nötig sind.

class FehlerEintrag {
  final DateTime zeitpunkt;
  final String nachricht;
  final String? stackTrace;
  final String? kontext;

  const FehlerEintrag({
    required this.zeitpunkt,
    required this.nachricht,
    this.stackTrace,
    this.kontext,
  });

  @override
  String toString() {
    final buffer = StringBuffer();
    buffer.writeln(
        '[${zeitpunkt.toIso8601String()}] ${kontext != null ? "($kontext) " : ""}$nachricht');
    if (stackTrace != null && stackTrace!.isNotEmpty) {
      buffer.writeln('Stack: $stackTrace');
    }
    return buffer.toString();
  }
}

class FehlerProtokoll {
  static const int maxEintraege = 50;
  final List<FehlerEintrag> _puffer = [];

  List<FehlerEintrag> get eintraege => List.unmodifiable(_puffer);

  int get anzahl => _puffer.length;

  bool get istLeer => _puffer.isEmpty;

  void erfasse(
    Object fehler, [
    StackTrace? stack,
    String? kontext,
  ]) {
    final eintrag = FehlerEintrag(
      zeitpunkt: DateTime.now(),
      nachricht: fehler.toString(),
      stackTrace: stack?.toString(),
      kontext: kontext,
    );
    if (_puffer.length >= maxEintraege) {
      _puffer.removeAt(0);
    }
    _puffer.add(eintrag);
  }

  String alsText() {
    if (_puffer.isEmpty) {
      return 'Keine erfassten Fehler vorhanden.';
    }
    final sb = StringBuffer();
    sb.writeln(
        '=== Commit & Co. Fehlerprotokoll (${_puffer.length} Einträge) ===');
    for (var i = 0; i < _puffer.length; i++) {
      sb.writeln('--- #${i + 1} ---');
      sb.write(_puffer[i].toString());
    }
    return sb.toString();
  }

  void leeren() {
    _puffer.clear();
  }
}

/// Globale Instanz des Fehlerprotokolls für die App.
final fehlerProtokoll = FehlerProtokoll();
