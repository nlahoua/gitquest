// TeamWahlKarte — die UI der Teamwahl (TW-01).
//
// WARUM ES DIESE DATEI GIBT
//   Das Modell in lib/core/teamwahl.dart rechnet die WAHRHEIT einer
//   Besetzung aus: Tagessatz, Leistung, EUR je Punkt, Warnungen. Diese
//   Datei macht sie SICHTBAR und AENDERBAR — pro Rolle ein +/--Knopf,
//   drei One-Tap-Vorlagen, ein Live-Kopf.
//
//   Sie rechnet NICHTS selbst (SIM-02): alle Kennzahlen kommen aus
//   [TeamBesetzung], alle Warnungen aus [Teamwahl.pruefeMitArt]. Damit
//   gibt es keine zweite Wahrheit, die von der Engine abweichen koennte.
//
//   Es gibt KEIN Verbot, nur Warnungen. Das ist die Haltung des Modells:
//   die Wahl bleibt beim Spieler, die Folgen traegt er im Verlauf.
//
// Determinismus (SIM-01): reine Anzeige fester Katalogdaten, kein Zufall.

import 'package:flutter/material.dart';
import '../core/ki.dart';
import '../core/projektart.dart';
import '../core/team.dart';
import '../core/teamwahl.dart';
import '../core/vertrag.dart';
import '../ui/format.dart';
import 'marke.dart';
import '../ui/komponenten/komponenten.dart';
import '../ui/tokens/tokens.dart';

/// Macht eine [TeamBesetzung] bearbeitbar.
///
/// Der Aufrufer haelt die Besetzung (State) und bekommt jede Aenderung
/// ueber [onWahlGeaendert] zurueck — die Karte ist bewusst zustandslos
/// bis auf die Anzeige.
class TeamWahlKarte extends StatelessWidget {
  /// Die aktuelle Besetzung.
  final TeamBesetzung besetzung;

  /// Die Projektart — bestimmt Eignung (Warnungen) und das Rollenangebot.
  final Projektart art;

  /// Wird mit jeder geaenderten Besetzung gerufen. Der Aufrufer bucht.
  final void Function(TeamBesetzung) onWahlGeaendert;

  /// Die geplante Projektzeit — fuer die Vorlagen (Verweildauer).
  final int projektTage;

  const TeamWahlKarte({
    super.key,
    required this.besetzung,
    required this.art,
    required this.onWahlGeaendert,
    required this.projektTage,
  });

  /// Alle Rollen, die zu dieser Projektart passen — in Katalog-Reihenfolge.
  ///
  /// [RollenKatalog.passtZu] laesst Rollen ohne Fachbindung ueberall zu und
  /// Spezialisten nur in ihrer Domaene. So steht kein unpassender
  /// Spezialist zur Wahl, ohne dass die Regel hier neu formuliert wird.
  List<Rolle> get _rollen =>
      RollenKatalog.alle.where((r) => RollenKatalog.passtZu(r, art)).toList();

  @override
  Widget build(BuildContext context) {
    final check = Teamwahl.pruefeMitArt(besetzung, art);
    return Container(
      key: const Key('teamwahl'),
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: BoxDecoration(
        color: Marke.kartenFlaeche,
        borderRadius: BorderRadius.circular(Radien.mittel),
        border: Border.all(color: Farben.aktionsSockel),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _kopf(check),
          const SizedBox(height: 10),
          _vorlagen(),
          const SizedBox(height: Abstaende.m),
          // Die DRITTE ACHSE: die KI (KI-01). Sie steht bewusst VOR den
          // Rollen — der Nutzer waehlt erst die Ausrichtung, dann die Zahl
          // der Koepfe, die die KI tragen sollen.
          _kiAchse(),
          const SizedBox(height: Abstaende.m),
          for (final r in _rollen) ...[
            _rollenZeile(r),
            const SizedBox(height: 6),
          ],
          if (check.warnungen.isNotEmpty) ...[
            const SizedBox(height: 6),
            _warnungen(check),
          ],
        ],
      ),
    );
  }

  /// Der Live-Kopf: die vier Zahlen, die sich mit jeder Wahl aendern.
  Widget _kopf(TeamCheck check) {
    final b = check.besetzung;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Marke.hintergrund,
        borderRadius: BorderRadius.circular(Radien.klein),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.groups, color: Colors.amber, size: 16),
              const SizedBox(width: 6),
              // Flexibel: im schmalen Dialog kann der Titel nicht die ganze
              // Breite fordern — sonst laeuft der Kopfzeilen-Row ueber.
              const Expanded(
                child: Text(
                  'Eure Aufstellung',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: typoLabel,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: Abstaende.s),
              Text(
                '${b.koepfe} Köpfe',
                style:
                    const TextStyle(color: Colors.white70, fontSize: typoMikro),
              ),
            ],
          ),
          const SizedBox(height: Abstaende.s),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _kennzahl(
                  '${_eur(b.tagessatz)} €/Tag', 'Tagessatz', Farben.akzent),
              _kennzahl('${_zahl(b.leistungProTag)} P/Tag', 'Leistung',
                  Farben.erfolgText),
              // Die KERNZAHL: der Praktikant ist je Stunde billig und je
              // PUNKT teuer — hier wird die Falle sichtbar.
              _kennzahl(
                b.euroProPunkt.isFinite ? '${_eur(b.euroProPunkt)} €/P' : '—',
                '€ je Punkt',
                Farben.auszeichnung,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            b.urteil(),
            style: const TextStyle(color: Colors.white54, fontSize: typoMikro),
          ),
        ],
      ),
    );
  }

  /// Die KI-Achse: kein Abo / Verstaerker / Ersatz plus Stufe 1..3.
  ///
  /// Sie ist die DRITTE Achse neben Projektart und Rollen. Die Auswirkung
  /// steht direkt darunter in EUR/Tag und P/Tag — so wird der Trade-off
  /// (sicher/teuer gegen billig/fragil) sichtbar, bevor man sich bindet.
  /// Die UI RECHNET NICHTS selbst: alle Zahlen kommen aus [KiLeistung].
  Widget _kiAchse() {
    final gewaehlt = besetzung.ki;
    final ausrichtung = gewaehlt?.ausrichtung;
    final stufe = gewaehlt?.stufeBegrenzt ?? 0;

    // Die Wirkung der AKTUELLEN Lage — mit der echten Projektart, nicht der
    // abgeleiteten, weil die UI die Art kennt.
    final leistung = ausrichtung == null
        ? 0.0
        : KiLeistung.leistungProTag(
            ausrichtung: ausrichtung,
            stufe: stufe,
            rollen: besetzung.rollen,
            art: art,
          );
    final kosten =
        ausrichtung == null ? 0.0 : KiLeistung.tageskosten(art, stufe);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Marke.hintergrund,
        borderRadius: BorderRadius.circular(Radien.klein),
        border: Border(
          left: BorderSide(
            color: gewaehlt != null ? Marke.blau : Marke.rahmenKarte,
            width: 3,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.memory, color: Marke.blau, size: 15),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'KI — dritte Achse',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: typoBestandFliess,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                gewaehlt == null
                    ? 'kein Abo'
                    : '${gewaehlt.ausrichtung.bezeichnung} · Stufe $stufe',
                style: const TextStyle(
                    color: Colors.white54, fontSize: typoMetaFein),
              ),
            ],
          ),
          const SizedBox(height: 3),
          const Text(
            'Die KI arbeitet mit dem Team. Verstärker wirkt nur mit '
            'prüfender Kraft; Ersatz ist billig, aber ungeprüft teuer.',
            style: TextStyle(color: Colors.white38, fontSize: typoMikro),
          ),
          const SizedBox(height: 6),
          // Auswahl: kein Abo / Verstaerker / Ersatz.
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _kiChip('kein', 'Kein Abo', gewaehlt == null,
                  () => onWahlGeaendert(besetzung.mitKi(null))),
              _kiChip(
                  'verstaerker',
                  'Verstärker',
                  ausrichtung == KiAusrichtung.verstaerker,
                  () => _setzeKi(KiAusrichtung.verstaerker)),
              _kiChip('ersatz', 'Ersatz', ausrichtung == KiAusrichtung.ersatz,
                  () => _setzeKi(KiAusrichtung.ersatz)),
            ],
          ),
          // Stufenwahl nur, wenn ein Abo laeuft.
          if (ausrichtung != null) ...[
            const SizedBox(height: Abstaende.s),
            Wrap(
              spacing: 6,
              children: [
                for (var s = 1; s <= 3; s++)
                  _kiChip(
                      'stufe-$s',
                      'Stufe $s',
                      stufe == s,
                      () => onWahlGeaendert(
                          besetzung.mitKi(KiAbo(ausrichtung, s))),
                      klein: true),
              ],
            ),
            const SizedBox(height: Abstaende.s),
            // Die Auswirkung in den zwei Waehrungen des Spiels.
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _kennzahl(
                    '+${_zahl(leistung)} P/Tag', 'KI-Leistung', Marke.gruen),
                _kennzahl('${_eur(kosten)} €/Tag', 'KI-Kosten', Marke.hinweis),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              KiLeistung.urteil(
                ausrichtung: ausrichtung,
                stufe: stufe,
                rollen: besetzung.rollen,
              ),
              style:
                  const TextStyle(color: Colors.white54, fontSize: typoMikro),
            ),
          ],
        ],
      ),
    );
  }

  /// Setzt die Ausrichtung und behaelt die bereits gewaehlte Stufe (bzw.
  /// Stufe 1 als Standard) — so springt die Stufe beim Wechsel nicht.
  void _setzeKi(KiAusrichtung ausrichtung) {
    final s = besetzung.ki?.stufeBegrenzt ?? 1;
    final sicher = s <= 0 ? 1 : s;
    onWahlGeaendert(besetzung.mitKi(KiAbo(ausrichtung, sicher)));
  }

  /// Ein waehlbarer KI-Chip. [klein] fuer die Stufenzeile.
  ///
  /// Welle 5 (Kit-Migration, AAA-VIS-08): Zustand als Rollenfarbe —
  /// Akzentblau wenn gewaehlt, sonst der gedaempfte Bestandston. Der Key
  /// bleibt am [SpielChip], damit teamwahl_ui_test den Chip weiter findet.
  Widget _kiChip(String keyTeil, String text, bool aktiv, VoidCallback onTap,
          {bool klein = false}) =>
      SpielChip(
        key: Key('teamwahl-ki-$keyTeil'),
        beschriftung: text,
        farbe: aktiv ? Marke.blau : Colors.white70,
        onTap: onTap,
      );

  /// Die drei One-Tap-Vorlagen. Sie setzen die ganze Besetzung — abwandeln
  /// darf man danach frei. Die Vorlagen kommen aus [Teamwahl.vorlage], es
  /// gibt also keine zweite Besetzungslogik in der UI.
  Widget _vorlagen() => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          _vorlageChip(Teamstrategie.stabil),
          _vorlageChip(Teamstrategie.realistisch),
          _vorlageChip(Teamstrategie.billig),
        ],
      );

  // Welle 5 (Kit-Migration, AAA-VIS-08): Vorlagen-Chip als [SpielChip] —
  // fuehrendes Funken-Icon plus Beschriftung, genau die Chip-Rolle.
  Widget _vorlageChip(Teamstrategie s) => SpielChip(
        key: Key('teamwahl-vorlage-${s.name}'),
        beschriftung: s.bezeichnung,
        icon: Icons.auto_awesome,
        farbe: Colors.amber,
        onTap: () => onWahlGeaendert(TeamBesetzung(
          wahl: Teamwahl.vorlage(s, art, projektTage),
          projektTage: projektTage,
        )),
      );

  /// Eine Rollenzeile: ehrliche Kennzahlen plus --/Anzahl/+.
  Widget _rollenZeile(Rolle r) {
    final wahl = besetzung.wahl.where((w) => w.rolle.id == r.id).toList();
    final anzahl = wahl.isEmpty ? 0 : wahl.first.anzahl;
    final einarbeitung = Teamkatalog.einarbeitungFuer(r);
    final gewaehlt = anzahl > 0;

    return Container(
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: Marke.hintergrund,
        borderRadius: BorderRadius.circular(Radien.klein),
        border: Border(
          left: BorderSide(
            color: gewaehlt ? Colors.amber : Marke.rahmenKarte,
            width: 3,
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // UI-05: Die groesseren Schriften koennen die Titelzeile
                // breiter machen als die Karte. Sie bleibt EINE Zeile (kein
                // Umbruch, der die Karte hoeher macht) — der Titel darf
                // dafuer kuerzen (ellipsis). So aendert die Schriftanhebung
                // die Zeilen-HOEHE nicht und die Karte bleibt so kompakt wie
                // zuvor.
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        r.bezeichnung,
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: typoBestandFliess,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (r.istSpezialist)
                      Flexible(
                        child: Container(
                          margin: const EdgeInsets.only(left: 4),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(
                            color:
                                const Color(0xFFE85D75).withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(3),
                          ),
                          child: const Text(
                            'Spezialist',
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                            style: TextStyle(
                                color: Color(0xFFE85D75),
                                fontSize: typoMetaFein),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: Abstaende.xs),
                // Die WAHRHEIT je Zeile: Satz, Leistung, Fehler, Einarbeitung.
                // Mehrzeilig und umbruchfaehig — im schmalen Dialog darf die
                // Zeile nicht seitlich aus der Karte laufen.
                Text(
                  '${_eur(r.stundensatz)} €/h · '
                  '${_zahl(r.punkteProTag)} P/Tag · '
                  '${(r.fehlerAnteil * 100).toStringAsFixed(1)}% Fehler · '
                  '${einarbeitung.tage} T Einarbeitung',
                  softWrap: true,
                  style: const TextStyle(
                      color: Colors.white54, fontSize: typoMikro),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          _zaehlerKnopf(
            key: Key('teamwahl-minus-${r.id}'),
            icon: Icons.remove,
            aktiv: anzahl > 0,
            onTap: () => _setze(r, anzahl - 1),
          ),
          SizedBox(
            width: 26,
            child: Center(
              child: Text(
                '$anzahl',
                style: TextStyle(
                  color: gewaehlt ? Colors.white : Colors.white38,
                  fontSize: typoLabel,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          _zaehlerKnopf(
            key: Key('teamwahl-plus-${r.id}'),
            icon: Icons.add,
            aktiv: true,
            onTap: () => _setze(r, anzahl + 1),
          ),
        ],
      ),
    );
  }

  Widget _zaehlerKnopf({
    required Key key,
    required IconData icon,
    required bool aktiv,
    required VoidCallback onTap,
  }) =>
      InkWell(
        key: key,
        onTap: aktiv ? onTap : null,
        borderRadius: BorderRadius.circular(Radien.klein_),
        child: Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: Marke.kartenFlaeche,
            borderRadius: BorderRadius.circular(Radien.klein_),
            border: Border.all(
              color: aktiv ? const Color(0xFF3A4150) : const Color(0xFF232833),
            ),
          ),
          child: Icon(
            icon,
            size: 15,
            color: aktiv ? Colors.white70 : Colors.white24,
          ),
        ),
      );

  /// Setzt die Anzahl einer Rolle. Eine auf 0 gesetzte Rolle bleibt in der
  /// Liste (als 0), damit die Zeile nicht springt — [TeamBesetzung.rollen]
  /// zaehlt Null-Wahlen ohnehin nicht mit.
  void _setze(Rolle r, int anzahl) {
    final n = anzahl < 0 ? 0 : anzahl;
    final neueWahl = <Rollenwahl>[];
    var gefunden = false;
    for (final w in besetzung.wahl) {
      if (w.rolle.id == r.id) {
        gefunden = true;
        neueWahl.add(w.mit(n));
      } else {
        neueWahl.add(w);
      }
    }
    if (!gefunden) neueWahl.add(Rollenwahl(r, n));
    onWahlGeaendert(
      TeamBesetzung(wahl: neueWahl, projektTage: besetzung.projektTage),
    );
  }

  /// Die Warnungen als sichtbare Hinweise — NIE als Verbot.
  Widget _warnungen(TeamCheck check) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: Farben.warnung.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(Radien.klein_),
          border: const Border(
            left: BorderSide(color: Farben.warnung, width: 3),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.info_outline, color: Farben.warnung, size: 14),
                SizedBox(width: 5),
                // Flexibel: im schmalen Dialog bricht der Hinweis-Titel um,
                // statt den Row zu ueberlaufen.
                Expanded(
                  child: Text(
                    'Hinweise — erlaubt, aber bedacht',
                    style: TextStyle(
                      color: Farben.warnung,
                      fontSize: typoMetaFein,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Abstaende.xs),
            for (final w in check.warnungen)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  '•  ${w.text}',
                  style: const TextStyle(
                      color: Colors.white70, fontSize: typoMikro),
                ),
              ),
          ],
        ),
      );

  Widget _kennzahl(String wert, String label, Color farbe) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: farbe.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(Radien.klein_),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              wert,
              style: TextStyle(
                color: farbe,
                fontSize: typoMikro,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                  color: Colors.white54, fontSize: typoMetaFein),
            ),
          ],
        ),
      );

  /// Betrag ohne Nachkommastellen, aber mit Tausenderpunkt — lesbar im Kopf.
  String _eur(double v) => v.isFinite ? formatZahl(v.round()) : '—';

  /// Punkte mit bis zu einer Nachkommastelle (0,8 P/Tag bleibt sichtbar).
  String _zahl(double v) {
    if (v == v.roundToDouble()) return v.round().toString();
    return v.toStringAsFixed(1);
  }
}
