// views/widgets-reutile/post_card.dart
import 'package:flutter/material.dart';

import 'package:kademi_app/views/profile/profile_screen.dart';
import 'package:kademi_app/views/widgets-reutile/bouton_suivre.dart';

import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/modeles/post_model.dart';
import 'package:kademi_app/data/modeles/user_model.dart';
import 'package:provider/provider.dart';
import 'package:kademi_app/data/providers/auth_provider.dart';
import 'package:kademi_app/data/providers/suivi_provider.dart';
import 'widgets/post_avatar.dart';
import 'widgets/post_badge_role.dart';
import 'widgets/post_action_bar.dart';

class PostCard extends StatefulWidget {
  final PostModel post;
  final RoleUtilisateur roleAuteur;
  final VoidCallback onLike;

  const PostCard({
    super.key,
    required this.post,
    required this.roleAuteur,
    required this.onLike,
  });

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  bool _aime = false;
  bool _sauvegarde = false;
  bool _texteExpande = false;

  // Seuil au-delà duquel on tronque le texte
  static const int _limiteCaracteres = 180;

  @override
  Widget build(BuildContext context) {
    final bool texteLong = widget.post.contenu.length > _limiteCaracteres;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: KademiColors.separateur, width: 0.8),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06012169),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── En-tête : avatar + nom + badge + menu ──────
          _buildHeader(),

          // ── Chip public cible ──────────────────────────
          if (widget.post.publicCible != null)
            _buildPublicCibleChip(widget.post.publicCible!),

          // ── Contenu texte (expandable) ─────────────────
          _buildContenu(texteLong),

          // ── Image optionnelle ──────────────────────────
          if (widget.post.imageUrl != null) _buildImage(),

          // ── Séparateur fin ─────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Divider(
              height: 1,
              thickness: 0.5,
              color: KademiColors.separateur,
            ),
          ),

          // ── Barre d'actions ────────────────────────────
          PostActionBar(
            likesCount: widget.post.likesCount,
            commentairesCount: widget.post.commentairesCount,
            estAime: _aime,
            postId: widget.post.id,
            postAuteurId: widget.post.auteurId,
            estSauvegarde: _sauvegarde,
            onLike: () {
              setState(() => _aime = !_aime);
              widget.onLike();
            },
            onComment: () {},
            onShare: () {},
            onSave: () => setState(() => _sauvegarde = !_sauvegarde),
          ),
        ],
      ),
    );
  }

  // ─── EN-TÊTE ─────────────────────────────────────────────
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 8, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Avatar
          PostAvatar(
            photoUrl: widget.post.auteurPhotoUrl,
            nom: widget.post.auteurNom,
            role: widget.roleAuteur,
            radius: 21,
          ),
          const SizedBox(width: 10),

          // Nom + badge + heure
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Ligne nom + badge rôle
                GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ProfileScreen(
                        utilisateur: UserModel(
                          id: widget.post.auteurId,
                          name: widget.post.auteurNom,
                          photoUrl: widget.post.auteurPhotoUrl,
                          email: '',
                          university: '',
                          domaine: '',
                          departement: '',
                          role: RoleUtilisateur.values.firstWhere(
                            (e) => e.name == widget.post.roleAuteur,
                            orElse: () => RoleUtilisateur.etudiant,
                          ),
                        ),
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          widget.post.auteurNom,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: KademiColors.textePrincipal,
                          ),
                        ),
                      ),

                      if (widget.roleAuteur != RoleUtilisateur.etudiant) ...[
                        const SizedBox(width: 6),
                        PostBadgeRole(role: widget.roleAuteur),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          // Bouton suivre (si ce n'est pas l'utilisateur connecté)
          Consumer2<AuthProvider, SuiviProvider>(
            builder: (_, auth, suivi, __) {
              final monId = auth.currentUser?.id ?? '';
              if (widget.post.auteurId == monId) return const SizedBox.shrink();
              return BoutonSuivre(
                cibleId: widget.post.auteurId,
                compact: true, // ← juste l'icône
              );
            },
          ),
          SizedBox(width: 4),
          // Menu contextuel
          _MenuBtn(post: widget.post),
        ],
      ),
    );
  }

  // ─── CHIP PUBLIC CIBLE ────────────────────────────────────
  Widget _buildPublicCibleChip(String publicCible) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: KademiColors.bleuProfond.withOpacity(0.07),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: KademiColors.bleuProfond.withOpacity(0.15),
                width: 0.8,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.group_rounded,
                  size: 10,
                  color: KademiColors.bleuProfond,
                ),
                const SizedBox(width: 4),
                Text(
                  publicCible,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: KademiColors.bleuProfond,
                  ),
                ),

                const SizedBox(width: 4),
                // Heure relative
                Text(
                  _formatTemps(widget.post.createdAt),
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 8,
                    color: KademiColors.texteSecondaire,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── CONTENU TEXTE ────────────────────────────────────────
  Widget _buildContenu(bool texteLong) {
    final String texteAffiche = texteLong && !_texteExpande
        ? '${widget.post.contenu.substring(0, _limiteCaracteres)}…'
        : widget.post.contenu;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            texteAffiche,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              height: 1.65,
              color: KademiColors.textePrincipal,
            ),
          ),
          if (texteLong) ...[
            const SizedBox(height: 4),
            GestureDetector(
              onTap: () => setState(() => _texteExpande = !_texteExpande),
              child: Text(
                _texteExpande ? 'Voir moins' : 'Voir plus',
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: KademiColors.bleuCyan,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ─── IMAGE ────────────────────────────────────────────────
  Widget _buildImage() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 500),
          child: Image.network(
            widget.post.imageUrl!,
            width: double.infinity,
            fit: BoxFit.fitWidth,
            // ── Placeholder pendant le chargement ───────
            loadingBuilder: (context, child, loadingProgress) {
              if (loadingProgress == null) return child;
              return Container(
                height: 500,
                decoration: BoxDecoration(
                  color: KademiColors.fondChamp,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: CircularProgressIndicator(
                    value: loadingProgress.expectedTotalBytes != null
                        ? loadingProgress.cumulativeBytesLoaded /
                              loadingProgress.expectedTotalBytes!
                        : null,
                    color: KademiColors.bleuProfond,
                    strokeWidth: 2,
                  ),
                ),
              );
            },
            // ── État erreur image ────────────────────────
            errorBuilder: (context, error, stackTrace) => Container(
              height: 500,
              decoration: BoxDecoration(
                color: KademiColors.fondChamp,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Center(
                child: Icon(
                  Icons.broken_image_outlined,
                  color: KademiColors.bleuMoyen,
                  size: 32,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ─── FORMAT TEMPS ─────────────────────────────────────────
  String _formatTemps(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inSeconds < 60) return 'À l\'instant';
    if (diff.inMinutes < 60) return 'il y a ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'il y a ${diff.inHours}h';
    if (diff.inDays == 1) return 'hier';
    if (diff.inDays < 7) return 'il y a ${diff.inDays}j';
    // Date complète au-delà de 7j
    return '${date.day}/${date.month}/${date.year}';
  }
}

// ─── BOUTON MENU CONTEXTUEL ───────────────────────────────────
class _MenuBtn extends StatelessWidget {
  final PostModel post;

  const _MenuBtn({required this.post});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      icon: const Icon(
        Icons.more_horiz_rounded,
        size: 20,
        color: KademiColors.texteSecondaire,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      elevation: 4,
      shadowColor: const Color(0x20000000),
      color: Colors.white,
      offset: const Offset(0, 8),
      itemBuilder: (_) => [
        _menuItem('Signaler', Icons.flag_outlined, KademiColors.erreur),
        _menuItem(
          'Copier le texte',
          Icons.copy_outlined,
          KademiColors.textePrincipal,
        ),
        _menuItem(
          'Partager',
          Icons.share_outlined,
          KademiColors.textePrincipal,
        ),
      ],
      onSelected: (val) {
        // TODO: gérer les actions menu
      },
    );
  }

  PopupMenuItem<String> _menuItem(String label, IconData icon, Color color) {
    return PopupMenuItem(
      value: label,
      height: 42,
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 10),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              color: color,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
