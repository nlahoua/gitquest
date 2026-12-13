// Unit-Test fuer den Auto-Takt (#Takt). REINES Dart — der Takt-Kern haengt
// nicht an Flutter und wird hier ohne Widget-Host geprueft.
//
// `flutter test` ist im Container defekt (WebSocket-502); dieser Test laeuft
// daher (wie die uebrigen Kern-Tests) auch als Dokumentation der Zusage.
// Die eigentliche, ausfuehrbare Absicherung liegt in
// `tool/dynamik_guard_check.dart` (headless per `dart run`).
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/takt.dart';

void main() {
  group('Takt — Tempo', () {
    test('Tempo-Stufen: Pause ist keine Geschwindigkeit', () {
      expect(taktTempoMitId('pause').istPause, isTrue);
      expect(taktTempoMitId('pause').sekundenProTag, 0);
    });

    test('langsamste spielbare Stufe ist 10 s/Tag', () {
      // "Langsamste" heisst: die GROESSTE Dauer je Spieltag. Die Tempo-Liste
      // deckt 10 s/Tag bis 0,15 s/Tag ab; die langsamste spielbare Stufe ist
      // deshalb 10 s/Tag — 1 Tag/s (Id 'schnell') ist eine MITTLERE Stufe.
      final spielbar = taktTempi
          .where((t) => !t.istPause)
          .map((t) => t.sekundenProTag)
          .toList();
      expect(spielbar.reduce((a, b) => a > b ? a : b), 10.0);
      expect(taktTempoMitId('langsam').sekundenProTag, 10.0);
      expect(taktTempoMitId('schnell').sekundenProTag, 1.0);
    });

    test('unbekannte Id faellt auf Pause zurueck', () {
      expect(taktTempoMitId('nix').id, 'pause');
      expect(taktTempoMitId(null).id, 'pause');
    });
  });

  group('Takt — Faelligkeit', () {
    test('genau ein Tag nach dem Intervall', () {
      final t = Takt(tempo: taktTempoMitId('schnell'))..start();
      expect(t.tageFaellig(999), 0);
      expect(t.tageFaellig(1), 1);
    });

    test('Rest bleibt erhalten (kein Verlust, kein Drift)', () {
      final t = Takt(tempo: taktTempoMitId('schnell'))..start();
      expect(t.tageFaellig(1500), 1);
      expect(t.seitLetztemTagMs, 500);
      expect(t.restBisNaechstemTag, const Duration(milliseconds: 500));
      var summe = 0;
      for (var i = 0; i < 10; i++) {
        summe += t.tageFaellig(1000);
      }
      expect(summe, 10);
    });

    test('mehrere Tage in einem Schub', () {
      final t = Takt(tempo: taktTempoMitId('schnell'))..start();
      expect(t.tageFaellig(3200), 3);
    });

    test('pausiert => keine Faelligkeit', () {
      final t = Takt(tempo: taktTempoMitId('schnell'));
      expect(t.tageFaellig(100000), 0);
    });

    test('absoluter Zeitstempel', () {
      final t = Takt(tempo: taktTempoMitId('schnell'))..start();
      expect(t.tageFaelligSeit(1000, 3500), 2);
    });
  });

  group('Takt — Pause/Weiter', () {
    test('Spieler pausiert und setzt fort', () {
      final t = Takt(tempo: taktTempoMitId('schnell'))..start();
      expect(t.laeuft, isTrue);
      t.pause();
      expect(t.laeuft, isFalse);
      expect(t.tageFaellig(100000), 0);
      t.weiter();
      expect(t.laeuft, isTrue);
    });

    test('Tempo-Wechsel startet nicht von selbst', () {
      final t = Takt(tempo: taktTempoMitId('pause'))
        ..setzeTempo(taktTempoMitId('schnell'));
      expect(t.laeuft, isFalse);
    });

    test('Tempo Pause haelt einen laufenden Takt an', () {
      final t = Takt(tempo: taktTempoMitId('schnell'))..start();
      t.setzeTempo(taktTempoMitId('pause'));
      expect(t.laeuft, isFalse);
    });
  });

  group('Takt — Auto-Pause bei Ereignis (festes Verhalten)', () {
    test('Ereignis haelt den Takt automatisch an', () {
      final t = Takt(tempo: taktTempoMitId('schnell'))..start();
      t.pauseAuto('Offene Entscheidung');
      expect(t.laeuft, isFalse);
      expect(t.autoPausiert, isTrue);
      expect(t.autoPauseGrund, isNotNull);
      expect(t.tageFaellig(100000), 0);
    });

    test('Weiter uebergeht eine aktive Auto-Pause nicht', () {
      final t = Takt(tempo: taktTempoMitId('schnell'))..start();
      t.pauseAuto('Ereignis');
      t.weiter();
      expect(t.laeuft, isFalse);
    });

    test('erst die Reaktion loest die Auto-Pause', () {
      final t = Takt(tempo: taktTempoMitId('schnell'))..start();
      t.pauseAuto('Ereignis');
      t.ereignisErledigt();
      expect(t.autoPausiert, isFalse);
      expect(t.autoPauseGrund, isNull);
      t.weiter();
      expect(t.laeuft, isTrue);
      expect(t.tageFaellig(1000), 1);
    });
  });

  group('Takt — weiterNachEreignis (Auswahl getroffen)', () {
    test('(a) lief vorher -> laeuft nach der Wahl automatisch weiter', () {
      final t = Takt(tempo: taktTempoMitId('schnell'))..start();
      t.pauseAuto('Offene Entscheidung: Bug oder Aussitzen?');
      expect(t.laeuft, isFalse);
      expect(t.liefVorAutoPause, isTrue);
      t.weiterNachEreignis();
      expect(t.laeuft, isTrue);
      expect(t.autoPausiert, isFalse);
      expect(t.tageFaellig(1000), 1);
    });

    test('(b) manuell pausiert -> bleibt nach der Wahl aus', () {
      final t = Takt(tempo: taktTempoMitId('schnell'));
      t.pauseAuto('Ereignis: Merge-Konflikt');
      expect(t.liefVorAutoPause, isFalse);
      t.weiterNachEreignis();
      expect(t.laeuft, isFalse);
    });

    test('(c) Tempo Pause -> bleibt aus, kein Auto-Start', () {
      final t = Takt(tempo: taktTempoMitId('schnell'))..start();
      t.pauseAuto('Ereignis');
      t.setzeTempo(taktTempoMitId('pause'));
      t.weiterNachEreignis();
      expect(t.laeuft, isFalse);
    });

    test('Ereignis-Dialog: bestaetigt waehrend laufendem Takt -> laeuft danach',
        () {
      // Ablauf wie im Widget: Huerde pausiert -> "Verstanden" ->
      // ereignisErledigt() + weiterNachEreignis().
      final t = Takt(tempo: taktTempoMitId('schnell'))..start();
      t.pauseAuto('Ereignis: Vage Anforderung');
      expect(t.laeuft, isFalse);
      t.ereignisErledigt();
      t.weiterNachEreignis();
      expect(t.laeuft, isTrue);
      expect(t.autoPausiert, isFalse);
      expect(t.autoPauseGrund, isNull);
      expect(t.tageFaellig(1000), 1);
      // Kein Ping-Pong: erneutes Pruefen pausiert nicht wieder. Erneutes
      // öffnen eines Dialogs wuerde erst wieder `pauseAuto` rufen.
      expect(t.autoPausiert, isFalse);
    });

    test(
        'Ereignis-Dialog: bestaetigt bei manuell pausiertem Takt -> bleibt aus',
        () {
      final t = Takt(tempo: taktTempoMitId('schnell'));
      t.pauseAuto('Ereignis: Vage Anforderung');
      t.ereignisErledigt();
      t.weiterNachEreignis();
      expect(t.laeuft, isFalse);
    });
  });
}
