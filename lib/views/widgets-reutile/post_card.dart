// views/widgets-reutile/post_card.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/modeles/post_model.dart';
import 'package:kademi_app/data/modeles/user_model.dart';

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

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: KademiColors.separateur, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 10, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Avatar avec badge rôle ───────────────
                _buildAvatar(),
                const SizedBox(width: 10),

                // ── Nom + meta ───────────────────────────
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            widget.post.auteurNom,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: KademiColors.bleuProfond,
                            ),
                          ),
                          if (widget.roleAuteur == RoleUtilisateur.delegue) ...[
                            const SizedBox(width: 4),
                            Icon(Icons.verified,
                                size: 15, color: Colors.amber.shade600),
                            const SizedBox(width: 4),
                            _buildBadgeRole("Délégué",
                                bg: const Color(0xFFFFF9E6),
                                texte: const Color(0xFF92400E),
                                border: const Color(0xFFFCD34D)),
                          ],
                          if (widget.roleAuteur ==
                              RoleUtilisateur.association) ...[
                            const SizedBox(width: 4),
                            _buildBadgeRole("Association",
                                bg: const Color(0xFFE1F5EE),
                                texte: const Color(0xFF085041),
                                border: const Color(0xFF5DCAA5)),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _formatTemps(widget.post.createdAt),
                        style: const TextStyle(
                          fontFamily: "Poppins",
                          fontSize: 11,
                          color: KademiColors.bleuMoyen,
                        ),
                      ),
                    ],
                  ),
                ),

                // ── Menu ─────────────────────────────────
                IconButton(
                  onPressed: () {},
                  icon: const Icon(Icons.more_horiz,
                      size: 20, color: KademiColors.bleuMoyen),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
          ),

          // ── Contenu texte ────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
            child: Text(
              widget.post.contenu,
              style: const TextStyle(
                fontFamily: "Poppins",
                fontSize: 13,
                height: 1.6,
                color: KademiColors.bleuProfond,
              ),
            ),
          ),

          // ── Image optionnelle ────────────────────────
          if (widget.post.imageUrl != null) ...[
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(
                  widget.post.imageUrl!,
                  width: double.infinity,
                  height: 180,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ],

          // ── Actions ───────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 8, 6, 6),
            child: Row(
              children: [
                _buildActionBtn(
                  icon: _aime ? Icons.favorite : Icons.favorite_border,
                  label: "${widget.post.likesCount + (_aime ? 1 : 0)}",
                  couleur: _aime ? Colors.red : KademiColors.bleuMoyen,
                  onTap: () { setState(() => _aime = !_aime);
                  widget.onLike();
                  }
                ),
                _buildActionBtn(
                  icon: Icons.chat_bubble_outline,
                  label: "${widget.post.commentairesCount}",
                  couleur: KademiColors.bleuMoyen,
                  onTap: () {},
                ),
                _buildActionBtn(
                  icon: Icons.share_outlined,
                  couleur: KademiColors.bleuMoyen,
                  onTap: () {},
                ),
                const Spacer(),
                _buildActionBtn(
                  icon: Icons.bookmark_border,
                  couleur: KademiColors.bleuMoyen,
                  onTap: () {},
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar() {
    final initiales = widget.post.auteurNom.isNotEmpty
        ? widget.post.auteurNom.substring(0, 2).toUpperCase()
        : "??";

    return Stack(
      clipBehavior: Clip.none,
      children: [
        CircleAvatar(
          radius: 20,
          backgroundColor: KademiColors.bleuProfond,
          backgroundImage: widget.post.auteurPhotoUrl != null
              ? NetworkImage(widget.post.auteurPhotoUrl!)
              : null,
          child: widget.post.auteurPhotoUrl == null
              ? Text(initiales,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600))
              : null,
        ),
        if (widget.roleAuteur == RoleUtilisateur.delegue)
          Positioned(
            bottom: -2,
            right: -2,
            child: Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: Colors.amber.shade400,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              child: const Icon(Icons.verified,
                  size: 9, color: Colors.white),
            ),
          ),
        if (widget.roleAuteur == RoleUtilisateur.association)
          Positioned(
            bottom: -2,
            right: -2,
            child: Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: const Color(0xFF1D9E75),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              child: const Icon(Icons.groups,
                  size: 9, color: Colors.white),
            ),
          ),
      ],
    );
  }

  Widget _buildBadgeRole(String label,
      {required Color bg,
      required Color texte,
      required Color border}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: border, width: 0.5),
      ),
      child: Text(label,
          style: TextStyle(
              fontFamily: "Poppins",
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: texte)),
    );
  }

  Widget _buildActionBtn({
    required IconData icon,
    String? label,
    required Color couleur,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          children: [
            Icon(icon, size: 20, color: couleur),
            if (label != null) ...[
              const SizedBox(width: 4),
              Text(label,
                  style: TextStyle(
                      fontFamily: "Poppins",
                      fontSize: 12,
                      color: couleur)),
            ],
          ],
        ),
      ),
    );
  }

  String _formatTemps(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 60) return "il y a ${diff.inMinutes} min";
    if (diff.inHours < 24) return "il y a ${diff.inHours}h";
    if (diff.inDays == 1) return "hier";
    return "il y a ${diff.inDays}j";
  }
}