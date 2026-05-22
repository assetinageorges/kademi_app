// core/constants/app_text_styles.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'appli_couleurs.dart';

class StylesTexte {
  StylesTexte._();

  // ── ClashDisplay → Space Grotesk ───────────────────
  // Titres principaux
  static TextStyle titreEcran({Color? couleur}) =>
      GoogleFonts.spaceGrotesk(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        color: couleur ?? KademiColors.bleuProfond,
      );

  static TextStyle titreSection({Color? couleur}) =>
      GoogleFonts.spaceGrotesk(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: couleur ?? KademiColors.bleuProfond,
      );

  static TextStyle titreMedium({Color? couleur}) =>
      GoogleFonts.spaceGrotesk(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: couleur ?? KademiColors.bleuProfond,
      );

  // ── Poppins — corps de texte ────────────────────────
  static TextStyle corps({Color? couleur}) =>
      GoogleFonts.poppins(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: couleur ?? KademiColors.textePrincipal,
      );

  static TextStyle corpsGras({Color? couleur}) =>
      GoogleFonts.poppins(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: couleur ?? KademiColors.textePrincipal,
      );

  static TextStyle caption({Color? couleur}) =>
      GoogleFonts.poppins(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: couleur ?? KademiColors.texteSecondaire,
      );

  static TextStyle bouton({Color? couleur}) =>
      GoogleFonts.poppins(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: couleur ?? Colors.white,
      );

  static TextStyle petit({Color? couleur}) =>
      GoogleFonts.poppins(
        fontSize: 10,
        fontWeight: FontWeight.w400,
        color: couleur ?? KademiColors.texteSecondaire,
      );
}