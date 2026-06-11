// lib/views/messages/widgets/conversation_tile.dart
import 'package:flutter/material.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/modeles/conversation_model.dart';

class ConversationTile extends StatelessWidget {
  final ConversationModel conv;
  final String monId;
  final VoidCallback onTap;

  const ConversationTile({
    super.key,
    required this.conv,
    required this.monId,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final nom = conv.nomAffiche(monId);
    final initiales = conv.initiales(monId);
    final aDesNonLus = conv.nonLus > 0;

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            // ── Avatar ───────────────────────────────────
            _Avatar(conv: conv, initiales: initiales, monId: monId),
            const SizedBox(width: 12),

            // ── Contenu ──────────────────────────────────
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          nom,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 14,
                            fontWeight: aDesNonLus
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: KademiColors.textePrincipal,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _formatTemps(conv.derniereActivite),
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 11,
                          color: aDesNonLus
                              ? KademiColors.bleuProfond
                              : KademiColors.texteSecondaire,
                          fontWeight: aDesNonLus
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          conv.dernierMessage ?? 'Démarrer la conversation',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 12,
                            color: aDesNonLus
                                ? KademiColors.textePrincipal
                                : KademiColors.texteSecondaire,
                            fontWeight: aDesNonLus
                                ? FontWeight.w500
                                : FontWeight.w400,
                          ),
                        ),
                      ),
                      if (aDesNonLus)
                        Container(
                          margin: const EdgeInsets.only(left: 8),
                          width: 20,
                          height: 20,
                          decoration: const BoxDecoration(
                            color: KademiColors.bleuProfond,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              conv.nonLus > 9 ? '9+' : '${conv.nonLus}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      if (conv.dernierExpediteurId == monId)
                        Padding(
                          padding: const EdgeInsets.only(left: 4),
                          child: Icon(
                            conv.dernierMessageLu
                                ? Icons
                                      .done_all_rounded // double coche bleue
                                : Icons.done_rounded, // simple coche grise
                            size: 14,
                            color: conv.dernierMessageLu
                                ? Colors.lightBlueAccent
                                : KademiColors.texteSecondaire,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTemps(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inMinutes < 60) return '${diff.inMinutes}min';
    if (diff.inHours < 24) return '${diff.inHours}h';
    if (diff.inDays == 1) return 'Hier';
    if (diff.inDays < 7) return '${diff.inDays}j';
    return '${date.day}/${date.month}';
  }
}

// ─── Avatar conversation ──────────────────────────────────────
class _Avatar extends StatelessWidget {
  final ConversationModel conv;
  final String initiales;
  final String monId;

  const _Avatar({
    required this.conv,
    required this.initiales,
    required this.monId,
  });

  @override
  Widget build(BuildContext context) {
    // Couleur selon le type
    final couleur = conv.estClasse
        ? const Color(0xFFD97706)
        : conv.estGroupe
        ? const Color(0xFF7C3AED)
        : KademiColors.bleuProfond;

    final photo =
        conv.photoUrl ??
        (conv.estDirect
            ? conv.membres
                  .firstWhere(
                    (m) => m.userId != monId,
                    orElse: () => conv.membres.isNotEmpty
                        ? conv.membres.first
                        : MembreModel(
                            conversationId: conv.id,
                            userId: '',
                            userNom: '',
                          ),
                  )
                  .userPhoto
            : null);

    return Stack(
      children: [
        CircleAvatar(
          radius: 26,
          backgroundColor: couleur,
          backgroundImage: photo != null ? NetworkImage(photo) : null,
          child: photo == null
              ? Text(
                  initiales,
                  style: const TextStyle(
                    color: Colors.white,
                    fontFamily: 'Poppins',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                )
              : null,
        ),
        // Badge type
        Positioned(
          bottom: 0,
          right: 0,
          child: Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: couleur,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 1.5),
            ),
            child: Icon(
              conv.estClasse
                  ? Icons.school_rounded
                  : conv.estGroupe
                  ? Icons.group_rounded
                  : Icons.person_rounded,
              size: 8,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}
