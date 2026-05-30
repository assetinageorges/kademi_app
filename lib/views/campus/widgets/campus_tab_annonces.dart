// lib/views/campus/widgets/campus_tab_annonces.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/modeles/annonce_model.dart';
import 'package:kademi_app/data/providers/auth_provider.dart';
import 'package:kademi_app/data/providers/campus_provider.dart';
import 'package:kademi_app/views/widgets-reutile/annonce_card.dart';
import 'package:provider/provider.dart';
import 'annonce_detail_sheet.dart';

class CampusTabAnnonces extends StatelessWidget {
  const CampusTabAnnonces({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer2<CampusProvider, AuthProvider>(
      builder: (context, campus, auth, _) {
        if (campus.chargementAnnonces) {
          return const _AnnoncesSkeleton();
        }

        if (campus.erreurAnnonces != null) {
          return _ErreurAnnonces(
            message: campus.erreurAnnonces!,
            onRetry: () {
              final user = auth.currentUser;
              if (user != null) campus.rafraichir(user);
            },
          );
        }

        return RefreshIndicator(
          color: KademiColors.bleuProfond,
          onRefresh: () async {
            final user = auth.currentUser;
            if (user != null) await campus.rafraichir(user);
          },
          child: CustomScrollView(
            slivers: [
              // ── Chips de filtre ──────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(0, 14, 0, 10),
                  child: _FiltreChips(
                    filtreActif: campus.filtreAnnonce,
                    onFiltrer: campus.filtrerAnnonces,
                  ),
                ),
              ),

              // ── Compteur ─────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: Text(
                    '${campus.annoncesFiltrees.length} annonce${campus.annoncesFiltrees.length > 1 ? 's' : ''}',
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      color: KademiColors.texteSecondaire,
                    ),
                  ),
                ),
              ),

              // ── Liste ou vide ─────────────────────────
              if (campus.annoncesFiltrees.isEmpty)
                const SliverFillRemaining(child: _AnnoncesVide())
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, i) {
                        final annonce = campus.annoncesFiltrees[i];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: GestureDetector(
                            onTap: () => AnnonceDetailSheet.afficher(
                              context,
                              annonce,
                            ),
                            child: AnnonceCard(annonce: annonce),
                          ),
                        );
                      },
                      childCount: campus.annoncesFiltrees.length,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

// ─── Chips de filtre ─────────────────────────────────────────
class _FiltreChips extends StatelessWidget {
  final TypeAnnonce? filtreActif;
  final void Function(TypeAnnonce?) onFiltrer;

  const _FiltreChips({
    required this.filtreActif,
    required this.onFiltrer,
  });

  @override
  Widget build(BuildContext context) {
    final filtres = [
      (null, 'Toutes', Icons.apps_rounded, KademiColors.bleuProfond),
      (TypeAnnonce.urgent, 'Urgent', Icons.warning_amber_rounded,
          const Color(0xFFDC2626)),
      (TypeAnnonce.document, 'Document', Icons.description_rounded,
          const Color(0xFF2563EB)),
      (TypeAnnonce.rappel, 'Rappel', Icons.notifications_rounded,
          const Color(0xFFD97706)),
    ];

    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: filtres.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final (type, label, icon, couleur) = filtres[i];
          final actif = filtreActif == type;

          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              onFiltrer(type);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: actif ? couleur : Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: actif
                        ? couleur.withOpacity(0.3)
                        : const Color(0x0A000000),
                    blurRadius: actif ? 8 : 4,
                    offset: Offset(0, actif ? 3 : 1),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon,
                      size: 13,
                      color: actif
                          ? Colors.white
                          : KademiColors.texteSecondaire),
                  const SizedBox(width: 5),
                  Text(
                    label,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      fontWeight: actif
                          ? FontWeight.w600
                          : FontWeight.w400,
                      color: actif
                          ? Colors.white
                          : KademiColors.texteSecondaire,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ─── État vide ────────────────────────────────────────────────
class _AnnoncesVide extends StatelessWidget {
  const _AnnoncesVide();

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
            child: const Icon(
              Icons.campaign_outlined,
              size: 34,
              color: KademiColors.bleuMoyen,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Aucune annonce',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: KademiColors.textePrincipal,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Les annonces de ton délégué\napparaîtront ici.',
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

// ─── État erreur ─────────────────────────────────────────────
class _ErreurAnnonces extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErreurAnnonces({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.wifi_off_rounded,
              size: 48, color: KademiColors.bleuMoyen),
          const SizedBox(height: 12),
          Text(
            message,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              color: KademiColors.texteSecondaire,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text('Réessayer',
                style: TextStyle(
                    fontFamily: 'Poppins', fontWeight: FontWeight.w600)),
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
}

// ─── Skeleton ────────────────────────────────────────────────
class _AnnoncesSkeleton extends StatefulWidget {
  const _AnnoncesSkeleton();

  @override
  State<_AnnoncesSkeleton> createState() => _AnnoncesSkeletonState();
}

class _AnnoncesSkeletonState extends State<_AnnoncesSkeleton>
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
          itemCount: 4,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (_, i) => Container(
            height: 120,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: shimmer,
                    borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(16)),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                          height: 10,
                          width: 80,
                          decoration: BoxDecoration(
                              color: shimmer,
                              borderRadius: BorderRadius.circular(4))),
                      const SizedBox(height: 10),
                      Container(
                          height: 14,
                          width: double.infinity,
                          decoration: BoxDecoration(
                              color: shimmer,
                              borderRadius: BorderRadius.circular(4))),
                      const SizedBox(height: 6),
                      Container(
                          height: 12,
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