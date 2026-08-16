// lib/views/messages/widgets/messages_etats.dart
import 'package:flutter/material.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';

// ─── En-tête de section (Ma classe / Associations) ────────────
class EnteteSectionConversations extends StatelessWidget {
  final IconData icon;
  final String titre;
  final Color couleur;

  const EnteteSectionConversations({
    super.key,
    required this.icon,
    required this.titre,
    required this.couleur,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(
        children: [
          Icon(icon, size: 16, color: couleur),
          const SizedBox(width: 6),
          Text(
            titre,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: couleur,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── État vide générique (réutilisable pour les onglets) ──────
class EtatVideConversations extends StatelessWidget {
  final IconData icon;
  final String titre;
  final String sousTitre;
  final String labelBouton;
  final VoidCallback onAction;

  const EtatVideConversations({
    super.key,
    required this.icon,
    required this.titre,
    required this.sousTitre,
    required this.labelBouton,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: KademiColors.bleuProfond.withOpacity(0.06),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 34, color: KademiColors.bleuMoyen),
          ),
          const SizedBox(height: 16),
          Text(titre,
              style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: KademiColors.textePrincipal)),
          const SizedBox(height: 6),
          Text(sousTitre,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  color: KademiColors.texteSecondaire,
                  height: 1.6)),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: onAction,
            icon: const Icon(Icons.edit_rounded, size: 16),
            label: Text(labelBouton,
                style: const TextStyle(
                    fontFamily: 'Poppins', fontWeight: FontWeight.w600)),
            style: ElevatedButton.styleFrom(
              backgroundColor: KademiColors.bleuProfond,
              foregroundColor: Colors.white,
              elevation: 0,
              shape:
                  RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Skeleton de chargement ─────────────────────────────────
class ConversationsSkeleton extends StatefulWidget {
  const ConversationsSkeleton({super.key});

  @override
  State<ConversationsSkeleton> createState() => _ConversationsSkeletonState();
}

class _ConversationsSkeletonState extends State<ConversationsSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) {
        final shimmer = Color.lerp(
          const Color(0xFFE8EDF5),
          const Color(0xFFF8FAFC),
          _anim.value,
        )!;
        return ListView.separated(
          itemCount: 6,
          separatorBuilder: (_, __) => const Divider(
              height: 1, indent: 72, color: KademiColors.separateur),
          itemBuilder: (_, i) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                CircleAvatar(radius: 26, backgroundColor: shimmer),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                          height: 12,
                          width: 140,
                          decoration: BoxDecoration(
                              color: shimmer,
                              borderRadius: BorderRadius.circular(4))),
                      const SizedBox(height: 8),
                      Container(
                          height: 10,
                          width: 200,
                          decoration: BoxDecoration(
                              color: shimmer,
                              borderRadius: BorderRadius.circular(4))),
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
}