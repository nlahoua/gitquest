// GP-ONB-05 / DSH-01: Klartext-Hilfe je Kennzahl ("tap to explain").
//
// Alle Kennzahlen sind zentral in [KennzahlKatalog] (`lib/core/kennzahlen.dart`)
// definiert. Diese Datei bindet den Katalog über [KennzahlInfo.zeige] an einen
// Tap-Dialog im UI.

import 'package:flutter/material.dart';
import '../core/kennzahlen.dart';
import '../ui/komponenten/komponenten.dart';
import '../ui/tokens/tokens.dart';

/// Eine Kennzahl-Erklaerung: was sie ist, wie sie sich aendert, warum sie
/// zaehlt — in einfacher Sprache, ohne Spielerjargon.
class KennzahlInfo {
  final String schluessel;
  final String titel;
  final String was;
  final String wie;
  final String warum;

  const KennzahlInfo({
    required this.schluessel,
    required this.titel,
    required this.was,
    required this.wie,
    required this.warum,
  });

  factory KennzahlInfo.ausDefinition(
    KennzahlDefinition d, {
    String? schluesselOverride,
  }) =>
      KennzahlInfo(
        schluessel: schluesselOverride ?? d.id,
        titel: d.name,
        was: d.was,
        wie: d.wie,
        warum: d.warum,
      );

  /// Zeigt die Erklaerung als Blatt. [context] muss gemountet sein.
  void zeige(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: KitFarben.unsichtbar,
      isScrollControlled: true,
      builder: (ctx) => Sheet(
        titel: titel,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _abschnitt('Was ist das?', was),
              const SizedBox(height: 10),
              _abschnitt('Wie ändert es sich?', wie),
              const SizedBox(height: 10),
              _abschnitt('Warum zählt es?', warum),
              const SizedBox(height: Abstaende.l),
              SpielKnopf(
                beschriftung: 'Verstanden',
                rolle: KnopfRolle.sekundaer,
                onDruck: () => Navigator.of(ctx).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _abschnitt(String kopf, String text) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            kopf,
            style: const TextStyle(
              color: Farben.warnung,
              fontSize: typoMikro,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            text,
            style: const TextStyle(
                color: Farben.textSekundaer, fontSize: typoLabel),
          ),
        ],
      );

  /// Der Katalog. Bezieht alle Einträge aus [KennzahlKatalog].
  static Map<String, KennzahlInfo> get katalog => {
        for (final e in KennzahlKatalog.alle.entries)
          e.key: KennzahlInfo.ausDefinition(e.value),
        if (KennzahlKatalog.alle.containsKey('offene_bugs'))
          'offeneBugs': KennzahlInfo.ausDefinition(
            KennzahlKatalog.alle['offene_bugs']!,
            schluesselOverride: 'offeneBugs',
          ),
      };

  /// Liefert die Info zu einem Schluessel, oder null.
  static KennzahlInfo? fuer(String schluessel) {
    final norm = schluessel == 'offeneBugs' ? 'offene_bugs' : schluessel;
    final def = KennzahlKatalog.fuer(norm);
    if (def != null) {
      return KennzahlInfo.ausDefinition(
        def,
        schluesselOverride: schluessel == 'offeneBugs' ? 'offeneBugs' : null,
      );
    }
    return null;
  }
}
