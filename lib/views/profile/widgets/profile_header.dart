// views/profile/widgets/profile_header.dart
import 'package:flutter/material.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/modeles/user_model.dart';
import 'package:kademi_app/data/providers/auth_provider.dart';
import 'package:provider/provider.dart';
import '../../widgets-reutile/bouton_suivre.dart';

/// Bloc supérieur du profil :
/// couverture dégradée → avatar chevauchant → nom + badge rôle
/// → email + niveau → bouton "Modifier" + bouton paramètres.
class ProfileHeader extends StatelessWidget {
  final UserModel user;
  final VoidCallback onParametres;

  const ProfileHeader({
    super.key,
    required this.user,
    required this.onParametres,
  });

  @override
  Widget build(BuildContext context) {
    final bool aPhoto = user.photoUrl != null && user.photoUrl!.isNotEmpty;

    return Column(
      children: [
        // ── Zone couverture + avatar ──────────────────
        Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            // Couverture
            _CoverPhoto(photoUrl: user.photoUrl),

            // Avatar chevauchant
            Positioned(
              bottom: -48,
              child: _AvatarEditable(
                photoUrl: user.photoUrl,
                nom: user.name,
                aPhoto: aPhoto,
              ),
            ),
          ],
        ),

        const SizedBox(height: 62),

        // ── Nom + badge rôle ──────────────────────────
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      user.name,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: KademiColors.textePrincipal,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),
                  if (user.role != RoleUtilisateur.etudiant) ...[
                    const SizedBox(width: 6),
                    _BadgeRoleProfil(role: user.role),
                  ],
                ],
              ),

              const SizedBox(height: 5),

              // Email
              Text(
                user.email,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  color: KademiColors.texteSecondaire,
                ),
              ),

              const SizedBox(height: 4),

              // Niveau · Domaine — chip pill
              if (user.niveau != null && user.niveau!.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: KademiColors.bleuProfond.withOpacity(0.07),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${user.niveau} · ${user.domaine}',
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: KademiColors.bleuProfond,
                    ),
                  ),
                ),

              const SizedBox(height: 16),

              // ── Boutons action ────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Modifier le profil
                  _ActionButton(
                    label: 'Modifier le profil',
                    icon: Icons.edit_outlined,
                    onTap: () {
                      // TODO : ouvrir page édition profil
                    },
                    plein: false,
                  ),
                  const SizedBox(width: 10),
                  Consumer<AuthProvider>(
                    builder: (context, auth, _) {
                      // N'afficher le bouton Suivre que sur un profil autre que le mien
                      if (auth.currentUser?.id == user.id) {
                        // Mon profil → bouton Modifier
                        return _ActionButton(
                          label: 'Modifier le profil',
                          icon: Icons.edit_outlined,
                          onTap: () {
                            // TODO : ouvrir page édition profil
                          },
                        );
                      }
                      // Profil d'un autre → bouton Suivre
                      return BoutonSuivre(cibleId: user.id, compact: true);
                    },
                  ),

                  const SizedBox(width: 10),

                  // Bouton paramètres carré
                  GestureDetector(
                    onTap: onParametres,
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: KademiColors.separateur,
                          width: 1,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x08000000),
                            blurRadius: 6,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.settings_outlined,
                        size: 18,
                        color: KademiColors.bleuProfond,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 18),
            ],
          ),
        ),
      ],
    );
  }
}

// ─── Photo de couverture ──────────────────────────────────────
class _CoverPhoto extends StatelessWidget {
  final String? photoUrl;

  const _CoverPhoto({this.photoUrl});

  @override
  Widget build(BuildContext context) {
    final bool aPhoto = photoUrl != null && photoUrl!.isNotEmpty;

    return Stack(
      children: [
        // Image ou dégradé
        Container(
          height: 180,
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF012169), Color(0xFF1A5276)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            image: aPhoto
                ? DecorationImage(
                    image: NetworkImage(photoUrl!),
                    fit: BoxFit.cover,
                  )
                : null,
          ),
        ),

        // Overlay dégradé vers le bas (couverture vers blanc)
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.black.withOpacity(aPhoto ? 0.45 : 0.15),
                ],
                stops: const [0.4, 1.0],
              ),
            ),
          ),
        ),

        // Motif décoratif (cercles flous — style cover Kademi)
        Positioned(
          top: -20,
          right: -20,
          child: Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withOpacity(0.06),
            ),
          ),
        ),
        Positioned(
          top: 30,
          right: 60,
          child: Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withOpacity(0.06),
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Avatar éditable ─────────────────────────────────────────
class _AvatarEditable extends StatelessWidget {
  final String? photoUrl;
  final String nom;
  final bool aPhoto;

  const _AvatarEditable({
    required this.photoUrl,
    required this.nom,
    required this.aPhoto,
  });

  String get _initiales {
    final trimmed = nom.trim();
    if (trimmed.isEmpty) return '??';
    final parts = trimmed.split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return trimmed.substring(0, trimmed.length >= 2 ? 2 : 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Anneau blanc extérieur
        Container(
          padding: const EdgeInsets.all(4),
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Color(0x18000000),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: CircleAvatar(
            radius: 46,
            backgroundColor: KademiColors.bleuProfond,
            backgroundImage: aPhoto ? NetworkImage(photoUrl!) : null,
            child: !aPhoto
                ? Text(
                    _initiales,
                    style: const TextStyle(
                      color: Colors.white,
                      fontFamily: 'Poppins',
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                  )
                : null,
          ),
        ),

        // Bouton modifier photo
        Positioned(
          bottom: 2,
          right: 2,
          child: Consumer<AuthProvider>(
            builder: (context, auth, _) => GestureDetector(
              onTap: () async {
                try {
                  await auth.updateProfilePhoto();
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Erreur : $e'),
                        backgroundColor: KademiColors.erreur,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    );
                  }
                }
              },
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: KademiColors.bleuProfond,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x30000000),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: auth.isLoading
                    ? const Padding(
                        padding: EdgeInsets.all(6),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(
                        Icons.camera_alt_rounded,
                        size: 13,
                        color: Colors.white,
                      ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Badge rôle (version profil — plus grand que post_card) ──
class _BadgeRoleProfil extends StatelessWidget {
  final RoleUtilisateur role;

  const _BadgeRoleProfil({required this.role});

  @override
  Widget build(BuildContext context) {
    if (role == RoleUtilisateur.delegue) {
      return _chip(
        icon: Icons.star_rounded,
        label: 'Délégué',
        bg: const Color(0xFFFFF8E1),
        texte: const Color(0xFF92400E),
        border: const Color(0xFFFCD34D),
        iconColor: const Color(0xFFD97706),
      );
    }
    if (role == RoleUtilisateur.association) {
      return _chip(
        icon: Icons.groups_rounded,
        label: 'Association',
        bg: const Color(0xFFE1F5EE),
        texte: const Color(0xFF065F46),
        border: const Color(0xFF5DCAA5),
        iconColor: const Color(0xFF1D9E75),
      );
    }
    if (role == RoleUtilisateur.admin) {
      return _chip(
        icon: Icons.shield_rounded,
        label: 'Admin',
        bg: const Color(0xFFF3E8FF),
        texte: const Color(0xFF6B21A8),
        border: const Color(0xFFD8B4FE),
        iconColor: const Color(0xFF7C3AED),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _chip({
    required IconData icon,
    required String label,
    required Color bg,
    required Color texte,
    required Color border,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border, width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: iconColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: texte,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Bouton action (Modifier / Partager…) ─────────────────────
class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool plein;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.onTap,
    this.plein = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(
          color: plein ? KademiColors.bleuProfond : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: plein ? KademiColors.bleuProfond : KademiColors.separateur,
            width: 1,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x08000000),
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: plein ? Colors.white : KademiColors.bleuProfond,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: plein ? Colors.white : KademiColors.bleuProfond,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
