// views/profile/profile_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/modeles/user_model.dart';
import 'package:kademi_app/data/providers/auth_provider.dart';
import 'package:kademi_app/data/providers/feed_provider.dart';
import 'package:kademi_app/data/providers/suivi_provider.dart';
import 'package:kademi_app/views/widgets-reutile/bouton_suivre.dart';
import 'package:kademi_app/views/widgets-reutile/post_card/post_card.dart';
import 'package:provider/provider.dart';

import 'widgets/profile_settings_sheet.dart';
import 'widgets/profile_detail_item.dart';

// Hauteur totale du bandeau de couverture (zone image)
const double _hauteurCouverture = 136;
// Hauteur totale de l'avatar (cercle blanc + photo)
const double _hauteurAvatar = 78;
// Chevauchement souhaité de l'avatar sur le bandeau
const double _chevauchementAvatar = 44;

class ProfileScreen extends StatefulWidget {
  final UserModel? utilisateur;

  const ProfileScreen({super.key, this.utilisateur});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final ScrollController _scrollCtrl = ScrollController();
  UserModel? _profilComplet;

  final ValueNotifier<double> _scrollOffsetNotifier = ValueNotifier(0.0);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _scrollCtrl.addListener(() {
      if (_scrollCtrl.hasClients) {
        _scrollOffsetNotifier.value = _scrollCtrl.offset;
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final userId =
          widget.utilisateur?.id ??
          context.read<AuthProvider>().currentUser?.id;
      if (userId != null) {
        await context.read<FeedProvider>().chargerPostsUtilisateur(userId);

        final suivi = context.read<SuiviProvider>();
        suivi.chargerAbonnes(userId);
        suivi.chargerAbonnements(userId);
        suivi.verifierSiAbonne(userId);

        // Recharger le profil complet si vient d'un PostCard (profil partiel)
        if (widget.utilisateur != null &&
            widget.utilisateur!.university.isEmpty) {
          try {
            final data = await Supabase.instance.client
                .from('profiles')
                .select()
                .eq('id', userId)
                .single();
            if (mounted) {
              setState(() => _profilComplet = UserModel.fromMap(data));
            }
          } catch (e) {
            debugPrint('Erreur chargement profil complet : $e');
          }
        }
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _scrollCtrl.dispose();
    _scrollOffsetNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Écoute uniquement les changements d'authentification globale au sommet
    return Consumer<AuthProvider>(
      builder: (context, auth, _) {
        final user = _profilComplet ?? widget.utilisateur ?? auth.currentUser;
        final estMonProfil =
            widget.utilisateur == null ||
            widget.utilisateur?.id == auth.currentUser?.id;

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
              controller: _scrollCtrl,
              headerSliverBuilder: (_, innerScrolled) => [
                _buildSliverAppBar(user, estMonProfil),
                _buildSliverCouvertureEtProfil(user, estMonProfil),
                _buildSliverTabBar(),
              ],
              body: TabBarView(
                controller: _tabController,
                children: [
                  _OngletPublications(user: user, estMonProfil: estMonProfil),
                  _OngletDetails(user: user),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ── AppBar : uniquement retour + menu, épinglée, transparente ──
  // Le bandeau de couverture n'est plus ici : il vit dans le même
  // sliver que l'avatar pour éviter le clipping entre slivers.
  Widget _buildSliverAppBar(UserModel user, bool estMonProfil) {
    return SliverAppBar(
      pinned: true,
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      leading: Padding(
        padding: const EdgeInsets.all(8),
        child: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.3),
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
      actions: [
        if (estMonProfil)
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: GestureDetector(
              onTap: () => ProfileSettingsSheet.afficher(context, user),
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.3),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.more_horiz_rounded,
                  size: 20,
                  color: Colors.white,
                ),
              ),
            ),
          ),
      ],
    );
  }

  // ── Couverture (image) + avatar + infos profil — UN SEUL sliver ──
  // Fusionnés dans le même arbre de rendu pour que l'avatar puisse
  // déborder par-dessus la couverture sans être coupé (clipping).
  Widget _buildSliverCouvertureEtProfil(UserModel user, bool estMonProfil) {
    return SliverToBoxAdapter(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Bandeau image de couverture ──
              _CouvertureProfil(user: user, estMonProfil: estMonProfil),

              // ── Zone blanche : avatar (espace réservé) + infos ──
              Container(
                color: Colors.white,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Espace réservé sous l'avatar qui déborde au-dessus
                    SizedBox(
                      height: _hauteurAvatar - _chevauchementAvatar,
                    ),
                    const SizedBox(height: 8),

                    // ── Boutons à droite ─────────────────────────
                    Padding(
                      padding: const EdgeInsets.only(right: 20),
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: estMonProfil
                            ? _BoutonModifier(onTap: () {})
                            : Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  BoutonSuivre(cibleId: user.id),
                                  const SizedBox(width: 8),
                                  _BoutonMessage(userId: user.id),
                                ],
                              ),
                      ),
                    ),

                    // ── Nom + badge — aligné à gauche ────────────
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              user.name,
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: KademiColors.textePrincipal,
                                letterSpacing: -0.5,
                              ),
                            ),
                          ),
                          if (user.role != RoleUtilisateur.etudiant) ...[
                            const SizedBox(width: 8),
                            _BadgeVerifie(role: user.role),
                          ],
                        ],
                      ),
                    ),

                    // ── @handle ──────────────────────────────────
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Text(
                        '@${user.name.toLowerCase().replaceAll(' ', '.')}',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          color: KademiColors.texteSecondaire,
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),

                    // ── Chips niveau · domaine · université ──────
                    if (user.niveau != null && user.niveau!.isNotEmpty)
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Row(
                          children: [
                            _ChipInfo(
                              icon: Icons.layers_rounded,
                              label: user.niveau!,
                              couleur: KademiColors.bleuProfond,
                            ),
                            const SizedBox(width: 6),
                            _ChipInfo(
                              icon: Icons.category_rounded,
                              label: user.domaine,
                              couleur: const Color(0xFF059669),
                            ),
                            const SizedBox(width: 6),
                            _ChipInfo(
                              icon: Icons.school_rounded,
                              label: user.university,
                              couleur: KademiColors.bleuCyan,
                            ),
                          ],
                        ),
                      ),

                    const SizedBox(height: 16),

                    // ── Stats — alignées à gauche comme LinkedIn ─
                    Consumer<SuiviProvider>(
                      builder: (context, suivi, _) {
                        final nbPosts = context
                            .read<FeedProvider>()
                            .posts
                            .where((p) => p.auteurId == user.id)
                            .length;

                        return Padding(
                          padding:
                              const EdgeInsets.symmetric(horizontal: 20),
                          child: Row(
                            children: [
                              _StatColonne(
                                valeur: '$nbPosts',
                                label: 'Publications',
                                onTap: null,
                              ),
                              _diviseurStats(),
                              _StatColonne(
                                valeur: '${suivi.nombreAbonnes}',
                                label: 'Abonnés',
                                onTap: () => _afficherListeSuivis(
                                  context,
                                  titre: 'Abonnés',
                                  items: suivi.abonnes
                                      .map(
                                        (s) => (
                                          id: s.profilAssocie?.id ??
                                              s.abonneId,
                                          nom: s.profilAssocie?.nom ??
                                              s.nomUtilisateur ??
                                              '',
                                          photo: s.profilAssocie?.photoUrl ??
                                              s.photoUrl,
                                        ),
                                      )
                                      .toList(),
                                ),
                              ),
                              _diviseurStats(),
                              _StatColonne(
                                valeur: '${suivi.nombreAbonnements}',
                                label: 'Abonnements',
                                onTap: () => _afficherListeSuivis(
                                  context,
                                  titre: 'Abonnements',
                                  items: suivi.abonnements
                                      .map(
                                        (s) => (
                                          id: s.profilAssocie?.id ??
                                              s.cibleId,
                                          nom: s.profilAssocie?.nom ??
                                              s.nomUtilisateur ??
                                              '',
                                          photo: s.profilAssocie?.photoUrl ??
                                              s.photoUrl,
                                        ),
                                      )
                                      .toList(),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ],
          ),

          // ── Avatar — même arbre de rendu, chevauche librement ──
          Positioned(
            top: _hauteurCouverture - _chevauchementAvatar,
            left: 20,
            child: _AvatarProfil(user: user, estMonProfil: estMonProfil),
          ),
        ],
      ),
    );
  }

  Widget _diviseurStats() => Container(
    width: 1,
    height: 32,
    margin: const EdgeInsets.symmetric(horizontal: 20),
    color: KademiColors.separateur,
  );

  Widget _buildSliverTabBar() {
    return SliverPersistentHeader(
      pinned: true,
      delegate: _TabBarDelegate(
        TabBar(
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
    );
  }

  void _afficherListeSuivis(
    BuildContext context, {
    required String titre,
    required List<({String id, String nom, String? photo})>
    items, // ← id ajouté
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _BottomSheetSuivis(titre: titre, items: items),
    );
  }
}

// ════════════════════════════════════════════════════════════
// COUVERTURE — image réseau avec fallback asset par défaut
// ════════════════════════════════════════════════════════════
class _CouvertureProfil extends StatelessWidget {
  final UserModel user;
  final bool estMonProfil;

  const _CouvertureProfil({required this.user, required this.estMonProfil});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _hauteurCouverture,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // ── Fond de sécurité pendant le chargement ──
          Container(color: KademiColors.bleuProfond),

          // ── Image de couverture (réseau) ou asset par défaut ──
          user.couvertureUrl != null && user.couvertureUrl!.isNotEmpty
              ? Image.network(
                  user.couvertureUrl!,
                  fit: BoxFit.cover,
                  loadingBuilder: (_, child, progress) {
                    if (progress == null) return child;
                    return Container(color: KademiColors.bleuProfond);
                  },
                  errorBuilder: (_, __, ___) => Image.asset(
                    'assets/images/couverture_defaut.jpg',
                    fit: BoxFit.cover,
                  ),
                )
              : Image.asset(
                  'assets/images/couverture_defaut.jpg',
                  fit: BoxFit.cover,
                ),

          // ── Léger voile pour garder les boutons retour/menu lisibles ──
          Container(color: Colors.black.withOpacity(0.15)),

          // ── Bouton modifier la couverture — seulement sur son propre profil ──
          // ⚠️ Décalé à top: 56 (option 1) pour ne pas chevaucher le
          // bouton "..." du SliverAppBar, positionné plus haut (top: ~8-12).
          if (estMonProfil)
            Positioned(
              top: 56,
              right: 12,
              child: Consumer<AuthProvider>(
                builder: (ctx, auth, _) => GestureDetector(
                  onTap: () async {
                    try {
                      await auth.updateCoverPhoto();
                    } catch (e) {
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(
                            content: Text('$e'),
                            backgroundColor: KademiColors.erreur,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    }
                  },
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.35),
                      shape: BoxShape.circle,
                    ),
                    child: auth.isLoading
                        ? const Padding(
                            padding: EdgeInsets.all(8),
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(
                            Icons.edit_rounded,
                            size: 18,
                            color: Colors.white,
                          ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════
// AVATAR
// ════════════════════════════════════════════════════════════
class _AvatarProfil extends StatelessWidget {
  final UserModel user;
  final bool estMonProfil;
  const _AvatarProfil({required this.user, required this.estMonProfil});

  String get _initiales {
    final parts = user.name.trim().split(' ');
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    final n = user.name.trim();
    return n.substring(0, n.length >= 2 ? 2 : 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 78,
      height: 78,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.12),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: CircleAvatar(
              radius: 36,
              backgroundColor: KademiColors.bleuProfond,
              child: ClipOval(
                child: user.photoUrl != null
                    ? Image.network(
                        user.photoUrl!,
                        width: 72,
                        height: 72,
                        fit: BoxFit.cover,
                        loadingBuilder: (_, child, progress) {
                          if (progress == null) return child;
                          return Container(
                            width: 72,
                            height: 72,
                            color: KademiColors.bleuProfond,
                            child: const Center(
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            ),
                          );
                        },
                        errorBuilder: (_, __, ___) => Text(
                          _initiales,
                          style: const TextStyle(
                            color: Colors.white,
                            fontFamily: 'Poppins',
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      )
                    : Text(
                        _initiales,
                        style: const TextStyle(
                          color: Colors.white,
                          fontFamily: 'Poppins',
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ),
          ),
          if (estMonProfil)
            Positioned(
              bottom: 0,
              right: 0,
              child: Consumer<AuthProvider>(
                builder: (ctx, auth, _) => GestureDetector(
                  onTap: () async {
                    try {
                      await auth.updateProfilePhoto();
                    } catch (e) {
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(
                            content: Text('$e'),
                            backgroundColor: KademiColors.erreur,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    }
                  },
                  child: Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: KademiColors.bleuProfond,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: auth.isLoading
                        ? const Padding(
                            padding: EdgeInsets.all(4),
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(
                            Icons.camera_alt_rounded,
                            size: 12,
                            color: Colors.white,
                          ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════
// BADGE VÉRIFIÉ
// ════════════════════════════════════════════════════════════
class _BadgeVerifie extends StatelessWidget {
  final RoleUtilisateur role;
  const _BadgeVerifie({required this.role});

  @override
  Widget build(BuildContext context) {
    if (role == RoleUtilisateur.delegue) {
      return _puce(
        Icons.star_rounded,
        'Délégué',
        const Color(0xFFD97706),
        const Color(0xFFFFF8E1),
        const Color(0xFFFCD34D),
      );
    }
    if (role == RoleUtilisateur.association) {
      return _puce(
        Icons.groups_rounded,
        'Association',
        const Color(0xFF059669),
        const Color(0xFFE1F5EE),
        const Color(0xFF5DCAA5),
      );
    }
    if (role == RoleUtilisateur.admin) {
      return _puce(
        Icons.shield_rounded,
        'Admin',
        const Color(0xFF7C3AED),
        const Color(0xFFF3E8FF),
        const Color(0xFFD8B4FE),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _puce(IconData icon, String label, Color ic, Color bg, Color border) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border, width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: ic),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: ic,
            ),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════
// STATS COLONNE
// ════════════════════════════════════════════════════════════
class _StatColonne extends StatelessWidget {
  final String valeur;
  final String label;
  final VoidCallback? onTap;

  const _StatColonne({required this.valeur, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            valeur,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: KademiColors.textePrincipal,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11,
              color: onTap != null
                  ? KademiColors.bleuProfond
                  : KademiColors.texteSecondaire,
              fontWeight: onTap != null ? FontWeight.w500 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════
// BOUTONS ACTION
// ════════════════════════════════════════════════════════════
class _BoutonModifier extends StatelessWidget {
  final VoidCallback onTap;
  const _BoutonModifier({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: KademiColors.separateur, width: 1.2),
          boxShadow: const [
            BoxShadow(
              color: Color(0x08000000),
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.edit_outlined,
              size: 15,
              color: KademiColors.bleuProfond,
            ),
            SizedBox(width: 6),
            Text(
              'Modifier',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: KademiColors.bleuProfond,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChipInfo extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color couleur;

  const _ChipInfo({
    required this.icon,
    required this.label,
    required this.couleur,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: couleur.withOpacity(0.07),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: couleur.withOpacity(0.18), width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: couleur),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: couleur,
            ),
          ),
        ],
      ),
    );
  }
}

class _BoutonMessage extends StatelessWidget {
  final String userId;
  const _BoutonMessage({required this.userId});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {},
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: KademiColors.fondChamp,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: KademiColors.separateur, width: 1.2),
        ),
        child: const Icon(
          Icons.send_rounded,
          size: 17,
          color: KademiColors.bleuProfond,
        ),
      ),
    );
  }
}

// _TabBarDelegate — ajouter un fond blanc et une bordure basse
class _TabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  const _TabBarDelegate(this.tabBar);

  @override
  Widget build(_, __, ___) => Container(
    color: Colors.white,
    child: Column(
      children: [
        tabBar,
        Container(height: 0.8, color: KademiColors.separateur),
      ],
    ),
  );

  @override
  double get maxExtent => tabBar.preferredSize.height + 0.8;

  @override
  double get minExtent => tabBar.preferredSize.height + 0.8;

  @override
  bool shouldRebuild(_) => false;
}

// ════════════════════════════════════════════════════════════
// ONGLET PUBLICATIONS (Optimisé via Consumer ciblé)
// ════════════════════════════════════════════════════════════
class _OngletPublications extends StatelessWidget {
  final UserModel user;
  final bool estMonProfil;

  const _OngletPublications({required this.user, required this.estMonProfil});

  @override
  Widget build(BuildContext context) {
    return Consumer<FeedProvider>(
      builder: (_, feed, __) {
        // Le filtrage s'exécute uniquement si le feed global change, pas au scroll
        final mesPosts = feed.posts
            .where((p) => p.auteurId == user.id)
            .toList();

        if (mesPosts.isEmpty) {
          return _VidePublications(estMonProfil: estMonProfil);
        }

        return ListView.separated(
          key: const PageStorageKey('profile_publications_list'),
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 100),
          itemCount: mesPosts.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (_, i) {
            final post = mesPosts[i];
            return PostCard(
              post: post,
              roleAuteur: user.role,
              onLike: () => feed.toggleLike(
                post.id,
                context.read<AuthProvider>().currentUser?.id ?? '',
              ),
            );
          },
        );
      },
    );
  }
}

class _VidePublications extends StatelessWidget {
  final bool estMonProfil;
  const _VidePublications({required this.estMonProfil});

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
            Text(
              estMonProfil
                  ? 'Aucune publication'
                  : 'Pas encore de publications',
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: KademiColors.textePrincipal,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              estMonProfil
                  ? 'Appuie sur + pour partager\nquelque chose avec ta promo.'
                  : 'Cet étudiant n\'a pas encore\npartagé de publications.',
              textAlign: TextAlign.center,
              style: const TextStyle(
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
      key: const PageStorageKey('profile_details_list'),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 100),
      children: [
        _SectionDetails(
          titre: 'Informations académiques',
          items: [
            ProfileDetailItem(
              icon: Icons.school_rounded,
              titre: 'Université',
              contenu: user.university,
              couleurIcone: KademiColors.bleuProfond,
            ),
            ProfileDetailItem(
              icon: Icons.layers_rounded,
              titre: 'Niveau',
              contenu: user.niveau ?? 'Non défini',
              couleurIcone: KademiColors.bleuCyan,
            ),
            ProfileDetailItem(
              icon: Icons.schema_rounded,
              titre: 'Département',
              contenu: user.departement,
              couleurIcone: const Color(0xFF7C3AED),
            ),
            ProfileDetailItem(
              icon: Icons.category_rounded,
              titre: 'Domaine',
              contenu: user.domaine,
              couleurIcone: const Color(0xFF059669),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _SectionDetails(
          titre: 'Compte',
          items: [
            ProfileDetailItem(
              icon: Icons.badge_rounded,
              titre: 'Rôle',
              contenu: _labelRole(user.role),
              couleurIcone: KademiColors.avertissement,
            ),
            ProfileDetailItem(
              icon: Icons.alternate_email_rounded,
              titre: 'Email',
              contenu: user.email,
              couleurIcone: KademiColors.texteSecondaire,
            ),
          ],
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

class _SectionDetails extends StatelessWidget {
  final String titre;
  final List<Widget> items;
  const _SectionDetails({required this.titre, required this.items});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 10),
          child: Text(
            titre,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: KademiColors.texteSecondaire,
              letterSpacing: 0.5,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: KademiColors.separateur, width: 0.8),
          ),
          child: Column(
            children: items
                .asMap()
                .entries
                .map(
                  (e) => Column(
                    children: [
                      e.value,
                      if (e.key < items.length - 1)
                        const Divider(
                          height: 1,
                          indent: 52,
                          color: KademiColors.separateur,
                        ),
                    ],
                  ),
                )
                .toList(),
          ),
        ),
      ],
    );
  }
}

// ════════════════════════════════════════════════════════════
// MODAL DE VISUALISATION DES SUIVIS
// ════════════════════════════════════════════════════════════
class _BottomSheetSuivis extends StatelessWidget {
  final String titre;
  final List<({String id, String nom, String? photo})> items;
  const _BottomSheetSuivis({required this.titre, required this.items});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.6,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 4),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: KademiColors.separateur,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Row(
              children: [
                Text(
                  titre,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: KademiColors.textePrincipal,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: KademiColors.bleuProfond.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${items.length}',
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: KademiColors.bleuProfond,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: KademiColors.separateur),
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: Text(
                      'Aucun $titre pour l\'instant',
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 13,
                        color: KademiColors.texteSecondaire,
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (_, i) {
                      final item = items[i];
                      final initiales = item.nom
                          .trim()
                          .split(' ')
                          .take(2)
                          .map((p) => p.isNotEmpty ? p[0] : '')
                          .join()
                          .toUpperCase();

                      return Row(
                        children: [
                          // ── Avatar + Nom — cliquables, naviguent vers le profil ──
                          Expanded(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                Navigator.pop(context); // ferme le bottom sheet
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => ProfileScreen(
                                      utilisateur: UserModel(
                                        id: item.id,
                                        name: item.nom,
                                        photoUrl: item.photo,
                                        email: '',
                                        university: '', // rechargé dans ProfileScreen
                                        domaine: '',
                                        departement: '',
                                      ),
                                    ),
                                  ),
                                );
                              },
                              child: Row(
                                children: [
                                  // Avatar
                                  CircleAvatar(
                                    radius: 24,
                                    backgroundColor: KademiColors.bleuProfond,
                                    child: ClipOval(
                                      child: item.photo != null
                                          ? Image.network(
                                              item.photo!,
                                              width: 48,
                                              height: 48,
                                              fit: BoxFit.cover,
                                              errorBuilder: (_, __, ___) => Text(
                                                initiales,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontFamily: 'Poppins',
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            )
                                          : Text(
                                              initiales,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontFamily: 'Poppins',
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),

                                  // Nom
                                  Expanded(
                                    child: Text(
                                      item.nom,
                                      style: const TextStyle(
                                        fontFamily: 'Poppins',
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: KademiColors.textePrincipal,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          // ← Bouton Suivre — masqué sur son propre profil
                          // (en dehors du GestureDetector pour ne pas déclencher
                          // la navigation quand on appuie dessus)
                          Consumer<AuthProvider>(
                            builder: (_, auth, __) {
                              final monId = auth.currentUser?.id ?? '';
                              if (item.id == monId) {
                                return const SizedBox.shrink();
                              }
                              return BoutonSuivre(
                                cibleId: item.id, // ← vrai ID
                                compact: true,
                              );
                            },
                          ),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}