// lib/views/widgets-reutile/creer_publication_sheet.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/modeles/user_model.dart';
import 'package:kademi_app/data/providers/auth_provider.dart';
import 'package:provider/provider.dart';

import 'widgets/sheet_post.dart';
import 'widgets/sheet_annonce.dart';
import 'widgets/sheet_evenement.dart';
import 'widgets/sheet_helpers.dart';

// ─── Types de publication disponibles ────────────────────────
enum _TypePublication { post, annonce, evenement }

// ── Point d'entrée unique ─────────────────────────────────────
//
// Pattern .then() :
//   1. On ouvre _SheetChoix
//   2. L'utilisateur choisit → le sheet se ferme en retournant un type
//   3. .then() est appelé avec ce type — le sheet est COMPLÈTEMENT fermé
//   4. On utilise "context" (toujours valide) pour ouvrir le bon sheet
//
void ouvrirCreerPublication(BuildContext context) {
  final user = context.read<AuthProvider>().currentUser;
  if (user == null) return;

  showModalBottomSheet<_TypePublication>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _SheetChoix(user: user),
  ).then((_TypePublication? type) {
    // Sécurité : si le widget parent est mort entre-temps
    if (type == null || !context.mounted) return;

    Widget sheet;
    switch (type) {
      case _TypePublication.post:
        sheet = SheetPost(user: user);
        break;
      case _TypePublication.annonce:
        sheet = SheetAnnonce(user: user);
        break;
      case _TypePublication.evenement:
        sheet = SheetEvenement(user: user);
        break;
    }

    // ✅ "context" original — toujours valide car le Scaffold est encore là
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => sheet,
    );
  });
}

// ── Menu de choix ─────────────────────────────────────────────
class _SheetChoix extends StatelessWidget {
  final UserModel user;
  const _SheetChoix({required this.user});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SheetPoignee(),
          const SizedBox(height: 20),

          const Text(
            'Que veux-tu publier ?',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: KademiColors.textePrincipal,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Choisis le type de contenu à partager',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              color: KademiColors.texteSecondaire,
            ),
          ),
          const SizedBox(height: 20),

          // ── Publication (tous les rôles) ──────────────
          _ChoixItem(
            icon: Icons.edit_note_rounded,
            couleur: KademiColors.bleuCyan,
            titre: 'Publication',
            sousTitre: 'Partage quelque chose avec le campus',
            // ✅ On retourne simplement le type — pas besoin de context
            onTap: () => Navigator.of(context).pop(_TypePublication.post),
          ),

          // ── Annonce officielle (délégué seulement) ────
          if (user.role == RoleUtilisateur.delegue) ...[
            const SizedBox(height: 10),
            _ChoixItem(
              icon: Icons.campaign_rounded,
              couleur: KademiColors.erreur,
              titre: 'Annonce officielle',
              sousTitre: 'Urgent, document ou rappel pour ta promo',
              badge: 'Délégué',
              onTap: () =>
                  Navigator.of(context).pop(_TypePublication.annonce),
            ),
          ],

          // ── Événement (association seulement) ─────────
          if (user.role == RoleUtilisateur.association) ...[
            const SizedBox(height: 10),
            _ChoixItem(
              icon: Icons.celebration_rounded,
              couleur: const Color(0xFF059669),
              titre: 'Événement',
              sousTitre: 'Soirée, conférence, atelier...',
              badge: 'Association',
              onTap: () =>
                  Navigator.of(context).pop(_TypePublication.evenement),
            ),
          ],
        ],
      ),
    );
  }
}

// ─── Item de choix ────────────────────────────────────────────
class _ChoixItem extends StatelessWidget {
  final IconData icon;
  final Color couleur;
  final String titre;
  final String sousTitre;
  final String? badge;
  final VoidCallback onTap;

  const _ChoixItem({
    required this.icon,
    required this.couleur,
    required this.titre,
    required this.sousTitre,
    required this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: couleur.withOpacity(0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: couleur.withOpacity(0.2)),
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: couleur.withOpacity(0.12),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: couleur, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        titre,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: KademiColors.textePrincipal,
                        ),
                      ),
                      if (badge != null) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: couleur.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            badge!,
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: couleur,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    sousTitre,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      color: KademiColors.texteSecondaire,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 14,
              color: couleur.withOpacity(0.6),
            ),
          ],
        ),
      ),
    );
  }
}