// lib/views/messages/widgets/community_card.dart
import 'package:flutter/material.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/modeles/conversation_model.dart';

class CommunityCard extends StatelessWidget {
  final ConversationModel conv;
  final VoidCallback onTap;

  const CommunityCard({
    super.key,
    required this.conv,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final couleur = conv.estClasse
        ? const Color(0xFFD97706)
        : const Color(0xFF7C3AED);

    final aDesNonLus = conv.nonLus > 0;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: KademiColors.separateur, width: 0.8),
          boxShadow: const [
            BoxShadow(
              color: Color(0x06012169),
              blurRadius: 10,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Ligne icône + nom + badge type ──────────
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _IconeGroupe(conv: conv, couleur: couleur),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              conv.nom ?? 'Sans nom',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: KademiColors.textePrincipal,
                              ),
                            ),
                          ),
                          if (aDesNonLus)
                            Container(
                              width: 8,
                              height: 8,
                              margin: const EdgeInsets.only(left: 6),
                              decoration: const BoxDecoration(
                                color: KademiColors.bleuProfond,
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      _ChipType(estClasse: conv.estClasse, couleur: couleur),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // ── Description ─────────────────────────────
            Text(
              (conv.description != null && conv.description!.trim().isNotEmpty)
                  ? conv.description!
                  : 'Aucune description pour le moment.',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12.5,
                height: 1.5,
                color: (conv.description != null &&
                        conv.description!.trim().isNotEmpty)
                    ? KademiColors.texteSecondaire
                    : KademiColors.texteSecondaire.withOpacity(0.6),
                fontStyle: (conv.description == null ||
                        conv.description!.trim().isEmpty)
                    ? FontStyle.italic
                    : FontStyle.normal,
              ),
            ),

            const SizedBox(height: 12),
            Divider(height: 1, color: KademiColors.separateur.withOpacity(0.6)),
            const SizedBox(height: 10),

            // ── Footer : membres + dernière activité ────
            Row(
              children: [
                _StackAvatars(conv: conv, couleur: couleur),
                const SizedBox(width: 8),
                Text(
                  '${conv.membresCount} membre${conv.membresCount > 1 ? 's' : ''}',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: KademiColors.textePrincipal,
                  ),
                ),
                const Spacer(),
                if (conv.dernierMessage != null)
                  Flexible(
                    child: Text(
                      conv.dernierMessage!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11,
                        color: KademiColors.texteSecondaire,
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
}

// ─── Icône/photo du groupe (carré arrondi, style image de référence) ──
class _IconeGroupe extends StatelessWidget {
  final ConversationModel conv;
  final Color couleur;

  const _IconeGroupe({required this.conv, required this.couleur});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: couleur.withOpacity(0.12),
        borderRadius: BorderRadius.circular(14),
        image: conv.photoUrl != null
            ? DecorationImage(
                image: NetworkImage(conv.photoUrl!),
                fit: BoxFit.cover,
              )
            : null,
      ),
      child: conv.photoUrl == null
          ? Icon(
              conv.estClasse ? Icons.school_rounded : Icons.diversity_3_rounded,
              color: couleur,
              size: 22,
            )
          : null,
    );
  }
}

// ─── Chip "Classe officielle" / "Association" ─────────────────
class _ChipType extends StatelessWidget {
  final bool estClasse;
  final Color couleur;

  const _ChipType({required this.estClasse, required this.couleur});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: couleur.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (estClasse) ...[
            Icon(Icons.verified_rounded, size: 11, color: couleur),
            const SizedBox(width: 3),
          ],
          Text(
            estClasse ? 'Classe officielle' : 'Association',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: couleur,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Stack d'avatars superposés (style image de référence) ────
class _StackAvatars extends StatelessWidget {
  final ConversationModel conv;
  final Color couleur;

  const _StackAvatars({required this.conv, required this.couleur});

  @override
  Widget build(BuildContext context) {
    // Aperçu limité à 3 avatars visibles + reste en overlay chiffré
    final apercu = conv.membresApercu.take(3).toList();
    if (apercu.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: 24,
      width: 24.0 + (apercu.length - 1) * 14.0,
      child: Stack(
        children: List.generate(apercu.length, (i) {
          return Positioned(
            left: i * 14.0,
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              child: CircleAvatar(
                radius: 12,
                backgroundColor: couleur,
                backgroundImage: apercu[i] != null
                    ? NetworkImage(apercu[i]!)
                    : null,
              ),
            ),
          );
        }),
      ),
    );
  }
}