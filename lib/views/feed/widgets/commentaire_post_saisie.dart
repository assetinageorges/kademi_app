// lib/views/feed/widgets/commentaire_post_saisie.dart
import 'package:flutter/material.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/modeles/commentaire_post_model.dart';
import 'package:kademi_app/data/providers/auth_provider.dart';
import 'package:kademi_app/data/providers/commentaire_post_provider.dart';
import 'package:provider/provider.dart';

class CommentairePostSaisie extends StatefulWidget {
  final String postId;
  final CommentairePostModel? replyTo;
  final VoidCallback onEnvoye;

  const CommentairePostSaisie({
    super.key,
    required this.postId,
    this.replyTo,
    required this.onEnvoye,
  });

  @override
  State<CommentairePostSaisie> createState() => _CommentairePostSaisieState();
}

class _CommentairePostSaisieState extends State<CommentairePostSaisie> {
  final TextEditingController _ctrl = TextEditingController();
  bool _enCours = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _envoyer() async {
    final texte = _ctrl.text.trim();
    if (texte.isEmpty || _enCours) return;

    final auth = context.read<AuthProvider>();
    final user = auth.currentUser;
    if (user == null) return;

    setState(() => _enCours = true);

    try {
      await context.read<CommentairePostProvider>().ajouter(
            postId:      widget.postId,
            auteurId:    user.id,
            contenu:     texte,
            replyTo:     widget.replyTo?.id,
          );

      _ctrl.clear();
      widget.onEnvoye();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Impossible d\'envoyer le commentaire'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _enCours = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        8,
        16,
        MediaQuery.of(context).viewInsets.bottom + 12,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: KademiColors.separateur, width: 0.8),
        ),
      ),
      child: Row(
        children: [
          // Avatar utilisateur connecté
          Consumer<AuthProvider>(
            builder: (_, auth, __) {
              final user = auth.currentUser;
              final initiales = user?.name.trim().split(' ')
                      .take(2).map((p) => p[0]).join().toUpperCase() ?? '?';
              return CircleAvatar(
                radius: 18,
                backgroundColor: KademiColors.bleuProfond,
                child: ClipOval(
                  child: user?.photoUrl != null
                      ? Image.network(
                          user!.photoUrl!,
                          width: 36,
                          height: 36,
                          fit: BoxFit.cover,
                        )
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
            },
          ),

          const SizedBox(width: 10),

          // Champ de saisie
          Expanded(
            child: TextField(
              controller: _ctrl,
              maxLines: null,
              maxLength: 500,
              textCapitalization: TextCapitalization.sentences,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                color: KademiColors.textePrincipal,
              ),
              decoration: InputDecoration(
                hintText: widget.replyTo != null
                    ? 'Répondre à ${widget.replyTo!.auteurNom}...'
                    : 'Ajouter un commentaire...',
                hintStyle: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  color: KademiColors.texteSecondaire,
                ),
                border: InputBorder.none,
                counterText: '',
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                filled: true,
                fillColor: KademiColors.fondChamp,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: const BorderSide(
                    color: KademiColors.bleuProfond,
                    width: 1.2,
                  ),
                ),
              ),
              onSubmitted: (_) => _envoyer(),
            ),
          ),

          const SizedBox(width: 8),

          // Bouton envoyer
          GestureDetector(
            onTap: _envoyer,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: KademiColors.bleuProfond,
                shape: BoxShape.circle,
              ),
              child: _enCours
                  ? const Padding(
                      padding: EdgeInsets.all(10),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(
                      Icons.send_rounded,
                      size: 18,
                      color: Colors.white,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}