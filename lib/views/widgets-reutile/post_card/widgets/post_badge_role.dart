import 'package:flutter/material.dart';
import 'package:kademi_app/data/modeles/user_model.dart';

/// Chip de rôle affiché à côté du nom de l'auteur.
/// Délégué → fond or / Association → fond vert.
class PostBadgeRole extends StatelessWidget {
  final RoleUtilisateur role;

  const PostBadgeRole({super.key, required this.role});

  @override
  Widget build(BuildContext context) {
    if (role == RoleUtilisateur.delegue) {
      return _chip(
        label: 'Délégué',
        icon: Icons.verified_rounded,
        bg: const Color(0xFFFFF8E1),
        texte: const Color(0xFF92400E),
        border: const Color(0xFFFCD34D),
        iconColor: const Color(0xFFD97706),
      );
    }

    if (role == RoleUtilisateur.association) {
      return _chip(
        label: 'Association',
        icon: Icons.groups_rounded,
        bg: const Color(0xFFE1F5EE),
        texte: const Color(0xFF065F46),
        border: const Color(0xFF5DCAA5),
        iconColor: const Color(0xFF1D9E75),
      );
    }

    return const SizedBox.shrink();
  }

  Widget _chip({
    required String label,
    required IconData icon,
    required Color bg,
    required Color texte,
    required Color border,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border, width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: iconColor),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: texte,
            ),
          ),
        ],
      ),
    );
  }
}