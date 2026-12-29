// lib/views/messages/widgets/menu_conversation.dart
import 'package:flutter/material.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/modeles/conversation_model.dart';

import '../gestion_demandes_adhesion_screen.dart';

enum _ActionMenu { demandes }

/// Menu ⋮ de l'en-tête d'une conversation.
/// Isolé ici pour ne pas alourdir ConversationScreen.
/// N'affiche rien tant qu'aucune action n'est disponible pour l'utilisateur.
class MenuConversation extends StatelessWidget {
  const MenuConversation({
    super.key,
    required this.conversation,
    required this.monId,
  });

  final ConversationModel conversation;
  final String monId;

  bool get _peutGererDemandes =>
      conversation.creePar == monId &&
      conversation.estCommunaute &&
      !conversation.estAdhesionLibre;

  @override
  Widget build(BuildContext context) {
    if (!_peutGererDemandes) return const SizedBox.shrink();

    return PopupMenuButton<_ActionMenu>(
      tooltip: 'Plus d\'options',
      icon: const Icon(
        Icons.more_vert_rounded,
        color: KademiColors.bleuProfond,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      onSelected: (action) {
        switch (action) {
          case _ActionMenu.demandes:
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => GestionDemandesAdhesionScreen(
                  conversation: conversation,
                  monId: monId,
                ),
              ),
            );
        }
      },
      itemBuilder: (_) => const [
        PopupMenuItem(
          value: _ActionMenu.demandes,
          height: 48,
          child: Row(
            children: [
              Icon(Icons.how_to_reg_rounded, size: 20),
              SizedBox(width: 10),
              Text(
                'Demandes d\'adhésion',
                style: TextStyle(fontFamily: 'Poppins', fontSize: 13),
              ),
            ],
          ),
        ),
      ],
    );
  }
}