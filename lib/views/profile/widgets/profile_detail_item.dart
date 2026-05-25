// views/profile/widgets/profile_detail_item.dart
import 'package:flutter/material.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';

/// Carte d'information dans l'onglet "Détails" du profil.
/// Inspiré des items de liste Gozem : icône dans bulle + label + valeur.
class ProfileDetailItem extends StatelessWidget {
  final IconData icon;
  final String titre;
  final String contenu;
  final Color? couleurIcone;

  const ProfileDetailItem({
    super.key,
    required this.icon,
    required this.titre,
    required this.contenu,
    this.couleurIcone,
  });

  @override
  Widget build(BuildContext context) {
    final Color iconeColor = couleurIcone ?? KademiColors.bleuProfond;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: KademiColors.separateur, width: 0.8),
      ),
      child: Row(
        children: [
          // Icône dans bulle colorée
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconeColor.withOpacity(0.09),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: iconeColor),
          ),
          const SizedBox(width: 14),

          // Titre + contenu
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titre,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    color: KademiColors.texteSecondaire,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  contenu,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: KademiColors.textePrincipal,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}