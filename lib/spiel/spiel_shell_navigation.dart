// NAV-02: Die untere Hauptnavigation mit fuenf Bereichen.
//
// WARUM: Die alte Phasenleiste zeigte Buero und sechs Werkzeuge gleichrangig.
// Das machte keinen Unterschied zwischen "wo bin ich" (Bereich) und "welches
// Werkzeug" (Untertab). Diese Leiste ist Ebene 1: Buero, Werkzeuge, Finanzen,
// Team, Firma. Nur der Bereich Werkzeuge hat darueber eine zweite Reiterleiste
// (die fuenf Prozess-Werkzeuge).
//
// REINES StatelessWidget mit Wert-/Callback-API — kein State, keine Logik.

import 'package:flutter/material.dart';

import 'navigation.dart';
import '../render/marke.dart';
import '../ui/tokens/tokens.dart';

/// Die untere Leiste mit den fuenf Bereichen (NAV-02).
///
/// NAV-07: [badges] traegt je Bereich die Zahl offener Dinge (Entscheidung,
/// Review-Anfrage, rote Pipeline, Hotfix noetig, Kasse knapp). Die Zahlen
/// kommen aus dem Engine-Zustand (siehe `heute.dart`) — keine zweite Wahrheit.
class SpielShellBereichsLeiste extends StatelessWidget {
  final Bereich aktiv;
  final void Function(Bereich) onBereich;
  final void Function(Bereich)? onBadgeTap;

  /// NAV-07: Die Badge-Zahlen je Bereich.
  final Map<Bereich, int> badges;

  /// NAV-08: Die sichtbaren Bereiche. Default: alle fuenf (Freischaltung aus).
  final List<Bereich> sichtbar;

  const SpielShellBereichsLeiste({
    super.key,
    required this.aktiv,
    required this.onBereich,
    this.onBadgeTap,
    this.badges = const {},
    this.sichtbar = const [
      Bereich.buero,
      Bereich.werkzeuge,
      Bereich.finanzen,
      Bereich.team,
      Bereich.firma,
    ],
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Marke.kartenFlaeche,
        border: Border(
          top: BorderSide(color: Farben.rahmen.withValues(alpha: 0.85)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            for (final b in sichtbar)
              Expanded(
                child: _BereichsKnopf(
                  bereich: b,
                  aktiv: b == aktiv,
                  badge: badges[b] ?? 0,
                  onTap: () => onBereich(b),
                  onBadgeTap: onBadgeTap == null ? null : () => onBadgeTap!(b),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Ein Bereichs-Knopf: Symbol + Beschriftung, mindestens 48 dp hoch.
class _BereichsKnopf extends StatelessWidget {
  final Bereich bereich;
  final bool aktiv;
  final int badge;
  final VoidCallback onTap;
  final VoidCallback? onBadgeTap;

  const _BereichsKnopf({
    required this.bereich,
    required this.aktiv,
    this.badge = 0,
    required this.onTap,
    this.onBadgeTap,
  });

  static const _beschriftungen = {
    Bereich.buero: 'Büro',
    Bereich.werkzeuge: 'Werkzeuge',
    Bereich.finanzen: 'Finanzen',
    Bereich.team: 'Team',
    Bereich.firma: 'Firma',
  };

  static const _icons = {
    Bereich.buero: Icons.meeting_room_rounded,
    Bereich.werkzeuge: Icons.build_rounded,
    Bereich.finanzen: Icons.account_balance_rounded,
    Bereich.team: Icons.groups_rounded,
    Bereich.firma: Icons.business_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final name = _beschriftungen[bereich]!;
    return Semantics(
      label: 'Bereich $name',
      button: true,
      selected: aktiv,
      child: InkWell(
        key: Key('bereich-${bereich.name}'),
        onTap: onTap,
        child: Container(
          height: 54, // >= 48 dp Tippziel (NAV-02)
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(
                color: aktiv ? Farben.akzent : Farben.transparent,
                width: 2,
              ),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Abstaende.s,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: aktiv
                          ? Farben.akzent.withValues(alpha: 0.14)
                          : Farben.transparent,
                      borderRadius: BorderRadius.circular(Radien.voll),
                    ),
                    child: Icon(
                      _icons[bereich],
                      size: 20,
                      color: aktiv ? Farben.akzent : Farben.textGedaempft,
                    ),
                  ),
                  // NAV-07: Die Zahl offener Dinge als Badge ueber dem Symbol.
                  if (badge > 0)
                    Positioned(
                      right: -4,
                      top: -4,
                      child: GestureDetector(
                        onTap: onBadgeTap ?? onTap,
                        child: Container(
                          key: Key('bereich-${bereich.name}-badge'),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(
                            color: Farben.gefahr,
                            borderRadius: BorderRadius.circular(Radien.voll),
                          ),
                          child: Text(
                            '$badge',
                            style: const TextStyle(
                              color: Farben.textPrimaer,
                              fontSize: typoMetaFein,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: typoMetaFein,
                  color: aktiv ? Farben.akzent : Farben.textGedaempft,
                  fontWeight: aktiv ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
