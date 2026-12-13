// GP-RET-01: Die Firma UEBERLEBT das Projekt.
//
// Ein Projekt endet mit dem Release — die Firma nicht. Was bleibt, ist
// das, was über das einzelne Projekt hinaus trägt:
//
//   * REPUTATION — der Ruf öffnet die Tür zum nächsten Kunden. Ein
//     guter Ruf bringt bessere Folgeaufträge, ein schlechter kaum welche.
//   * KAPITAL    — das Polster entscheidet, ob die Firma das nächste
//     Projekt ohne Insolvenzrisiko beginnen kann.
//   * KOMPETENZ  — abgeschlossene Projekte zählen. Wer schon geliefert
//     hat, bekommt größere Aufträge.
//   * BÜRO      — Upgrades (Rollen, Ausstattung) bleiben bestehen.
//
// Dieses Modul leitet aus dem ENDZUSTAND eines Projekts ab, was der
// nächste Auftrag wäre. Es ist bewusst Flutter-frei und deterministisch
// (SIM-01): aus denselben Zahlen folgt derselbe Folgeauftrag.

import 'economy.dart';

/// Die Stufe des Büro-Ausbaus — was die Firma bleibend erworben hat.
enum BueroStufe {
  garage('Garage', 0),
  buero('Büro', 1),
  etage('Etage', 2),
  campus('Campus', 3);

  const BueroStufe(this.bezeichnung, this.rang);
  final String bezeichnung;
  final int rang;
}

/// Der naechste Auftrag, den die Firma annehmen kann.
class Folgeauftrag {
  /// Der vorgeschlagene Projektumfang (Punkte).
  final int umfangPunkte;

  /// Das vorgeschlagene Startkapital fürs nächste Projekt.
  final double startKapital;

  /// Die vorgeschlagene Projektperiode in Tagen.
  final int tage;

  /// Wie viele Rollen das Team umfasst (bleibende Kompetenz).
  final int teamGroesse;

  /// Die Büro-Stufe, die die Firma hält.
  final BueroStufe buero;

  /// Ein Satz, der den Auftrag erklärt — warum gerade so.
  final String begruendung;

  const Folgeauftrag({
    required this.umfangPunkte,
    required this.startKapital,
    required this.tage,
    required this.teamGroesse,
    required this.buero,
    required this.begruendung,
  });
}

/// Leitet aus dem Endzustand eines Projekts den Folgeauftrag ab.
class Firmenfortsetzung {
  final EngineState stand;
  final int abgeschlosseneProjekte;
  final BueroStufe buero;

  const Firmenfortsetzung({
    required this.stand,
    this.abgeschlosseneProjekte = 1,
    this.buero = BueroStufe.garage,
  });

  /// Hat die Firma den Ruf, um überhaupt weiterzumachen?
  ///
  /// Unter 40 Reputation bekommt sie keinen Folgeauftrag — sie muss erst
  /// wieder Vertrauen aufbauen. Das ist die Konsequenz eines schlechten
  /// Projekts: die Firma stirbt nicht, aber sie bekommt keine Arbeit.
  bool get hatFolgeauftrag => stand.reputation >= 40;

  /// Die Büro-Stufe, die aus Ruf, Kapital und Projekten folgt.
  BueroStufe get erreichteBueroStufe {
    if (stand.reputation >= 85 && stand.capital >= 60000) {
      return BueroStufe.campus;
    }
    if (stand.reputation >= 70 && stand.capital >= 35000) {
      return BueroStufe.etage;
    }
    if (stand.reputation >= 55 && stand.capital >= 15000) {
      return BueroStufe.buero;
    }
    return BueroStufe.garage;
  }

  /// Die Teamgroesse, die die Firma halten kann — aus Kapital und Ruf.
  int get teamGroesse {
    final basis = 2 + abgeschlosseneProjekte;
    final rufBonus = stand.reputation >= 70 ? 1 : 0;
    return (basis + rufBonus).clamp(1, 12);
  }

  /// Der naechste Auftrag. Null, wenn der Ruf zu schlecht ist.
  Folgeauftrag? naechsterAuftrag() {
    if (!hatFolgeauftrag) return null;

    // Der Umfang wächst mit der Erfahrung und dem Ruf: wer geliefert hat,
    // bekommt mehr zugetraut.
    final umfang =
        (24 + abgeschlosseneProjekte * 8 + (stand.reputation / 100 * 16))
            .round();

    // Das Startkapital ist das, was die Firma mitnimmt — plus ein kleiner
    // Auftragsvorschuss, der am Ruf hängt.
    final vorschuss = 2000 * (stand.reputation / 100);
    final startKapital =
        (stand.capital + vorschuss).clamp(5000, 500000).toDouble();

    // Ein größerer Auftrag braucht mehr Zeit.
    final tage = (90 + abgeschlosseneProjekte * 10).clamp(90, 240);

    final buero = erreichteBueroStufe;
    final begruendung = switch (buero) {
      BueroStufe.campus => 'Der Campus steht. Große Aufträge kommen '
          'jetzt von selbst — mit einem Ruf von '
          '${stand.reputation.toStringAsFixed(0)}.',
      BueroStufe.etage => 'Eine Etage, ein eingespieltes Team. '
          'Der Ruf (${stand.reputation.toStringAsFixed(0)}) öffnet '
          'Aufträge über dem Einstiegsniveau.',
      BueroStufe.buero => 'Ein echtes Büro. Die Firma ist über das erste '
          'Projekt hinaus gewachsen und nimmt größere Aufträge an.',
      BueroStufe.garage => 'Solide Basis. Der nächste Auftrag wartet — '
          'im eigenen Tempo.',
    };

    return Folgeauftrag(
      umfangPunkte: umfang,
      startKapital: startKapital,
      tage: tage,
      teamGroesse: teamGroesse,
      buero: buero,
      begruendung: begruendung,
    );
  }

  /// Ein Kurztext fuer den Abschluss-Screen: was die Firma mitnimmt.
  String uebergabeText() {
    final a = naechsterAuftrag();
    if (a == null) {
      return 'Die Firma überlebt, bekommt aber erst wieder Aufträge, '
          'wenn der Ruf über 40 steigt (aktuell '
          '${stand.reputation.toStringAsFixed(0)}).';
    }
    return 'Die Firma macht weiter: ${a.buero.bezeichnung}, '
        '${a.teamGroesse} Rollen, nächster Auftrag ${a.umfangPunkte} Punkte '
        'über ${a.tage} Tage.';
  }
}
