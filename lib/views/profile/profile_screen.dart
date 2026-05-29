// views/profile/profile_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/modeles/user_model.dart';
import 'package:kademi_app/data/providers/auth_provider.dart';
import 'package:kademi_app/data/providers/feed_provider.dart';
import 'package:kademi_app/views/widgets-reutile/post_card/post_card.dart';
import 'package:provider/provider.dart';

import 'widgets/profile_header.dart';
import 'widgets/profile_stats_bar.dart';
import 'widgets/profile_detail_item.dart';
import 'widgets/profile_settings_sheet.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Use Selector to safely access provider during navigation transitions
    final user = Selector<AuthProvider, UserModel?>(
      selector: (_, auth) => auth.currentUser,
      builder: (_, user, __) {
        if (user == null) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: KademiColors.bleuProfond),
            ),
          );
        }

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.light,
          ),
          child: Scaffold(
            backgroundColor: KademiColors.fondGeneral,
            body: NestedScrollView(
              headerSliverBuilder: (_, __) => [_buildSliverHeader(user)],
              body: TabBarView(
                controller: _tabController,
                children: [
                  _OngletPublications(user: user),
                  _OngletDetails(user: user),
                ],
              ),
            ),
          ),
        );
      },
    );
    return user;
  }

  // ─── SLIVER HEADER ───────────────────────────────────────
  Widget _buildSliverHeader(UserModel user) {
    return SliverAppBar(
      expandedHeight: 430,
      pinned: true,
      floating: false,
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      elevation: 0,
      shadowColor: const Color(0x14000000),

      // ── Bouton retour ──────────────────────────────
      leading: Padding(
        padding: const EdgeInsets.all(8),
        child: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.25),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 18,
              color: Colors.white,
            ),
          ),
        ),
      ),

      // ── Titre condensé (visible quand scroll) ──────
      title: AnimatedOpacity(
        opacity: 1.0,
        duration: const Duration(milliseconds: 200),
        child: Text(
          user.name,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w700,
            fontSize: 16,
            color: KademiColors.textePrincipal,
          ),
        ),
      ),

      // ── Bouton paramètres ──────────────────────────
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: GestureDetector(
            onTap: () => ProfileSettingsSheet.afficher(context, user),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.25),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.more_vert_rounded,
                size: 18,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ],

      // ── Corps expandable ────────────────────────────
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.pin,
        background: Consumer<FeedProvider>(
          builder: (_, feed, __) {
            final nbPosts =
                feed.posts.where((p) => p.auteurId == user.id).length;

            return SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              child: Column(
                children: [
                  // Header : cover + avatar + nom + boutons
                  ProfileHeader(
                    user: user,
                    onParametres: () =>
                        ProfileSettingsSheet.afficher(context, user),
                  ),

                  const SizedBox(height: 5),

                  // Stats bar
                  // ProfileStatsBar(
                  //   nbPublications: '$nbPosts',
                  //   universite: user.university,
                  //   departement: user.departement,
                  // ),

                  // const SizedBox(height: 12),
                ],
              ),
            );
          },
        ),
      ),

      // ── TabBar épinglé ─────────────────────────────
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(46),
        child: Container(
          color: Colors.white,
          child: TabBar(
            controller: _tabController,
            labelColor: KademiColors.bleuProfond,
            unselectedLabelColor: KademiColors.texteSecondaire,
            indicatorColor: KademiColors.bleuProfond,
            indicatorWeight: 2.5,
            indicatorSize: TabBarIndicatorSize.label,
            labelStyle: const TextStyle(
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
            unselectedLabelStyle: const TextStyle(
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w400,
              fontSize: 13,
            ),
            tabs: const [
              Tab(text: 'Publications'),
              Tab(text: 'Détails'),
            ],
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════
// ONGLET PUBLICATIONS
// ════════════════════════════════════════════════════════════
class _OngletPublications extends StatelessWidget {
  final UserModel user;

  const _OngletPublications({required this.user});

  @override
  Widget build(BuildContext context) {
    return Consumer<FeedProvider>(
      builder: (_, feed, __) {
        final mesPosts =
            feed.posts.where((p) => p.auteurId == user.id).toList();

        if (mesPosts.isEmpty) {
          return _VidePublications();
        }

        return ListView.separated(
          padding: const EdgeInsets.all(14),
          itemCount: mesPosts.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (_, i) {
            final post = mesPosts[i];
            return PostCard(
              post: post,
              roleAuteur: user.role,
              onLike: () => feed.toggleLike(post.id, user.id),
            );
          },
        );
      },
    );
  }
}

// ── État vide publications ────────────────────────────────────
class _VidePublications extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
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
                Icons.edit_note_rounded,
                size: 34,
                color: KademiColors.bleuMoyen,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Aucune publication',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: KademiColors.textePrincipal,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Appuie sur + pour partager\nquelque chose avec ta promo.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                color: KademiColors.texteSecondaire,
                height: 1.6,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════
// ONGLET DÉTAILS
// ════════════════════════════════════════════════════════════
class _OngletDetails extends StatelessWidget {
  final UserModel user;

  const _OngletDetails({required this.user});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 40),
      children: [
        ProfileDetailItem(
          icon: Icons.school_rounded,
          titre: 'Université',
          contenu: user.university,
          couleurIcone: KademiColors.bleuProfond,
        ),
        const SizedBox(height: 10),
        ProfileDetailItem(
          icon: Icons.layers_rounded,
          titre: 'Niveau',
          contenu: user.niveau ?? 'Non défini',
          couleurIcone: KademiColors.bleuCyan,
        ),
        const SizedBox(height: 10),
        ProfileDetailItem(
          icon: Icons.schema_rounded,
          titre: 'Département',
          contenu: user.departement,
          couleurIcone: const Color(0xFF7C3AED),
        ),
        const SizedBox(height: 10),
        ProfileDetailItem(
          icon: Icons.category_rounded,
          titre: 'Domaine',
          contenu: user.domaine,
          couleurIcone: const Color(0xFF059669),
        ),
        const SizedBox(height: 10),
        ProfileDetailItem(
          icon: Icons.badge_rounded,
          titre: 'Rôle',
          contenu: _labelRole(user.role),
          couleurIcone: KademiColors.avertissement,
        ),
        const SizedBox(height: 10),
        ProfileDetailItem(
          icon: Icons.alternate_email_rounded,
          titre: 'Email',
          contenu: user.email,
          couleurIcone: KademiColors.texteSecondaire,
        ),
      ],
    );
  }

  String _labelRole(RoleUtilisateur role) {
    switch (role) {
      case RoleUtilisateur.etudiant:
        return 'Étudiant';
      case RoleUtilisateur.delegue:
        return 'Délégué de classe';
      case RoleUtilisateur.association:
        return 'Association';
      case RoleUtilisateur.admin:
        return 'Administrateur';
    }
  }
}