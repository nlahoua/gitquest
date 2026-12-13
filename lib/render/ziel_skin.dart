// Ziel-, Sieg- und Niederlage-Screen (Spaß-Strategie 2).
//
// Zeigt die Quartalsziele mit Fortschritt, den Ausgang (laeuft/offen/sieg/
// niederlage) und den Rang. Rechnet nichts selbst nach — alles aus
// [Progression] und [EngineState].
import 'package:flutter/material.dart';
import '../core/achievements.dart';
import '../core/economy.dart';
import '../core/progression.dart';
import 'marke.dart';
import '../ui/tokens/tokens.dart';

class ZielSkin extends StatelessWidget {
  final Progression progression;
  final EngineState stand;

  /// Der aktuelle Tag — bestimmt, ob das Quartal vorbei ist.
  final int tag;

  /// GP-RET-05: Die bereits verliehenen Auszeichnungen (IDs). Leer =
  /// keine. Die Anzeige leitet die Titel aus dem Katalog ab.
  final Set<String> verlieheneAchievements;

  const ZielSkin({
    super.key,
    required this.progression,
    required this.stand,
    required this.tag,
    this.verlieheneAchievements = const {},
  });

  @override
  Widget build(BuildContext context) {
    final ausgang = progression.ausgang(stand, tag);
    return ListView(
      padding: const EdgeInsets.all(Abstaende.l),
      children: [
        _ausgangBanner(ausgang),
        const SizedBox(height: 14),
        const Text(
          'Quartalsziele',
          style: TextStyle(
            color: Colors.white,
            fontSize: typoTextKlein,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: Abstaende.s),
        for (final z in progression.staende(stand)) ...[
          _zielZeile(z),
          const SizedBox(height: Abstaende.s),
        ],
        const SizedBox(height: 14),
        _rangKarte(),
        if (verlieheneAchievements.isNotEmpty) ...[
          const SizedBox(height: Abstaende.l),
          _achievementKarte(),
        ],
      ],
    );
  }

  /// GP-RET-05: Die Auszeichnungen als kompakte Badge-Liste. Nur die
  /// bereits verliehenen — der Katalog enthaelt auch die noch offenen.
  Widget _achievementKarte() {
    final verliehen = achievementKatalog
        .where((a) => verlieheneAchievements.contains(a.id))
        .toList();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Marke.kartenFlaeche,
        borderRadius: BorderRadius.circular(Radien.mittel),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // UI-07: Pokal als Material-Icon statt Emoji im Funktionstitel.
              const Icon(Icons.emoji_events, color: Colors.amber, size: 16),
              const SizedBox(width: 6),
              Text(
                'Auszeichnungen (${verliehen.length}/${achievementKatalog.length})',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: typoLabel,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: Abstaende.s),
          for (final a in verliehen)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.emoji_events, color: Colors.amber, size: 16),
                  const SizedBox(width: Abstaende.s),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          a.titel,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: typoMikro,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          a.beschreibung,
                          style: const TextStyle(
                            color: Colors.white38,
                            fontSize: typoMikro,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _ausgangBanner(SpielAusgang a) {
    late final Color farbe;
    late final String titel;
    late final String text;
    switch (a) {
      case SpielAusgang.sieg:
        farbe = Farben.erfolgText;
        // UI-07: Ohne Emoji — die Farbe traegt die Aussage, der Text bleibt.
        titel = 'Sieg!';
        text = 'Alle Quartalsziele erreicht. Glückwunsch!';
      case SpielAusgang.niederlage:
        farbe = Farben.gefahr;
        titel = 'Insolvenz';
        text = 'Das Eigenkapital ist aufgebraucht. Das Projekt endet hier.';
      case SpielAusgang.offen:
        farbe = Farben.warnung;
        titel = 'Projektende';
        text = 'Die Zeit ist um — nicht alle Ziele wurden erreicht.';
      case SpielAusgang.laeuft:
        farbe = Colors.lightBlueAccent;
        titel = 'Spiel läuft';
        // KLAR-01: Kein „Quartalsende" — das Quartal IST das Projekt.
        // „Quartalsende" duerfte nur stehen, wenn es wirklich ein anderes
        // Datum waere.
        text = 'Noch ${progression.stichtag - tag} Tage bis zum Projektende.';
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(Abstaende.l),
      decoration: BoxDecoration(
        color: farbe.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(Radien.mittel_),
        border: Border.all(color: farbe.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titel,
            style: TextStyle(
              color: farbe,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            text,
            style: const TextStyle(
                color: Colors.white70, fontSize: typoBestandFliess),
          ),
        ],
      ),
    );
  }

  Widget _zielZeile(ZielStand z) {
    final farbe = z.erfuellt ? Farben.erfolgText : Farben.textGedaempft2;
    return Container(
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: BoxDecoration(
        color: Marke.kartenFlaeche,
        borderRadius: BorderRadius.circular(Radien.mittel),
      ),
      child: Row(
        children: [
          Icon(
            z.erfuellt ? Icons.check_circle : Icons.radio_button_unchecked,
            color: farbe,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  z.ziel.titel,
                  style: TextStyle(
                    color: z.erfuellt ? Colors.white : Colors.white70,
                    fontSize: typoLabel,
                    fontWeight:
                        z.erfuellt ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  z.ziel.beschreibung,
                  style: const TextStyle(
                      color: Colors.white38, fontSize: typoMikro),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _rangKarte() => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(Abstaende.l),
        decoration: BoxDecoration(
          color: Marke.kartenFlaeche,
          borderRadius: BorderRadius.circular(Radien.mittel),
        ),
        child: Row(
          children: [
            // UI-07: Rang-Medaille als Material-Icon statt Emoji.
            const Icon(Icons.military_tech, color: Colors.amber, size: 22),
            const SizedBox(width: Abstaende.s),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Rang ${progression.rang(stand)}',
                    style: const TextStyle(
                      color: Colors.amber,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '${progression.erfuellteZiele(stand)} von '
                    '${progression.ziele.length} Zielen • '
                    'Score ${(progression.score(stand) * 100).toStringAsFixed(0)}%',
                    style: const TextStyle(
                      color: Colors.white54,
                      fontSize: typoMetaFein,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}
