// views/widgets-reutile/creer_publication/sheet_helpers.dart
// Widgets et fonctions partagés entre tous les sheets de publication.
import 'package:flutter/material.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';

/// Poignée en haut de chaque bottom sheet
class SheetPoignee extends StatelessWidget {
  const SheetPoignee({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: KademiColors.separateur,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}

/// Champ de texte standard Kademi
class SheetChamp extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final int maxLines;

  const SheetChamp({
    super.key,
    required this.controller,
    required this.hint,
    required this.icon,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: const TextStyle(
        fontFamily: 'Poppins',
        fontSize: 14,
        color: KademiColors.textePrincipal,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 14,
          color: KademiColors.texteSecondaire,
        ),
        prefixIcon: Icon(icon, color: KademiColors.bleuMoyen, size: 20),
        filled: true,
        fillColor: KademiColors.fondChamp,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: KademiColors.bleuProfond,
            width: 1.5,
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 13,
        ),
      ),
    );
  }
}

/// Snackbar d'erreur uniforme
void afficherErreurSheet(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: Colors.white,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(fontFamily: 'Poppins'),
            ),
          ),
        ],
      ),
      backgroundColor: KademiColors.erreur,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    ),
  );
}