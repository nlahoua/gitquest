import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/akademie.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/investitionen.dart';
import 'package:gitquest/core/situationen.dart';

void main() {
  group('SP-04: Weiterbildung als Spielentscheidung - SituationsKatalog', () {
    test('SituationsKatalog enthält Schulungstag-Situation und Folgekette', () {
      final situationen = SituationsKatalog.alle();
      final schulung = situationen.firstWhere(
        (s) => s.thema == 'Weiterbildung' && s.titel.contains('Schulungstag'),
      );

      expect(schulung.optionen.length, equals(3));
      expect(schulung.hatFolge, isTrue);
      expect(schulung.folgeNachTagen, equals(10));

      final schnell = schulung.optionen[0];
      final mitte = schulung.optionen[1];
      final gruendlich = schulung.optionen[2];

      expect(schnell.titel, contains('absagen'));
      expect(mitte.titel.isNotEmpty, isTrue);
      expect(gruendlich.titel, contains('Schulungstag'));

      // Ehrlicher Handel: Jede Option verlangt eine Abwägung
      expect(schnell.wirkung.qualitaet, lessThan(0));
      expect(gruendlich.wirkung.qualitaet, greaterThan(0));
      expect(gruendlich.wirkung.kapital, lessThan(0));

      // Folge-Situation prüfen
      final folge = SituationsKatalog.folgeFuer(schulung.id, gruendlich.id);
      expect(folge, isNotNull);
      expect(folge!.istFolge, isTrue);
      expect(folge.titel, contains('Akademie-Wissen'));
      expect(folge.thema, equals('Weiterbildung'));
    });

    test('Ketten-Invariante anzahlKetten * 3 >= anzahl bleibt erfüllt', () {
      expect(
        SituationsKatalog.anzahlKetten * 3,
        greaterThanOrEqualTo(SituationsKatalog.anzahl),
      );
    });
  });

  group('SP-04: Weiterbildung als Investitionszug', () {
    test(
        'Investition Weiterbildung bucht Qualität und Reputation in EconomyEngine',
        () {
      final engine = EconomyEngine(const Balancing(), 10000, 90);
      final qVorher = engine.s.quality;
      final rVorher = engine.s.reputation;

      final inv = InvestitionsKatalog.weiterbildung(3);
      expect(inv.art, equals(InvestitionsArt.weiterbildung));
      expect(inv.kosten, equals(1800));

      final gebucht = engine.investiere(inv, investieren: true);
      expect(gebucht, isTrue);

      expect(engine.s.quality - qVorher, closeTo(inv.wirkung.qualitaet, 0.01));
      expect(
          engine.s.reputation - rVorher, closeTo(inv.wirkung.reputation, 0.01));
      expect(engine.beantworteteEntscheidungen.contains(inv.id), isTrue);
    });
  });

  group('SP-04: Verknüpfung mit LernpfadFortschritt und AkademieAbzeichen', () {
    test(
        'LernpfadFortschritt verfolgt Weiterbildungsentscheidungen und schaltet Abzeichen frei',
        () {
      var f = const LernpfadFortschritt();
      expect(f.weiterbildungsEntscheidungen, equals(0));

      final abzeichen = AkademieAbzeichenKatalog.alle.firstWhere(
        (a) => a.id == 'weiterbildungs-entscheider',
      );
      expect(abzeichen.istFreigeschaltet(f), isFalse);

      f = f.mitWeiterbildungsEntscheidung();
      expect(f.weiterbildungsEntscheidungen, equals(1));
      expect(abzeichen.istFreigeschaltet(f), isTrue);

      // JSON Roundtrip
      final json = f.toJson();
      expect(json['weiterbildungsEntscheidungen'], equals(1));
      final wiederhergestellt = LernpfadFortschritt.fromJson(json);
      expect(wiederhergestellt.weiterbildungsEntscheidungen, equals(1));
      expect(abzeichen.istFreigeschaltet(wiederhergestellt), isTrue);
    });
  });
}
