// lib/views/campus/widgets/campus_tab_evenements.dart
import 'package:flutter/material.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/providers/auth_provider.dart';
import 'package:kademi_app/data/providers/campus_provider.dart';
import 'package:provider/provider.dart';
import 'evenement_card.dart';

class CampusTabEvenements extends StatelessWidget {
  const CampusTabEvenements({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer2<CampusProvider, AuthProvider>(
      builder: (context, campus, auth, _) {
        if (campus.chargementEvenements) {
          return const _EvenementsSkeleton();
        }

        if (campus.erreurEvenements != null) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.wifi_off_rounded,
                    size: 48, color: KademiColors.bleuMoyen),
                const SizedBox(height: 12),
                Text(campus.erreurEvenements!,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      color: KademiColors.texteSecondaire,
                    )),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () {
                    final user = auth.currentUser;
                    if (user != null) campus.rafraichir(user);
                  },
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('Réessayer',
                      style: TextStyle(fontFamily: 'Poppins')),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: KademiColors.bleuProfond,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ),
          );
        }

        final aVenir = campus.evenementsAVenir;
        final passes = campus.evenementsPasses;

        if (aVenir.isEmpty && passes.isEmpty) {
          return const _EvenementsVide();
        }

        return RefreshIndicator(
          color: KademiColors.bleuProfond,
          onRefresh: () async {
            final user = auth.currentUser;
            if (user != null) await campus.rafraichir(user);
          },
          child: CustomScrollView(
            slivers: [
              // ── À venir ──────────────────────────────
              if (aVenir.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: _SectionTitre(
                    titre: 'À venir',
                    count: aVenir.length,
                    couleur: KademiColors.bleuProfond,
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (_, i) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: EvenementCard(evenement: aVenir[i]),
                      ),
                      childCount: aVenir.length,
                    ),
                  ),
                ),
              ],

              // ── Passés ───────────────────────────────
              if (passes.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: _SectionTitre(
                    titre: 'Événements passés',
                    count: passes.length,
                    couleur: KademiColors.texteSecondaire,
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (_, i) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Opacity(
                          opacity: 0.6,
                          child: EvenementCard(evenement: passes[i]),
                        ),
                      ),
                      childCount: passes.length,
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _SectionTitre extends StatelessWidget {
  final String titre;
  final int count;
  final Color couleur;

  const _SectionTitre({
    required this.titre,
    required this.count,
    required this.couleur,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
      child: Row(
        children: [
          Text(
            titre,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: couleur,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: couleur.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$count',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: couleur,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EvenementsVide extends StatelessWidget {
  const _EvenementsVide();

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
            child: const Icon(Icons.celebration_outlined,
                size: 34, color: KademiColors.bleuMoyen),
          ),
          const SizedBox(height: 16),
          const Text('Aucun événement',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: KademiColors.textePrincipal,
              )),
          const SizedBox(height: 6),
          const Text(
            'Les événements des associations\napparaîtront ici.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              color: KademiColors.texteSecondaire,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}

class _EvenementsSkeleton extends StatefulWidget {
  const _EvenementsSkeleton();

  @override
  State<_EvenementsSkeleton> createState() => _EvenementsSkeletonState();
}

class _EvenementsSkeletonState extends State<_EvenementsSkeleton>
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
          padding: const EdgeInsets.all(16),
          itemCount: 3,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (_, i) => Container(
            height: 260,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                // Affiche skeleton
                Container(
                  height: 110,
                  decoration: BoxDecoration(
                    color: shimmer,
                    borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(18)),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                          height: 14, width: 200,
                          decoration: BoxDecoration(color: shimmer,
                              borderRadius: BorderRadius.circular(4))),
                      const SizedBox(height: 10),
                      Container(
                          height: 10, width: 120,
                          decoration: BoxDecoration(color: shimmer,
                              borderRadius: BorderRadius.circular(4))),
                      const SizedBox(height: 8),
                      Container(
                          height: 10, width: 160,
                          decoration: BoxDecoration(color: shimmer,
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