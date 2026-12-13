import 'package:flutter/material.dart';

/// GFX-03: Eine einheitliche Icon-Familie (Material Symbols Rounded) —
/// ordnet jedem Spielbegriff genau ein Icon zu.
abstract final class Symbole {
  // Kennzahlen & Ressourcen
  static const IconData geld = Icons.account_balance_wallet_rounded;
  static const IconData zeit = Icons.schedule_rounded;
  static const IconData qualitaet = Icons.verified_rounded;
  static const IconData moral = Icons.sentiment_satisfied_alt_rounded;
  static const IconData ruf = Icons.military_tech_rounded;
  static const IconData bugs = Icons.bug_report_rounded;
  static const IconData debt = Icons.warning_amber_rounded;

  // Akteure & Organisation
  static const IconData team = Icons.group_rounded;
  static const IconData person = Icons.person_rounded;
  static const IconData kunde = Icons.storefront_rounded;
  static const IconData firma = Icons.business_rounded;
  static const IconData berater = Icons.psychology_rounded;

  // Prozess & Phasen
  static const IconData buero = Icons.home_rounded;
  static const IconData planung = Icons.assignment_rounded;
  static const IconData entwicklung = Icons.code_rounded;
  static const IconData integration = Icons.hub_rounded;
  static const IconData betrieb = Icons.dns_rounded;
  static const IconData kommunikation = Icons.forum_rounded;
  static const IconData finanzen = Icons.payments_rounded;

  // Zeremonien & Aktionen
  static const IconData sprint = Icons.speed_rounded;
  static const IconData release = Icons.rocket_launch_rounded;
  static const IconData review = Icons.fact_check_rounded;
  static const IconData retro = Icons.refresh_rounded;
  static const IconData pipeline = Icons.linear_scale_rounded;
  static const IconData merge = Icons.call_merge_rounded;
  static const IconData branch = Icons.fork_right_rounded;

  // Bildung & Fortschritt
  static const IconData akademie = Icons.school_rounded;
  static const IconData lernziel = Icons.track_changes_rounded;
  static const IconData abzeichen = Icons.workspace_premium_rounded;
  static const IconData sterne = Icons.star_rounded;
  static const IconData sterneLeer = Icons.star_border_rounded;
  static const IconData challenge = Icons.bolt_rounded;
  static const IconData simulation = Icons.play_arrow_rounded;

  // Dialoge & Themen
  static const IconData kaffee = Icons.local_cafe_rounded;
  static const IconData ente = Icons.psychology_alt_rounded;
  static const IconData feuer = Icons.local_fire_department_rounded;
  static const IconData erfolg = Icons.check_circle_rounded;
  static const IconData warnung = Icons.warning_rounded;
  static const IconData gefahr = Icons.error_rounded;
  static const IconData info = Icons.info_rounded;

  // UI-Aktionen
  static const IconData einstellungen = Icons.settings_rounded;
  static const IconData hilfe = Icons.help_outline_rounded;
  static const IconData schliessen = Icons.close_rounded;
  static const IconData zurueck = Icons.arrow_back_rounded;
  static const IconData vor = Icons.arrow_forward_rounded;
  static const IconData suchen = Icons.search_rounded;
  static const IconData filtern = Icons.filter_list_rounded;
  static const IconData details = Icons.visibility_rounded;
  static const IconData verbergen = Icons.visibility_off_rounded;
}
