import 'package:flutter/material.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:provider/provider.dart';
import '../../data/providers/auth_provider.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? _selectedNiveau;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkOnboarding();
    });
  }

  void _checkOnboarding() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final user = authProvider.currentUser;
    if (user != null && (user.niveau == null || user.niveau!.isEmpty)) {
      _showOnboardingDialog(user.name);
    }
  }

  void _showOnboardingDialog(String name) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Consumer<AuthProvider>(
          builder: (context, authProvider, child) {
            final user = authProvider.currentUser;
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    "Complétez votre profil",
                    style: TextStyle(
                      fontFamily: "Poppins",
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 20),
                  GestureDetector(
                    onTap: () => authProvider.updateProfilePhoto(),
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        CircleAvatar(
                          radius: 45,
                          backgroundColor: Colors.grey[200],
                          backgroundImage:
                              (user?.photoUrl != null &&
                                  user!.photoUrl!.isNotEmpty)
                              ? NetworkImage(user.photoUrl!)
                              : null,
                          child:
                              (user?.photoUrl == null ||
                                  user!.photoUrl!.isEmpty)
                              ? const Icon(
                                  Icons.person,
                                  size: 50,
                                  color: Colors.grey,
                                )
                              : null,
                        ),
                        const CircleAvatar(
                          radius: 14,
                          backgroundColor: KademiColors.bleuProfond,
                          child: Icon(
                            Icons.edit,
                            size: 16,
                            color: Colors.white,
                          ),
                        ),
                        if (authProvider.isLoading)
                          const Positioned.fill(
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: KademiColors.bleuClair,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    name,
                    style: const TextStyle(
                      fontFamily: "Poppins",
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 20),
                  DropdownButtonFormField<String>(
                    value: _selectedNiveau,
                    decoration: InputDecoration(
                      hintText: "Sélectionnez votre niveau",
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                    items:
                        [
                          "Licence 1",
                          "Licence 2",
                          "Licence 3",
                          "Master 1",
                          "Master 2",
                        ].map((String niveau) {
                          return DropdownMenuItem(
                            value: niveau,
                            child: Text(
                              niveau,
                              style: const TextStyle(fontFamily: "Poppins"),
                            ),
                          );
                        }).toList(),
                    onChanged: (value) {
                      setState(() => _selectedNiveau = value);
                    },
                  ),
                  const SizedBox(height: 30),
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: KademiColors.bleuProfond,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                      onPressed:
                          _selectedNiveau == null || authProvider.isLoading
                          ? null
                          : () async {
                              try {
                                await authProvider.selectNiveau(
                                  _selectedNiveau!,
                                );
                                if (Navigator.canPop(context)) {
                                  Navigator.pop(context);
                                }
                              } catch (e) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text("Erreur : ${e.toString()}"),
                                    backgroundColor: KademiColors.erreur,
                                  ),
                                );
                              }
                            },
                      child: const Text(
                        "Confirmer",
                        style: TextStyle(
                          color: Colors.white,
                          fontFamily: "Poppins",
                        ),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text(
                      "Plus tard",
                      style: TextStyle(
                        color: KademiColors.bleuProfond,
                        fontFamily: "Poppins",
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.currentUser;
    final screenWidth = MediaQuery.of(context).size.width;
    final bool isLargeScreen = screenWidth >= 768;

    return Scaffold(
      backgroundColor: KademiColors.bleuClair,

      // ── AppBar navy avec greeting personnalisé ──────────
      appBar: AppBar(
        elevation: 0,
        backgroundColor: KademiColors.bleuProfond,
        toolbarHeight: 70,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Bonjour ${user?.name.split(' ').first ?? 'étudiant'} 👋",
              style: const TextStyle(
                fontFamily: "Poppins",
                fontWeight: FontWeight.w600,
                fontSize: 16,
                color: Colors.white,
              ),
            ),
            Text(
              "${user?.niveau ?? ''} · ${user?.domaine ?? ''} · ${user?.university ?? ''}",
              style: TextStyle(
                fontFamily: "Poppins",
                fontSize: 12,
                color: KademiColors.bleuMoyen,
              ),
            ),
          ],
        ),
        actions: [
          // Icône recherche
          IconButton(
            icon: const Icon(Icons.search, color: Colors.white, size: 24),
            onPressed: () {},
          ),
          // Icône notifications avec badge
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                icon: const Icon(
                  Icons.notifications_none,
                  color: Colors.white,
                  size: 24,
                ),
                onPressed: () {},
              ),
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: const BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Text(
                      "3",
                      style: TextStyle(color: Colors.white, fontSize: 8),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),

      // ── Body responsive ─────────────────────────────────
      body: isLargeScreen ? _buildLargeLayout(user) : _buildMobileLayout(user),

      // ── Bottom Navigation ───────────────────────────────
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: Colors.white,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: KademiColors.bleuProfond,
        unselectedItemColor: KademiColors.bleuMoyen,
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        selectedLabelStyle: const TextStyle(
          fontFamily: "Poppins",
          fontSize: 11,
          fontWeight: FontWeight.w500,
        ),
        unselectedLabelStyle: const TextStyle(
          fontFamily: "Poppins",
          fontSize: 11,
        ),
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: "Accueil",
          ),
          BottomNavigationBarItem(
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.chat_sharp),
                Positioned(
                  top: -4,
                  right: -6,
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Text(
                        "5",
                        style: TextStyle(color: Colors.white, fontSize: 8),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            label: "Messagerie",
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.celebration),
            label: "Events",
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: "Profil",
          ),
        ],
      ),
    );
  }

  // ── LAYOUT MOBILE ────────────────────────────────────────
  Widget _buildMobileLayout(user) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildSearchBar(),
          const SizedBox(height: 16),
          _buildStoriesSection(),
          const SizedBox(height: 16),
          _buildUrgentBanner(),
          const SizedBox(height: 16),
          _buildFeedPlaceholder(),
        ],
      ),
    );
  }

  // ── LAYOUT LARGE ÉCRAN (tablette / desktop) ──────────────
  Widget _buildLargeLayout(user) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Colonne gauche : navigation latérale
        Container(
          width: 220,
          color: Colors.white,
          child: Column(
            children: [
              const SizedBox(height: 16),
              _buildSideNavItem(Icons.home, "Accueil", 0),
              _buildSideNavItem(Icons.chat_sharp, "Messagerie", 1),
              _buildSideNavItem(Icons.celebration, "Events", 2),
              _buildSideNavItem(Icons.person, "Profil", 3),
            ],
          ),
        ),
        const VerticalDivider(width: 1, thickness: 0.5),
        // Colonne centrale : feed principal
        Expanded(
          flex: 3,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                _buildSearchBar(),
                const SizedBox(height: 16),
                _buildStoriesSection(),
                const SizedBox(height: 16),
                _buildUrgentBanner(),
                const SizedBox(height: 16),
                _buildFeedPlaceholder(),
              ],
            ),
          ),
        ),
        // Colonne droite : annonces rapides (tablette/desktop)
        Container(
          width: 260,
          color: Colors.white,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Text(
                    "Annonces récentes",
                    style: TextStyle(
                      fontFamily: "Poppins",
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: KademiColors.bleuProfond,
                    ),
                  ),
                ),
                _buildAnnounceCard(
                  "URGENT",
                  "Changement de salle TD",
                  Colors.red,
                ),
                _buildAnnounceCard(
                  "DOCUMENT",
                  "Planning examens S2",
                  Colors.blue,
                ),
                _buildAnnounceCard(
                  "RAPPEL",
                  "Remise dossiers de stage",
                  Colors.amber,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── WIDGETS PARTAGÉS ─────────────────────────────────────

  Widget _buildSearchBar() {
    return TextField(
      decoration: InputDecoration(
        hintText: "Rechercher...",
        hintStyle: const TextStyle(fontFamily: "Poppins", fontSize: 14),
        prefixIcon: const Icon(Icons.search, color: KademiColors.bleuMoyen),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(
            color: KademiColors.bleuProfond,
            width: 1.0,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(
            color: KademiColors.bleuMoyen.withOpacity(0.4),
            width: 1.0,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(
            color: KademiColors.bleuProfond,
            width: 1.5,
          ),
        ),
      ),
    );
  }

  Widget _buildStoriesSection() {
    final List<Map<String, dynamic>> stories = [
      {"label": "Ma story", "initials": "+", "color": Colors.grey.shade300},
      {
        "label": "BDE Lomé",
        "initials": "BDE",
        "color": const Color(0xFF1D9E75),
      },
      {
        "label": "ESJ Club",
        "initials": "ESJ",
        "color": const Color(0xFF378ADD),
      },
      {
        "label": "ACM Togo",
        "initials": "ACM",
        "color": const Color(0xFF7F77DD),
      },
    ];

    return SizedBox(
      height: 80,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: stories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final s = stories[index];
          return Column(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: index == 0
                        ? Colors.grey.shade300
                        : KademiColors.bleuProfond,
                    width: 2,
                  ),
                ),
                padding: const EdgeInsets.all(2),
                child: CircleAvatar(
                  backgroundColor: s["color"],
                  child: Text(
                    s["initials"],
                    style: TextStyle(
                      fontFamily: "Poppins",
                      fontSize: index == 0 ? 18 : 12,
                      fontWeight: FontWeight.w500,
                      color: index == 0 ? KademiColors.bleuMoyen : Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              SizedBox(
                width: 52,
                child: Text(
                  s["label"],
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: "Poppins",
                    fontSize: 10,
                    color: KademiColors.bleuProfond,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildUrgentBanner() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        border: Border.all(color: const Color(0xFFFECACA), width: 0.5),
        borderRadius: BorderRadius.circular(15),
      ),
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.red,
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Text(
              "URGENT",
              style: TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontFamily: "Poppins",
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Changement de salle — TD Droit Privé",
                  style: TextStyle(
                    fontFamily: "Poppins",
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: KademiColors.bleuProfond,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  "Salle B204 · Demain 08h00",
                  style: TextStyle(
                    fontFamily: "Poppins",
                    fontSize: 11,
                    color: KademiColors.bleuMoyen,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const CircleAvatar(
                      radius: 10,
                      backgroundColor: KademiColors.bleuProfond,
                      child: Text(
                        "AK",
                        style: TextStyle(color: Colors.white, fontSize: 8),
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      "Délégué L2 Droit",
                      style: TextStyle(
                        fontFamily: "Poppins",
                        fontSize: 10,
                        color: KademiColors.bleuMoyen,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.verified,
                      size: 13,
                      color: Colors.amber.shade600,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Placeholder feed — remplacer plus tard par PostCard
  Widget _buildFeedPlaceholder() {
    return Column(
      children: [
        Container(
          height: 150,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.grey[300],
            borderRadius: BorderRadius.circular(15),
          ),
        ),
        const SizedBox(height: 20),
        Container(
          height: 250,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.grey[300],
            borderRadius: BorderRadius.circular(15),
          ),
        ),
      ],
    );
  }

  // Item navigation latérale (large écran)
  Widget _buildSideNavItem(IconData icon, String label, int index) {
    final bool active = _currentIndex == index;
    return ListTile(
      leading: Icon(
        icon,
        color: active ? KademiColors.bleuProfond : KademiColors.bleuMoyen,
        size: 22,
      ),
      title: Text(
        label,
        style: TextStyle(
          fontFamily: "Poppins",
          fontSize: 13,
          fontWeight: active ? FontWeight.w600 : FontWeight.normal,
          color: active ? KademiColors.bleuProfond : KademiColors.bleuMoyen,
        ),
      ),
      selected: active,
      selectedTileColor: KademiColors.bleuClair,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      onTap: () => setState(() => _currentIndex = index),
    );
  }

  // Card annonce (colonne droite large écran)
  Widget _buildAnnounceCard(String type, String titre, Color couleur) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: couleur.withOpacity(0.05),
        border: Border(left: BorderSide(color: couleur, width: 3)),
        borderRadius: BorderRadius.circular(8),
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
                fontFamily: "Poppins",
                fontSize: 9,
                fontWeight: FontWeight.w600,
                color: couleur.shade700(),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            titre,
            style: const TextStyle(
              fontFamily: "Poppins",
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: KademiColors.bleuProfond,
            ),
          ),
        ],
      ),
    );
  }
}

// Extension utilitaire pour assombrir une couleur
extension ColorShade on Color {
  Color shade700() => HSLColor.fromColor(this)
      .withLightness((HSLColor.fromColor(this).lightness - 0.2).clamp(0.0, 1.0))
      .toColor();
}
