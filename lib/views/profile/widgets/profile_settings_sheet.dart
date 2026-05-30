// views/profile/widgets/profile_settings_sheet.dart
import 'package:flutter/material.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/modeles/user_model.dart';
import 'package:kademi_app/data/providers/auth_provider.dart';
import 'package:kademi_app/views/onboarding/onboarding.dart';
import 'package:provider/provider.dart';

/// Bottom sheet des paramètres — inspiré du style Gozem Money :
/// carte compte en haut + liste d'actions + bouton déconnexion rouge.
class ProfileSettingsSheet extends StatelessWidget {
  final UserModel user;

  const ProfileSettingsSheet({super.key, required this.user});

  static void afficher(BuildContext context, UserModel user) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => ProfileSettingsSheet(user: user),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool aPhoto = user.photoUrl != null && user.photoUrl!.isNotEmpty;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.of(context).viewInsets.bottom + 32,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Poignée ────────────────────────────────
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: KademiColors.separateur,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // ── Titre ──────────────────────────────────
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Paramètres',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: KademiColors.textePrincipal,
              ),
            ),
          ),
          const SizedBox(height: 14),

          // ── Carte compte (style Gozem) ─────────────
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF012169), Color(0xFF1A3A7A)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                // Avatar
                Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withOpacity(0.4),
                      width: 2,
                    ),
                  ),
                  child: CircleAvatar(
                    radius: 24,
                    backgroundColor: KademiColors.bleuMoyen,
                    backgroundImage: aPhoto
                        ? NetworkImage(user.photoUrl!)
                        : null,
                    child: !aPhoto
                        ? Text(
                            user.name.length >= 2
                                ? user.name.substring(0, 2).toUpperCase()
                                : user.name.toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.w700,
                            ),
                          )
                        : null,
                  ),
                ),
                const SizedBox(width: 14),

                // Infos
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        user.email,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 11,
                          color: Colors.white.withOpacity(0.7),
                        ),
                      ),
                      const SizedBox(height: 3),
                      // Badge rôle
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _labelRole(user.role),
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.white.withOpacity(0.6),
                  size: 20,
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // ── Liste des actions ──────────────────────
          _SettingsItem(
            icon: Icons.notifications_outlined,
            label: 'Notifications',
            couleur: const Color(0xFF7C3AED),
            onTap: () {},
          ),
          _SettingsItem(
            icon: Icons.language_outlined,
            label: 'Langue',
            couleur: KademiColors.bleuCyan,
            sousTitre: 'Français',
            onTap: () {},
          ),
          _SettingsItem(
            icon: Icons.lock_outline_rounded,
            label: 'Confidentialité',
            couleur: const Color(0xFF059669),
            onTap: () {},
          ),
          _SettingsItem(
            icon: Icons.help_outline_rounded,
            label: 'Aide & Support',
            couleur: KademiColors.avertissement,
            onTap: () {},
          ),
          _SettingsItem(
            icon: Icons.info_outline_rounded,
            label: 'À propos de Kademi',
            couleur: KademiColors.bleuMoyen,
            onTap: () {},
          ),

          const SizedBox(height: 20),

          // ── Bouton déconnexion ──────────────────────
          SizedBox(
            width: double.infinity,
            height: 50,
            child: OutlinedButton.icon(
              onPressed: () => _confirmerDeconnexion(context),
              icon: const Icon(
                Icons.logout_rounded,
                size: 18,
                color: KademiColors.erreur,
              ),
              label: const Text(
                'Se déconnecter',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w600,
                  color: KademiColors.erreur,
                  fontSize: 14,
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: KademiColors.erreur, width: 1),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmerDeconnexion(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icône danger
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: KademiColors.erreur.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.logout_rounded,
                size: 30,
                color: KademiColors.erreur,
              ),
            ),
            const SizedBox(height: 16),

            const Text(
              'Se déconnecter ?',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: KademiColors.textePrincipal,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Tu devras te reconnecter pour accéder à Kademi.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                color: KademiColors.texteSecondaire,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 28),

            Row(
              children: [
                // Annuler
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: KademiColors.separateur),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text(
                      'Annuler',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w600,
                        color: KademiColors.textePrincipal,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                // Confirmer
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      final navigator = Navigator.of(context);
                      Navigator.pop(ctx);
                      try {
                        await Provider.of<AuthProvider>(context, listen: false).logout();
                        // Redirection sécurisée en utilisant notre référence sauvegardée
                        navigator.pushAndRemoveUntil(
                        MaterialPageRoute(
                          builder: (_) => const EcranDeBienvenu(),
                        ),
                        (route) => false,
                      );

                      } catch (e) {
                        // Afficher une snackbar d'erreur
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Erreur lors de la déconnexion.'),
                            ),
                          );
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: KademiColors.erreur,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text(
                      'Déconnexion',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _labelRole(RoleUtilisateur role) {
    switch (role) {
      case RoleUtilisateur.etudiant:
        return 'Étudiant';
      case RoleUtilisateur.delegue:
        return 'Délégué de classe';
      case RoleUtilisateur.association:
        return 'Association';
      case RoleUtilisateur.admin:
        return 'Administrateur';
    }
  }
}

// ─── Item de la liste paramètres ─────────────────────────────
class _SettingsItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color couleur;
  final String? sousTitre;
  final VoidCallback onTap;

  const _SettingsItem({
    required this.icon,
    required this.label,
    required this.couleur,
    required this.onTap,
    this.sousTitre,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          children: [
            // Icône dans bulle
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: couleur.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 20, color: couleur),
            ),
            const SizedBox(width: 14),

            // Label + sous-titre
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: KademiColors.textePrincipal,
                    ),
                  ),
                  if (sousTitre != null)
                    Text(
                      sousTitre!,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11,
                        color: KademiColors.texteSecondaire,
                      ),
                    ),
                ],
              ),
            ),

            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: KademiColors.texteSecondaire,
            ),
          ],
        ),
      ),
    );
  }
}
