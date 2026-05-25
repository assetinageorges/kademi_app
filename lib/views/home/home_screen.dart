import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:provider/provider.dart';
import '../../data/providers/auth_provider.dart';
import 'package:kademi_app/data/providers/feed_provider.dart';
import '../../data/modeles/annonce_model.dart';
import '../../data/modeles/post_model.dart';
import 'package:kademi_app/views/widgets-reutile/creer_publication_sheet.dart';
import 'package:kademi_app/views/widgets-reutile/post_card/post_card.dart';
import 'package:kademi_app/views/widgets-reutile/annonce_card.dart';
import '../profile/profile_screen.dart';

// ─── Filtre actif du feed ────────────────────────────────
enum FeedFiltre { tout, maPromo, annonces, documents, evenements }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  String? _selectedNiveau;
  int _currentIndex = 0;
  FeedFiltre _filtreActif = FeedFiltre.tout;
  late final AnimationController _fabController;
  late final Animation<double> _fabScale;

  // ─────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();

    _fabController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _fabScale = CurvedAnimation(parent: _fabController, curve: Curves.elasticOut);
    _fabController.forward();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkOnboarding();
      _initialiserFeed();
    });
  }

  @override
  void dispose() {
    _fabController.dispose();
    super.dispose();
  }

  void _checkOnboarding() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final user = authProvider.currentUser;
    if (user != null && (user.niveau == null || user.niveau!.isEmpty)) {
      _showOnboardingDialog(user.name);
    }
  }

  void _initialiserFeed() {
    final user = context.read<AuthProvider>().currentUser;
    if (user != null) {
      context.read<FeedProvider>().initialiser(user);
    }
  }

  // ─── Dialogue onboarding ──────────────────────────────────
  void _showOnboardingDialog(String name) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Consumer<AuthProvider>(
        builder: (context, authProvider, _) {
          final user = authProvider.currentUser;
          return Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Titre avec icône
                  Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: KademiColors.bleuProfond.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.school_outlined,
                          color: KademiColors.bleuProfond,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'Complétez votre profil',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: KademiColors.bleuProfond,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Avatar
                  GestureDetector(
                    onTap: () => authProvider.updateProfilePhoto(),
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(
                              colors: [
                                KademiColors.bleuCyan,
                                KademiColors.bleuProfond,
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                          child: CircleAvatar(
                            radius: 44,
                            backgroundColor: KademiColors.fondChamp,
                            backgroundImage:
                                (user?.photoUrl != null &&
                                    user!.photoUrl!.isNotEmpty)
                                ? NetworkImage(user.photoUrl!)
                                : null,
                            child: (user?.photoUrl == null ||
                                    user!.photoUrl!.isEmpty)
                                ? Text(
                                    user?.name
                                            .substring(0, 1)
                                            .toUpperCase() ??
                                        'K',
                                    style: const TextStyle(
                                      color: KademiColors.bleuProfond,
                                      fontFamily: 'Poppins',
                                      fontWeight: FontWeight.bold,
                                      fontSize: 28,
                                    ),
                                  )
                                : null,
                          ),
                        ),
                        Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: KademiColors.bleuProfond,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: const Icon(
                            Icons.edit,
                            size: 13,
                            color: Colors.white,
                          ),
                        ),
                        if (authProvider.isLoading)
                          const Positioned.fill(
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: KademiColors.bleuCyan,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    name,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                      color: KademiColors.textePrincipal,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Dropdown niveau
                  DropdownButtonFormField<String>(
                    value: _selectedNiveau,
                    decoration: InputDecoration(
                      hintText: 'Sélectionnez votre niveau',
                      hintStyle: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 13,
                        color: KademiColors.texteSecondaire,
                      ),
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
                          width: 1.5,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      prefixIcon: const Icon(
                        Icons.school_outlined,
                        color: KademiColors.bleuMoyen,
                        size: 18,
                      ),
                    ),
                    items: [
                      'Licence 1',
                      'Licence 2',
                      'Licence 3',
                      'Master 1',
                      'Master 2',
                    ]
                        .map(
                          (n) => DropdownMenuItem(
                            value: n,
                            child: Text(
                              n,
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 13,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => _selectedNiveau = v),
                  ),
                  const SizedBox(height: 20),

                  // Bouton confirmer
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: KademiColors.bleuProfond,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      onPressed:
                          _selectedNiveau == null || authProvider.isLoading
                          ? null
                          : () async {
                              try {
                                await authProvider.selectNiveau(
                                  _selectedNiveau!,
                                );
                                if (context.mounted && Navigator.canPop(context)) {
                                  Navigator.pop(context);
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Erreur : ${e.toString()}'),
                                      backgroundColor: KademiColors.erreur,
                                      behavior: SnackBarBehavior.floating,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  );
                                }
                              }
                            },
                      child: authProvider.isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Confirmer',
                              style: TextStyle(
                                color: Colors.white,
                                fontFamily: 'Poppins',
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text(
                      'Plus tard',
                      style: TextStyle(
                        color: KademiColors.texteSecondaire,
                        fontFamily: 'Poppins',
                        fontSize: 13,
                      ),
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

  // ─── BUILD PRINCIPAL ──────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.currentUser;
    final screenWidth = MediaQuery.of(context).size.width;
    final bool isLargeScreen = screenWidth >= 768;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: KademiColors.fondGeneral,

        // ── AppBar ─────────────────────────────────────────
        appBar: _buildAppBar(user),

        // ── Body ───────────────────────────────────────────
        body: isLargeScreen
            ? _buildLargeLayout(user)
            : _buildMobileLayout(user),

        // ── FAB centré ────────────────────────────────────
        floatingActionButton: ScaleTransition(
          scale: _fabScale,
          child: FloatingActionButton(
            backgroundColor: KademiColors.bleuProfond,
            elevation: 6,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            onPressed: () {
              HapticFeedback.lightImpact();
              ouvrirCreerPublication(context);
            },
            child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
          ),
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,

        // ── Bottom nav ─────────────────────────────────────
        bottomNavigationBar: _buildBottomNav(),
      ),
    );
  }

  // ─── APP BAR ─────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar(user) {
    return PreferredSize(
      preferredSize: const Size.fromHeight(64),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Color(0x0A000000),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                // ── Logo Kademi uniquement ──────────────
                RichText(
                  text: const TextSpan(
                    children: [
                      TextSpan(
                        text: 'Ka',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontWeight: FontWeight.w800,
                          fontSize: 24,
                          color: KademiColors.bleuProfond,
                          letterSpacing: -0.5,
                        ),
                      ),
                      TextSpan(
                        text: 'demi',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontWeight: FontWeight.w400,
                          fontSize: 24,
                          color: KademiColors.bleuCyan,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ],
                  ),
                ),

                const Spacer(),

                // ── Badge niveau (si disponible) ────────
                if (user?.niveau != null && user!.niveau!.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: KademiColors.bleuProfond.withOpacity(0.07),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: KademiColors.bleuProfond.withOpacity(0.18),
                      ),
                    ),
                    child: Text(
                      user.niveau!,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: KademiColors.bleuProfond,
                      ),
                    ),
                  ),

                // ── Recherche ──────────────────────────
                _AppBarIconButton(
                  icon: Icons.search_rounded,
                  onTap: () {},
                ),
                const SizedBox(width: 6),

                // ── Notifications ──────────────────────
                _AppBarIconButton(
                  icon: Icons.notifications_outlined,
                  badgeCount: 3,
                  onTap: () {},
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── BOTTOM NAV ──────────────────────────────────────────
  // NOTE : On laisse BottomAppBar gérer sa propre hauteur (kBottomNavigationBarHeight)
  // sans SizedBox ni SafeArea imbriqué — c'était la cause du overflow de 11px.
  Widget _buildBottomNav() {
    return BottomAppBar(
      color: Colors.white,
      elevation: 0,
      height: 65,
      padding: EdgeInsets.zero,
      shape: const CircularNotchedRectangle(),
      notchMargin: 8,
      shadowColor: const Color(0x20000000),
      surfaceTintColor: Colors.white,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _NavItem(
            iconInactif: Icons.home_outlined,
            iconActif: Icons.home_rounded,
            label: 'Accueil',
            index: 0,
            currentIndex: _currentIndex,
            onTap: () => setState(() => _currentIndex = 0),
          ),
          _NavItem(
            iconInactif: Icons.campaign_outlined,
            iconActif: Icons.campaign_rounded,
            label: 'Annonces',
            index: 1,
            currentIndex: _currentIndex,
            onTap: () => setState(() => _currentIndex = 1),
          ),
          // Espace pour le FAB centré
          const SizedBox(width: 56),
          _NavItem(
            iconInactif: Icons.forum_outlined,
            iconActif: Icons.forum_rounded,
            label: 'Messages',
            index: 2,
            currentIndex: _currentIndex,
            onTap: () => setState(() => _currentIndex = 2),
            badgeCount: 2,
          ),
          _NavItem(
            iconInactif: Icons.account_circle_outlined,
            iconActif: Icons.account_circle_rounded,
            label: 'Profil',
            index: 3,
            currentIndex: _currentIndex,
            onTap: () {
              setState(() => _currentIndex = 3);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              );
            },
          ),
        ],
      ),
    );
  }

  // ─── LAYOUT MOBILE ───────────────────────────────────────
  Widget _buildMobileLayout(user) {
    return RefreshIndicator(
      color: KademiColors.bleuProfond,
      backgroundColor: Colors.white,
      displacement: 20,
      onRefresh: () async {
        final authProvider = context.read<AuthProvider>();
        final feedProvider = context.read<FeedProvider>();
        final u = authProvider.currentUser;
        if (u != null) await feedProvider.rafraichir(u);
      },
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          // ── Barre de recherche ──────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: _buildSearchBar(),
            ),
          ),

          // ── Stories ────────────────────────────────
          const SliverToBoxAdapter(child: SizedBox(height: 16)),
          SliverToBoxAdapter(child: _buildStoriesSection()),

          // ── Filtres chips ──────────────────────────
          const SliverToBoxAdapter(child: SizedBox(height: 14)),
          SliverToBoxAdapter(child: _buildFiltreChips()),

          // ── Bannière urgente ───────────────────────
          const SliverToBoxAdapter(child: SizedBox(height: 14)),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverToBoxAdapter(child: _buildUrgentBanner()),
          ),

          // ── Feed ───────────────────────────────────
          const SliverToBoxAdapter(child: SizedBox(height: 14)),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverToBoxAdapter(child: _buildFeed()),
          ),

          // Padding bas (FAB + bottom nav)
          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
    );
  }

  // ─── LAYOUT LARGE ÉCRAN ──────────────────────────────────
  Widget _buildLargeLayout(user) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Colonne gauche : nav latérale
        Container(
          width: 220,
          color: Colors.white,
          child: Column(
            children: [
              const SizedBox(height: 16),
              _SideNavItem(icon: Icons.home_rounded, label: 'Accueil', index: 0, currentIndex: _currentIndex, onTap: () => setState(() => _currentIndex = 0)),
              _SideNavItem(icon: Icons.campaign_rounded, label: 'Annonces', index: 1, currentIndex: _currentIndex, onTap: () => setState(() => _currentIndex = 1)),
              _SideNavItem(icon: Icons.chat_bubble_rounded, label: 'Messagerie', index: 2, currentIndex: _currentIndex, onTap: () => setState(() => _currentIndex = 2)),
              _SideNavItem(icon: Icons.person_rounded, label: 'Profil', index: 3, currentIndex: _currentIndex, onTap: () => setState(() => _currentIndex = 3)),
            ],
          ),
        ),
        const VerticalDivider(width: 1, thickness: 0.5),

        // Colonne centrale
        Expanded(
          flex: 3,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                _buildSearchBar(),
                const SizedBox(height: 16),
                _buildStoriesSection(),
                const SizedBox(height: 14),
                _buildFiltreChips(),
                const SizedBox(height: 14),
                _buildUrgentBanner(),
                const SizedBox(height: 14),
                _buildFeed(),
              ],
            ),
          ),
        ),

        // Colonne droite
        Container(
          width: 260,
          color: Colors.white,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Annonces récentes',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: KademiColors.bleuProfond,
                  ),
                ),
                const SizedBox(height: 12),
                _buildSideAnnonceCard('URGENT', 'Changement de salle TD', KademiColors.erreur),
                _buildSideAnnonceCard('DOCUMENT', 'Planning examens S2', KademiColors.bleuCyan),
                _buildSideAnnonceCard('RAPPEL', 'Remise dossiers de stage', KademiColors.avertissement),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ─── BARRE DE RECHERCHE ──────────────────────────────────
  Widget _buildSearchBar() {
    return Container(
      height: 46,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A012169),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        style: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 13,
          color: KademiColors.textePrincipal,
        ),
        decoration: InputDecoration(
          hintText: 'Rechercher dans Kademi...',
          hintStyle: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 13,
            color: KademiColors.texteSecondaire,
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: KademiColors.bleuMoyen,
            size: 20,
          ),
          suffixIcon: Container(
            margin: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: KademiColors.bleuProfond.withOpacity(0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.tune_rounded,
              color: KademiColors.bleuProfond,
              size: 16,
            ),
          ),
          filled: false,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 13),
        ),
      ),
    );
  }

  // ─── STORIES ─────────────────────────────────────────────
  Widget _buildStoriesSection() {
    final List<_StoryData> stories = [
      _StoryData(label: 'Ma story', initials: '+', isAdd: true),
      _StoryData(label: 'BDE Lomé', initials: 'BDE', color: const Color(0xFF1D9E75)),
      _StoryData(label: 'ESJ Club', initials: 'ESJ', color: const Color(0xFF378ADD)),
      _StoryData(label: 'ACM Togo', initials: 'ACM', color: const Color(0xFF7F77DD)),
      _StoryData(label: 'FLET', initials: 'FL', color: const Color(0xFFE05C4B)),
    ];

    return SizedBox(
      height: 90,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: stories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final s = stories[index];
          return GestureDetector(
            onTap: () {},
            child: Column(
              children: [
                // Anneau dégradé
                Container(
                  width: 58,
                  height: 58,
                  padding: const EdgeInsets.all(2.5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: s.isAdd
                        ? null
                        : const LinearGradient(
                            colors: [
                              KademiColors.bleuCyan,
                              KademiColors.bleuProfond,
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                    color: s.isAdd ? KademiColors.separateur : null,
                  ),
                  child: Container(
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                    ),
                    padding: const EdgeInsets.all(2),
                    child: CircleAvatar(
                      backgroundColor: s.isAdd
                          ? KademiColors.fondChamp
                          : s.color,
                      child: s.isAdd
                          ? const Icon(
                              Icons.add_rounded,
                              color: KademiColors.bleuProfond,
                              size: 22,
                            )
                          : Text(
                              s.initials,
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                SizedBox(
                  width: 60,
                  child: Text(
                    s.label,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 10,
                      fontWeight:
                          s.isAdd ? FontWeight.w400 : FontWeight.w500,
                      color: s.isAdd
                          ? KademiColors.texteSecondaire
                          : KademiColors.textePrincipal,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ─── FILTRES CHIPS ────────────────────────────────────────
  Widget _buildFiltreChips() {
    final filtres = [
      (FeedFiltre.tout, 'Tout', Icons.apps_rounded),
      (FeedFiltre.maPromo, 'Ma promo', Icons.people_rounded),
      (FeedFiltre.annonces, 'Annonces', Icons.campaign_rounded),
      (FeedFiltre.documents, 'Documents', Icons.description_rounded),
      (FeedFiltre.evenements, 'Événements', Icons.event_rounded),
    ];

    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: filtres.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final (filtre, label, icon) = filtres[i];
          final bool actif = _filtreActif == filtre;
          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _filtreActif = filtre);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: actif ? KademiColors.bleuProfond : Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: actif
                    ? [
                        BoxShadow(
                          color: KademiColors.bleuProfond.withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : [
                        const BoxShadow(
                          color: Color(0x0A000000),
                          blurRadius: 4,
                          offset: Offset(0, 1),
                        ),
                      ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 13,
                    color: actif ? Colors.white : KademiColors.texteSecondaire,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    label,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      fontWeight:
                          actif ? FontWeight.w600 : FontWeight.w400,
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

  // ─── BANNIÈRE URGENTE ─────────────────────────────────────
  Widget _buildUrgentBanner() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFECACA), width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08D32F2F),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Barre colorée gauche
              Container(width: 4, color: KademiColors.erreur),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Icône urgence
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: KademiColors.erreur.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.warning_amber_rounded,
                          color: KademiColors.erreur,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: KademiColors.erreur,
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  child: const Text(
                                    'URGENT',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontFamily: 'Poppins',
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Text(
                                  'Il y a 23 min',
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 10,
                                    color: KademiColors.texteSecondaire,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            const Text(
                              'Changement de salle — TD Droit Privé',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: KademiColors.textePrincipal,
                              ),
                            ),
                            const SizedBox(height: 3),
                            const Text(
                              'Salle B204 · Demain 08h00',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 11,
                                color: KademiColors.texteSecondaire,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Container(
                                  width: 20,
                                  height: 20,
                                  decoration: BoxDecoration(
                                    color: KademiColors.bleuProfond,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Center(
                                    child: Text(
                                      'AK',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 7,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 5),
                                const Text(
                                  'Délégué L2 Droit',
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 10,
                                    color: KademiColors.texteSecondaire,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.verified_rounded,
                                  size: 13,
                                  color: Colors.amber.shade600,
                                ),
                                const Spacer(),
                                // Vus
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.remove_red_eye_outlined,
                                      size: 12,
                                      color: KademiColors.texteSecondaire,
                                    ),
                                    const SizedBox(width: 3),
                                    const Text(
                                      '47',
                                      style: TextStyle(
                                        fontFamily: 'Poppins',
                                        fontSize: 10,
                                        color: KademiColors.texteSecondaire,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── FEED ─────────────────────────────────────────────────
  Widget _buildFeed() {
    return Consumer2<FeedProvider, AuthProvider>(
      builder: (context, feedProvider, authProvider, _) {
        // Chargement
        if (feedProvider.chargementPosts) {
          return const _FeedSkeleton();
        }

        // Erreur réseau
        if (feedProvider.erreur != null) {
          return _FeedErreur(
            message: feedProvider.erreur!,
            onRetry: () {
              final u = authProvider.currentUser;
              if (u != null) feedProvider.rafraichir(u);
            },
          );
        }

        final feed = feedProvider.feedCombine;

        // Feed vide
        if (feed.isEmpty) {
          return const _FeedVide();
        }

        // Feed rempli
        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: feed.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final item = feed[index];

            if (item is AnnonceModel) {
              return _AnimatedFeedItem(
                delay: index * 60,
                child: AnnonceCard(annonce: item),
              );
            }

            if (item is PostModel) {
              final roleAuteur = feedProvider.roleDepuisString(item.roleAuteur);
              return _AnimatedFeedItem(
                delay: index * 60,
                child: PostCard(
                  post: item,
                  roleAuteur: roleAuteur,
                  onLike: () => feedProvider.toggleLike(
                    item.id,
                    authProvider.currentUser?.id ?? '',
                  ),
                ),
              );
            }

            return const SizedBox.shrink();
          },
        );
      },
    );
  }

  // ─── SIDE ANNONCE CARD (large écran) ─────────────────────
  Widget _buildSideAnnonceCard(String type, String titre, Color couleur) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: couleur.withOpacity(0.04),
        borderRadius: BorderRadius.circular(10),
        border: Border(left: BorderSide(color: couleur, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: couleur.withOpacity(0.15),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              type,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 9,
                fontWeight: FontWeight.w700,
                color: couleur,
              ),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            titre,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: KademiColors.textePrincipal,
            ),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════
// WIDGETS SECONDAIRES EXTRAITS
// ════════════════════════════════════════════════════════════

/// Bouton icône dans l'AppBar — style carré arrondi avec badge
class _AppBarIconButton extends StatelessWidget {
  final IconData icon;
  final int? badgeCount;
  final VoidCallback onTap;

  const _AppBarIconButton({
    required this.icon,
    required this.onTap,
    this.badgeCount,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: KademiColors.fondChamp,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: KademiColors.separateur,
                width: 1,
              ),
            ),
            child: Icon(icon, color: KademiColors.bleuProfond, size: 20),
          ),
          if (badgeCount != null && badgeCount! > 0)
            Positioned(
              top: -4,
              right: -4,
              child: Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: KademiColors.erreur,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: Center(
                  child: Text(
                    badgeCount! > 9 ? '9+' : '$badgeCount',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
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

/// Item de navigation bottom bar — avec indicateur pill actif
class _NavItem extends StatelessWidget {
  final IconData iconInactif;
  final IconData iconActif;
  final String label;
  final int index;
  final int currentIndex;
  final VoidCallback onTap;
  final int? badgeCount;

  const _NavItem({
    required this.iconInactif,
    required this.iconActif,
    required this.label,
    required this.index,
    required this.currentIndex,
    required this.onTap,
    this.badgeCount,
  });

  @override
  Widget build(BuildContext context) {
    final bool active = currentIndex == index;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 64,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icône avec bulle active
            Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                // Fond pill animé quand actif
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeInOut,
                  width: active ? 44 : 36,
                  height: 30,
                  decoration: BoxDecoration(
                    color: active
                        ? KademiColors.bleuProfond.withOpacity(0.10)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    active ? iconActif : iconInactif,
                    color: active
                        ? KademiColors.bleuProfond
                        : KademiColors.texteSecondaire,
                    size: active ? 24 : 22,
                  ),
                ),

                // Badge non-lu
                if (badgeCount != null && badgeCount! > 0)
                  Positioned(
                    top: -2,
                    right: 6,
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: const BoxDecoration(
                        color: KademiColors.erreur,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          badgeCount! > 9 ? '9+' : '$badgeCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 8,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 2),

            // Label
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 10,
                fontWeight: active ? FontWeight.w700 : FontWeight.w400,
                color: active
                    ? KademiColors.bleuProfond
                    : KademiColors.texteSecondaire,
              ),
              child: Text(label, maxLines: 1),
            ),

            // Trait indicateur actif
            const SizedBox(height: 2),
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeInOut,
              width: active ? 20 : 0,
              height: 3,
              decoration: BoxDecoration(
                color: KademiColors.bleuProfond,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Item nav latérale (large écran)
class _SideNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final int index;
  final int currentIndex;
  final VoidCallback onTap;

  const _SideNavItem({
    required this.icon,
    required this.label,
    required this.index,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool active = currentIndex == index;
    return ListTile(
      leading: Icon(
        icon,
        color: active ? KademiColors.bleuProfond : KademiColors.texteSecondaire,
        size: 22,
      ),
      title: Text(
        label,
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 13,
          fontWeight: active ? FontWeight.w600 : FontWeight.normal,
          color: active ? KademiColors.bleuProfond : KademiColors.texteSecondaire,
        ),
      ),
      selected: active,
      selectedTileColor: KademiColors.bleuProfond.withOpacity(0.08),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      onTap: onTap,
    );
  }
}

/// Donnée d'une story
class _StoryData {
  final String label;
  final String initials;
  final Color? color;
  final bool isAdd;

  const _StoryData({
    required this.label,
    required this.initials,
    this.color,
    this.isAdd = false,
  });
}

/// Animation d'entrée pour chaque item du feed
class _AnimatedFeedItem extends StatefulWidget {
  final Widget child;
  final int delay;

  const _AnimatedFeedItem({required this.child, required this.delay});

  @override
  State<_AnimatedFeedItem> createState() => _AnimatedFeedItemState();
}

class _AnimatedFeedItemState extends State<_AnimatedFeedItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _opacity = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.05),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));

    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) _ctrl.forward();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: _opacity,
        child: SlideTransition(position: _slide, child: widget.child),
      );
}

/// Skeleton loader du feed
class _FeedSkeleton extends StatefulWidget {
  const _FeedSkeleton();

  @override
  State<_FeedSkeleton> createState() => _FeedSkeletonState();
}

class _FeedSkeletonState extends State<_FeedSkeleton>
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
        final shimmerColor = Color.lerp(
          const Color(0xFFE8EDF5),
          const Color(0xFFF8FAFC),
          _anim.value,
        )!;
        return Column(
          children: List.generate(
            3,
            (i) => Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(radius: 20, backgroundColor: shimmerColor),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 120,
                            height: 12,
                            decoration: BoxDecoration(
                              color: shimmerColor,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Container(
                            width: 80,
                            height: 10,
                            decoration: BoxDecoration(
                              color: shimmerColor,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    height: 12,
                    decoration: BoxDecoration(
                      color: shimmerColor,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: 200,
                    height: 12,
                    decoration: BoxDecoration(
                      color: shimmerColor,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// État d'erreur du feed
class _FeedErreur extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _FeedErreur({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 20),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: KademiColors.fondChamp,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.wifi_off_rounded,
              size: 28,
              color: KademiColors.bleuMoyen,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Connexion perdue',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w600,
              fontSize: 15,
              color: KademiColors.textePrincipal,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              color: KademiColors.texteSecondaire,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text(
              'Réessayer',
              style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: KademiColors.bleuProfond,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              elevation: 0,
            ),
          ),
        ],
      ),
    );
  }
}

/// Feed vide
class _FeedVide extends StatelessWidget {
  const _FeedVide();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 20),
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: KademiColors.bleuProfond.withOpacity(0.06),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.article_outlined,
              size: 30,
              color: KademiColors.bleuMoyen,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Aucune publication',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w600,
              fontSize: 15,
              color: KademiColors.textePrincipal,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Sois le premier à partager quelque chose avec ta promo !',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              color: KademiColors.texteSecondaire,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}