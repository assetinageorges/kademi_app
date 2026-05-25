import 'package:flutter/material.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/modeles/user_model.dart';

/// Avatar circulaire avec mini-badge rôle en bas à droite.
/// Délégué → étoile or / Association → icône groupe vert.
class PostAvatar extends StatelessWidget {
  final String? photoUrl;
  final String nom;
  final RoleUtilisateur role;
  final double radius;

  const PostAvatar({
    super.key,
    required this.photoUrl,
    required this.nom,
    required this.role,
    this.radius = 20,
  });

  @override
  Widget build(BuildContext context) {
    final initiales = nom.trim().isNotEmpty
        ? nom.trim().substring(0, nom.trim().length >= 2 ? 2 : 1).toUpperCase()
        : '??';

    // Couleur du cercle principal selon le rôle
    final Color bgAvatar = role == RoleUtilisateur.delegue
        ? const Color(0xFF1A1A2E)
        : role == RoleUtilisateur.association
            ? const Color(0xFF0A3D2E)
            : KademiColors.bleuProfond;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // ── Anneau extérieur pour délégué / association ──
        Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: role == RoleUtilisateur.delegue
                ? const LinearGradient(
                    colors: [Color(0xFFFFD700), Color(0xFFFFA500)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : role == RoleUtilisateur.association
                    ? const LinearGradient(
                        colors: [Color(0xFF1D9E75), Color(0xFF0A5C43)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : null,
            color: role == RoleUtilisateur.etudiant
                ? KademiColors.separateur
                : null,
          ),
          child: CircleAvatar(
            radius: radius,
            backgroundColor: bgAvatar,
            backgroundImage:
                (photoUrl != null && photoUrl!.isNotEmpty)
                ? NetworkImage(photoUrl!)
                : null,
            child: (photoUrl == null || photoUrl!.isEmpty)
                ? Text(
                    initiales,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: radius * 0.55,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'Poppins',
                    ),
                  )
                : null,
          ),
        ),

        // ── Mini-badge rôle ──────────────────────────────
        if (role != RoleUtilisateur.etudiant)
          Positioned(
            bottom: -2,
            right: -2,
            child: Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: role == RoleUtilisateur.delegue
                    ? const Color(0xFFD97706)
                    : const Color(0xFF1D9E75),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.5),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x30000000),
                    blurRadius: 4,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
              child: Icon(
                role == RoleUtilisateur.delegue
                    ? Icons.star_rounded
                    : Icons.groups_rounded,
                size: 9,
                color: Colors.white,
              ),
            ),
          ),
      ],
    );
  }
}