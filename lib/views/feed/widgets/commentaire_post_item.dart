// lib/views/feed/widgets/commentaire_post_item.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/modeles/commentaire_post_model.dart';
import 'package:kademi_app/data/providers/auth_provider.dart';
import 'package:kademi_app/data/providers/commentaire_post_provider.dart';
import 'package:provider/provider.dart';

class CommentairePostItem extends StatelessWidget {
  final CommentairePostModel commentaire;
  final String postAuteurId;
  final void Function(CommentairePostModel) onReply;

  const CommentairePostItem({
    super.key,
    required this.commentaire,
    required this.postAuteurId,
    required this.onReply,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, auth, _) {
        final monId = auth.currentUser?.id ?? '';
        final estMon = commentaire.auteurId == monId;

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onLongPress: () => _afficherOptions(context, monId),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Avatar ───────────────────────────
                _AvatarCommentaire(
                  nom: commentaire.auteurNom,
                  photoUrl: commentaire.auteurPhoto,
                ),

                const SizedBox(width: 10),

                // ── Contenu ──────────────────────────
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Bulle
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: estMon
                              ? KademiColors.bleuProfond.withOpacity(0.06)
                              : KademiColors.fondChamp,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Nom + badge auteur post
                            Row(
                              children: [
                                Text(
                                  commentaire.auteurNom,
                                  style: const TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: KademiColors.textePrincipal,
                                  ),
                                ),
                                if (commentaire.auteurId == postAuteurId) ...[
                                  const SizedBox(width: 6),
                                  _BadgeAuteur(),
                                ],
                              ],
                            ),

                            // Reply preview
                            if (commentaire.aReply &&
                                commentaire.replyContenu != null) ...[    
                              const SizedBox(height: 6),
                              _ReplyPreviewItem(
                                auteurNom: commentaire.replyAuteurNom ?? '',
                                contenu: commentaire.replyContenu!,
                              ),
                            ],

                            const SizedBox(height: 4),

                            // Contenu
                            Text(
                              commentaire.contenu,
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 13,
                                color: KademiColors.textePrincipal,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 4),

                      // ── Actions ──────────────────
                      Row(
                        children: [
                          Text(
                            commentaire.dateRelative,
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 11,
                              color: KademiColors.texteSecondaire,
                            ),
                          ),
                          if (commentaire.estModifie) ...[
                            const SizedBox(width: 6),
                            const Text(
                              '(modifié)',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 11,
                                fontStyle: FontStyle.italic,
                                color: KademiColors.texteSecondaire,
                              ),
                            ),
                          ],
                          const SizedBox(width: 16),
                          GestureDetector(
                            onTap: () => onReply(commentaire),
                            child: const Text(
                              'Répondre',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: KademiColors.bleuProfond,
                              ),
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
      },
    );
  }

  void _afficherOptions(BuildContext context, String monId) {
    final peutModifier = commentaire.auteurId == monId;
    final peutSupprimer = commentaire.auteurId == monId;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _OptionsCommentaire(
        peutModifier: peutModifier,
        peutSupprimer: peutSupprimer,
        onCopier: () {
          Clipboard.setData(ClipboardData(text: commentaire.contenu));
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Commentaire copié'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        },
        onModifier: () {
          Navigator.pop(context);
          _afficherEdition(context);
        },
        onSupprimer: () {
          Navigator.pop(context);
          context.read<CommentairePostProvider>().supprimer(
            postId: commentaire.postId,
            commentaireId: commentaire.id,
          );
        },
      ),
    );
  }

  void _afficherEdition(BuildContext context) {
    final ctrl = TextEditingController(text: commentaire.contenu);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Modifier le commentaire',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: KademiColors.textePrincipal,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                maxLines: null,
                maxLength: 500,
                autofocus: true,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  color: KademiColors.textePrincipal,
                ),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: KademiColors.fondChamp,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: KademiColors.bleuProfond,
                      width: 1.2,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: KademiColors.bleuProfond,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () async {
                    final texte = ctrl.text.trim();
                    if (texte.isEmpty || texte == commentaire.contenu) {
                      Navigator.pop(context);
                      return;
                    }
                    Navigator.pop(context);
                    await context.read<CommentairePostProvider>().modifier(
                      postId: commentaire.postId,
                      commentaireId: commentaire.id,
                      nouveauContenu: texte,
                    );
                  },
                  child: const Text(
                    'Enregistrer',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Avatar ─────────────────────────────────────────────────────
class _AvatarCommentaire extends StatelessWidget {
  final String nom;
  final String? photoUrl;
  const _AvatarCommentaire({required this.nom, this.photoUrl});

  @override
  Widget build(BuildContext context) {
    final initiales = nom
        .trim()
        .split(' ')
        .take(2)
        .map((p) => p.isNotEmpty ? p[0] : '')
        .join()
        .toUpperCase();

    return CircleAvatar(
      radius: 18,
      backgroundColor: KademiColors.bleuProfond,
      child: ClipOval(
        child: photoUrl != null
            ? Image.network(photoUrl!, width: 36, height: 36, fit: BoxFit.cover)
            : Text(
                initiales,
                style: const TextStyle(
                  color: Colors.white,
                  fontFamily: 'Poppins',
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
      ),
    );
  }
}

// ── Badge auteur du post ───────────────────────────────────────
class _BadgeAuteur extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(
      color: KademiColors.bleuProfond.withOpacity(0.1),
      borderRadius: BorderRadius.circular(8),
    ),
    child: const Text(
      'Auteur',
      style: TextStyle(
        fontFamily: 'Poppins',
        fontSize: 9,
        fontWeight: FontWeight.w700,
        color: KademiColors.bleuProfond,
      ),
    ),
  );
}

// ── Reply preview dans la bulle ────────────────────────────────
class _ReplyPreviewItem extends StatelessWidget {
  final String auteurNom;
  final String contenu;
  const _ReplyPreviewItem({required this.auteurNom, required this.contenu});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(8),
    decoration: BoxDecoration(
      color: KademiColors.bleuProfond.withOpacity(0.05),
      borderRadius: BorderRadius.circular(8),
      border: Border(
        left: BorderSide(
          color: KademiColors.bleuProfond.withOpacity(0.4),
          width: 3,
        ),
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          auteurNom,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: KademiColors.bleuProfond,
          ),
        ),
        Text(
          contenu,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 11,
            color: KademiColors.texteSecondaire,
          ),
        ),
      ],
    ),
  );
}

// ── Options (long press) ───────────────────────────────────────
class _OptionsCommentaire extends StatelessWidget {
  final bool peutModifier;
  final bool peutSupprimer;
  final VoidCallback onCopier;
  final VoidCallback onModifier;
  final VoidCallback onSupprimer;

  const _OptionsCommentaire({
    required this.peutModifier,
    required this.peutSupprimer,
    required this.onCopier,
    required this.onModifier,
    required this.onSupprimer,
  });

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Copier — toujours visible
        ListTile(
          leading: const Icon(
            Icons.copy_rounded,
            color: KademiColors.bleuProfond,
          ),
          title: const Text(
            'Copier',
            style: TextStyle(fontFamily: 'Poppins', fontSize: 14),
          ),
          onTap: onCopier,
        ),

        // Modifier — uniquement mon commentaire
        if (peutModifier) ...[
          const Divider(height: 1, color: KademiColors.separateur),
          ListTile(
            leading: const Icon(
              Icons.edit_outlined,
              color: KademiColors.bleuProfond,
            ),
            title: const Text(
              'Modifier',
              style: TextStyle(fontFamily: 'Poppins', fontSize: 14),
            ),
            onTap: onModifier,
          ),
        ],

        // Supprimer — uniquement mon commentaire
        if (peutSupprimer) ...[
          const Divider(height: 1, color: KademiColors.separateur),
          ListTile(
            leading: const Icon(
              Icons.delete_outline_rounded,
              color: Colors.red,
            ),
            title: const Text(
              'Supprimer',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 14,
                color: Colors.red,
              ),
            ),
            onTap: onSupprimer,
          ),
        ],
      ],
    ),
  );
}
