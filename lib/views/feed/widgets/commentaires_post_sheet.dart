// lib/views/feed/widgets/commentaires_post_sheet.dart
import 'package:flutter/material.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/modeles/commentaire_post_model.dart';
import 'package:kademi_app/data/providers/commentaire_post_provider.dart';
import 'package:provider/provider.dart';
import 'commentaire_post_item.dart';
import 'commentaire_post_saisie.dart';

class CommentairesPostSheet extends StatefulWidget {
  final String postId;
  final String postAuteurId;

  const CommentairesPostSheet({
    super.key,
    required this.postId,
    required this.postAuteurId,
  });

  // Ouvrir depuis n'importe où
  static void afficher(
    BuildContext context, {
    required String postId,
    required String postAuteurId,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CommentairesPostSheet(
        postId: postId,
        postAuteurId: postAuteurId,
      ),
    );
  }

  @override
  State<CommentairesPostSheet> createState() => _CommentairesPostSheetState();
}

class _CommentairesPostSheetState extends State<CommentairesPostSheet> {
  CommentairePostModel? _replyTo;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CommentairePostProvider>().charger(widget.postId);
    });
  }

  @override
  void dispose() {
    context.read<CommentairePostProvider>().desabonner(widget.postId);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // ── Poignée ──────────────────────────────────
          _Poignee(),

          // ── Titre ────────────────────────────────────
          _TitreSheet(postId: widget.postId),

          const Divider(height: 1, color: KademiColors.separateur),

          // ── Liste commentaires ────────────────────────
          Expanded(
            child: _ListeCommentaires(
              postId: widget.postId,
              postAuteurId: widget.postAuteurId,
              onReply: (c) => setState(() => _replyTo = c),
            ),
          ),

          // ── Reply preview ─────────────────────────────
          if (_replyTo != null)
            _ReplyPreview(
              commentaire: _replyTo!,
              onAnnuler: () => setState(() => _replyTo = null),
            ),

          // ── Zone de saisie ────────────────────────────
          CommentairePostSaisie(
            postId: widget.postId,
            replyTo: _replyTo,
            onEnvoye: () => setState(() => _replyTo = null),
          ),
        ],
      ),
    );
  }
}

// ── Poignée ────────────────────────────────────────────────────
class _Poignee extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Center(
        child: Container(
          margin: const EdgeInsets.only(top: 12, bottom: 8),
          width: 40,
          height: 4,
          decoration: BoxDecoration(
            color: KademiColors.separateur,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      );
}

// ── Titre avec compteur ────────────────────────────────────────
class _TitreSheet extends StatelessWidget {
  final String postId;
  const _TitreSheet({required this.postId});

  @override
  Widget build(BuildContext context) {
    return Consumer<CommentairePostProvider>(
      builder: (_, provider, __) {
        final nb = provider.commentaires(postId).length;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Row(
            children: [
              Text(
                '$nb commentaire${nb > 1 ? 's' : ''}',
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: KademiColors.textePrincipal,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ── Liste ──────────────────────────────────────────────────────
class _ListeCommentaires extends StatelessWidget {
  final String postId;
  final String postAuteurId;
  final void Function(CommentairePostModel) onReply;

  const _ListeCommentaires({
    required this.postId,
    required this.postAuteurId,
    required this.onReply,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<CommentairePostProvider>(
      builder: (_, provider, __) {
        if (provider.chargement(postId)) {
          return const Center(
            child: CircularProgressIndicator(
              color: KademiColors.bleuProfond,
              strokeWidth: 2,
            ),
          );
        }

        final liste = provider.commentaires(postId);

        if (liste.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.chat_bubble_outline_rounded,
                  size: 40,
                  color: KademiColors.texteSecondaire.withOpacity(0.4),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Aucun commentaire\nSois le premier à répondre !',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13,
                    color: KademiColors.texteSecondaire,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: liste.length,
          itemBuilder: (_, i) => CommentairePostItem(
            commentaire: liste[i],
            postAuteurId: postAuteurId,
            onReply: onReply,
          ),
        );
      },
    );
  }
}

// ── Preview du reply ───────────────────────────────────────────
class _ReplyPreview extends StatelessWidget {
  final CommentairePostModel commentaire;
  final VoidCallback onAnnuler;

  const _ReplyPreview({
    required this.commentaire,
    required this.onAnnuler,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: KademiColors.fondChamp,
      child: Row(
        children: [
          Container(
            width: 3,
            height: 32,
            decoration: BoxDecoration(
              color: KademiColors.bleuProfond,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  commentaire.auteurNom,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: KademiColors.bleuProfond,
                  ),
                ),
                Text(
                  commentaire.contenu,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    color: KademiColors.texteSecondaire,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: onAnnuler,
            child: const Icon(
              Icons.close_rounded,
              size: 18,
              color: KademiColors.texteSecondaire,
            ),
          ),
        ],
      ),
    );
  }
}