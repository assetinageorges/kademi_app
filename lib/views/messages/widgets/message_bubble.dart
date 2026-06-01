// lib/views/messages/widgets/message_bubble.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/modeles/message_model.dart';

class MessageBubble extends StatelessWidget {
  final MessageModel message;
  final bool estMoi;
  final bool afficherAvatar;
  final bool afficherNom;
  final MessageModel? replyMessage;
  final void Function(MessageModel) onReply;
  final void Function(MessageModel) onSupprimer;

  const MessageBubble({
    super.key,
    required this.message,
    required this.estMoi,
    required this.onReply,
    required this.onSupprimer,
    this.afficherAvatar = true,
    this.afficherNom = false,
    this.replyMessage,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPress: () => _afficherActions(context),
      child: Padding(
        padding: EdgeInsets.only(
          left: estMoi ? 60 : 8,
          right: estMoi ? 8 : 60,
          bottom: 3,
        ),
        child: Row(
          mainAxisAlignment:
              estMoi ? MainAxisAlignment.end : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // Avatar (autres seulement)
            if (!estMoi) ...[
              afficherAvatar
                  ? _AvatarExpediteur(message: message)
                  : const SizedBox(width: 32),
              const SizedBox(width: 6),
            ],

            // Bulle
            Flexible(
              child: Column(
                crossAxisAlignment: estMoi
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                children: [
                  // Nom (groupes seulement)
                  if (!estMoi && afficherNom)
                    Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 2),
                      child: Text(
                        message.expediteurNom,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: KademiColors.bleuProfond,
                        ),
                      ),
                    ),

                  // Bulle principale
                  _Bulle(
                    message: message,
                    estMoi: estMoi,
                    replyMessage: replyMessage,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _afficherActions(BuildContext context) {
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _ActionsSheet(
        message: message,
        estMoi: estMoi,
        onReply: () {
          Navigator.pop(context);
          onReply(message);
        },
        onCopier: () {
          if (message.contenu != null) {
            Clipboard.setData(ClipboardData(text: message.contenu!));
          }
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Message copié',
                  style: TextStyle(fontFamily: 'Poppins')),
              behavior: SnackBarBehavior.floating,
              duration: Duration(seconds: 1),
            ),
          );
        },
        onSupprimer: () {
          Navigator.pop(context);
          onSupprimer(message);
        },
      ),
    );
  }
}

// ─── Bulle de message ─────────────────────────────────────────
class _Bulle extends StatelessWidget {
  final MessageModel message;
  final bool estMoi;
  final MessageModel? replyMessage;

  const _Bulle({
    required this.message,
    required this.estMoi,
    this.replyMessage,
  });

  @override
  Widget build(BuildContext context) {
    final bgCouleur =
        estMoi ? KademiColors.bleuProfond : Colors.white;
    final textCouleur = estMoi ? Colors.white : KademiColors.textePrincipal;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: bgCouleur,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(16),
          topRight: const Radius.circular(16),
          bottomLeft: Radius.circular(estMoi ? 16 : 4),
          bottomRight: Radius.circular(estMoi ? 4 : 16),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x10000000),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Reply ──────────────────────────────────
          if (message.aReply && replyMessage != null)
            _ReplyPreview(
              replyMessage: replyMessage!,
              estMoi: estMoi,
            ),

          // ── Image ──────────────────────────────────
          if (message.estImage && message.imageUrl != null)
            _ImageMessage(url: message.imageUrl!),

          // ── Texte ──────────────────────────────────
          if (message.contenu != null && message.contenu!.isNotEmpty)
            Text(
              message.contenu!,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 14,
                height: 1.4,
                color: textCouleur,
              ),
            ),

          // ── Heure + statut lu ───────────────────────
          const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                message.heureCourte,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 10,
                  color: estMoi
                      ? Colors.white.withOpacity(0.7)
                      : KademiColors.texteSecondaire,
                ),
              ),
              if (estMoi) ...[
                const SizedBox(width: 4),
                Icon(
                  message.luPar.length > 1
                      ? Icons.done_all_rounded
                      : Icons.done_rounded,
                  size: 13,
                  color: message.luPar.length > 1
                      ? Colors.lightBlueAccent
                      : Colors.white.withOpacity(0.7),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Preview du message cité ──────────────────────────────────
class _ReplyPreview extends StatelessWidget {
  final MessageModel replyMessage;
  final bool estMoi;

  const _ReplyPreview({
    required this.replyMessage,
    required this.estMoi,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: estMoi
            ? Colors.white.withOpacity(0.15)
            : KademiColors.fondChamp,
        borderRadius: BorderRadius.circular(8),
        border: Border(
          left: BorderSide(
            color: estMoi ? Colors.white : KademiColors.bleuProfond,
            width: 3,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            replyMessage.expediteurNom,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: estMoi ? Colors.white : KademiColors.bleuProfond,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            replyMessage.estImage
                ? '📷 Image'
                : replyMessage.contenu ?? '',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11,
              color: estMoi
                  ? Colors.white.withOpacity(0.8)
                  : KademiColors.texteSecondaire,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Image dans un message ────────────────────────────────────
class _ImageMessage extends StatelessWidget {
  final String url;

  const _ImageMessage({required this.url});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.network(
          url,
          width: 220,
          height: 160,
          fit: BoxFit.cover,
          loadingBuilder: (_, child, progress) {
            if (progress == null) return child;
            return Container(
              width: 220,
              height: 160,
              color: KademiColors.fondChamp,
              child: const Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: KademiColors.bleuProfond,
                ),
              ),
            );
          },
          errorBuilder: (_, __, ___) => Container(
            width: 220,
            height: 80,
            color: KademiColors.fondChamp,
            child: const Icon(Icons.broken_image_outlined,
                color: KademiColors.bleuMoyen),
          ),
        ),
      ),
    );
  }
}

// ─── Avatar expéditeur ────────────────────────────────────────
class _AvatarExpediteur extends StatelessWidget {
  final MessageModel message;

  const _AvatarExpediteur({required this.message});

  @override
  Widget build(BuildContext context) {
    final initiales = message.expediteurNom.isNotEmpty
        ? message.expediteurNom
            .trim()
            .split(' ')
            .take(2)
            .map((p) => p[0])
            .join()
            .toUpperCase()
        : '?';

    return CircleAvatar(
      radius: 16,
      backgroundColor: KademiColors.bleuProfond,
      backgroundImage: message.expediteurPhoto != null
          ? NetworkImage(message.expediteurPhoto!)
          : null,
      child: message.expediteurPhoto == null
          ? Text(
              initiales,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            )
          : null,
    );
  }
}

// ─── Sheet actions sur un message ────────────────────────────
class _ActionsSheet extends StatelessWidget {
  final MessageModel message;
  final bool estMoi;
  final VoidCallback onReply;
  final VoidCallback onCopier;
  final VoidCallback onSupprimer;

  const _ActionsSheet({
    required this.message,
    required this.estMoi,
    required this.onReply,
    required this.onCopier,
    required this.onSupprimer,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Aperçu du message
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: KademiColors.fondChamp,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              message.estImage
                  ? '📷 Image'
                  : message.contenu ?? '',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                color: KademiColors.texteSecondaire,
              ),
            ),
          ),
          const SizedBox(height: 12),

          _ActionItem(
            icon: Icons.reply_rounded,
            label: 'Répondre',
            onTap: onReply,
          ),
          if (message.estTexte)
            _ActionItem(
              icon: Icons.copy_rounded,
              label: 'Copier',
              onTap: onCopier,
            ),
          if (estMoi)
            _ActionItem(
              icon: Icons.delete_outline_rounded,
              label: 'Supprimer',
              couleur: KademiColors.erreur,
              onTap: onSupprimer,
            ),
        ],
      ),
    );
  }
}

class _ActionItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color couleur;

  const _ActionItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.couleur = KademiColors.textePrincipal,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: couleur.withOpacity(0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 18, color: couleur),
      ),
      title: Text(
        label,
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: couleur,
        ),
      ),
      onTap: onTap,
      contentPadding: EdgeInsets.zero,
    );
  }
}

// ─── Séparateur de date ───────────────────────────────────────
class DateSeparateur extends StatelessWidget {
  final DateTime date;

  const DateSeparateur({super.key, required this.date});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        children: [
          const Expanded(
              child: Divider(color: KademiColors.separateur)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              _formatDate(date),
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 11,
                color: KademiColors.texteSecondaire,
              ),
            ),
          ),
          const Expanded(
              child: Divider(color: KademiColors.separateur)),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date).inDays;
    if (diff == 0) return "Aujourd'hui";
    if (diff == 1) return 'Hier';
    const mois = [
      'jan', 'fév', 'mar', 'avr', 'mai', 'juin',
      'juil', 'août', 'sep', 'oct', 'nov', 'déc'
    ];
    return '${date.day} ${mois[date.month - 1]} ${date.year}';
  }
}