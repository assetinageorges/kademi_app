import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';

import 'package:kademi_app/views/feed/widgets/commentaires_post_sheet.dart';

/// Barre d'actions en bas de chaque PostCard.
/// Le bouton like a une animation scale + couleur animée.
class PostActionBar extends StatefulWidget {
  final int likesCount;
  final int commentairesCount;
  final bool estAime;
  final String postId;      
  final String postAuteurId;
  final VoidCallback onLike;
  final VoidCallback onComment;
  final VoidCallback onShare;
  final VoidCallback onSave;
  final bool estSauvegarde;

  const PostActionBar({
    super.key,
    required this.likesCount,
    required this.commentairesCount,
    required this.estAime,
    required this.postId,        
    required this.postAuteurId,
    required this.onLike,
    required this.onComment,
    required this.onShare,
    required this.onSave,
    this.estSauvegarde = false,
  });

  @override
  State<PostActionBar> createState() => _PostActionBarState();
}

class _PostActionBarState extends State<PostActionBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _heartCtrl;
  late Animation<double> _heartScale;

  @override
  void initState() {
    super.initState();
    _heartCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _heartScale = TweenSequence([
      TweenSequenceItem(
        tween: Tween(
          begin: 1.0,
          end: 1.4,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 50,
      ),
      TweenSequenceItem(
        tween: Tween(
          begin: 1.4,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.elasticOut)),
        weight: 50,
      ),
    ]).animate(_heartCtrl);
  }

  @override
  void dispose() {
    _heartCtrl.dispose();
    super.dispose();
  }

  void _handleLike() {
    HapticFeedback.lightImpact();
    _heartCtrl.forward(from: 0);
    widget.onLike();
  }

  @override
  Widget build(BuildContext context) {
    final int totalLikes = widget.likesCount + (widget.estAime ? 1 : 0);

    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 2),
      child: Row(
        children: [
          // ── Like ──────────────────────────────────────
          _LikeButton(
            count: totalLikes,
            estAime: widget.estAime,
            scale: _heartScale,
            onTap: _handleLike,
          ),

          const SizedBox(width: 2),

          // ── Commentaire ───────────────────────────────
          _ActionBtn(
            icon: Icons.mode_comment_outlined,
            iconActif: Icons.mode_comment_rounded,
            label: widget.commentairesCount > 0
                ? '${widget.commentairesCount}'
                : null,
            actif: false,
            couleurActif: KademiColors.bleuCyan,
            onTap: () => CommentairesPostSheet.afficher(
              context,
              postId: widget.postId,
              postAuteurId: widget.postAuteurId,
            ),
          ),

          const SizedBox(width: 2),

          // ── Partager ──────────────────────────────────
          // _ActionBtn(
          //   icon: Icons.reply_rounded,
          //   actif: false,
          //   couleurActif: KademiColors.bleuMoyen,
          //   onTap: widget.onShare,
          //   miroir: true,
          // ),
          const Spacer(),

          // ── Sauvegarder ───────────────────────────────
          _ActionBtn(
            icon: Icons.bookmark_border_rounded,
            iconActif: Icons.bookmark_rounded,
            actif: widget.estSauvegarde,
            couleurActif: KademiColors.bleuProfond,
            onTap: widget.onSave,
          ),
        ],
      ),
    );
  }
}

// ── Bouton like avec animation scale ────────────────────────
class _LikeButton extends StatelessWidget {
  final int count;
  final bool estAime;
  final Animation<double> scale;
  final VoidCallback onTap;

  const _LikeButton({
    required this.count,
    required this.estAime,
    required this.scale,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ScaleTransition(
              scale: scale,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                transitionBuilder: (child, anim) =>
                    ScaleTransition(scale: anim, child: child),
                child: Icon(
                  estAime
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  key: ValueKey(estAime),
                  size: 20,
                  color: estAime
                      ? const Color(0xFFEF4444)
                      : KademiColors.texteSecondaire,
                ),
              ),
            ),
            if (count > 0) ...[
              const SizedBox(width: 4),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Text(
                  '$count',
                  key: ValueKey(count),
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: estAime
                        ? const Color(0xFFEF4444)
                        : KademiColors.texteSecondaire,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Bouton action générique ──────────────────────────────────
class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final IconData? iconActif;
  final String? label;
  final bool actif;
  final Color couleurActif;
  final VoidCallback onTap;
  final bool miroir;

  const _ActionBtn({
    required this.icon,
    required this.actif,
    required this.couleurActif,
    required this.onTap,
    this.iconActif,
    this.label,
    this.miroir = false,
  });

  @override
  Widget build(BuildContext context) {
    final IconData icone = actif ? (iconActif ?? icon) : icon;
    final Color couleur = actif ? couleurActif : KademiColors.texteSecondaire;

    Widget iconWidget = Icon(icone, size: 20, color: couleur);
    if (miroir) {
      iconWidget = Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()..scale(-1.0, 1.0),
        child: iconWidget,
      );
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            iconWidget,
            if (label != null) ...[
              const SizedBox(width: 4),
              Text(
                label!,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: couleur,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
