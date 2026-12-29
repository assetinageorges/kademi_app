// lib/views/profile/widgets/carte_parcours_academique.dart
import 'package:flutter/material.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';

import '../completer_profil_screen.dart';

/// Ligne « Mon parcours académique » à placer dans l'écran Profil
/// (profil personnel uniquement). [onModifie] est appelé après enregistrement.
class CarteParcoursAcademique extends StatelessWidget {
  const CarteParcoursAcademique({super.key, this.onModifie});

  final VoidCallback? onModifie;

  Future<void> _ouvrir(BuildContext context) async {
    final modifie = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const CompleterProfilScreen()),
    );
    if (modifie == true) onModifie?.call();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: KademiColors.separateur),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _ouvrir(context),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: KademiColors.bleuProfond.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.school_rounded,
                      color: KademiColors.bleuProfond,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Mon parcours académique',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: KademiColors.textePrincipal,
                        ),
                      ),
                      Text(
                        'Université, faculté, filière et promotion',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          color: KademiColors.texteSecondaire,
                        ),
                      ),
                    ],
                  ),
                ),
                const ExcludeSemantics(
                  child: Icon(
                    Icons.chevron_right_rounded,
                    color: KademiColors.texteSecondaire,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}