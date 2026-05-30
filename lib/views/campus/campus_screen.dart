// lib/views/campus/campus_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/providers/auth_provider.dart';
import 'package:kademi_app/data/providers/campus_provider.dart';
import 'package:provider/provider.dart';

import 'widgets/campus_tab_annonces.dart';
import 'widgets/campus_tab_evenements.dart';

class CampusScreen extends StatefulWidget {
  const CampusScreen({super.key});

  @override
  State<CampusScreen> createState() => _CampusScreenState();
}

class _CampusScreenState extends State<CampusScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _charger());
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _charger() {
    final user = context.read<AuthProvider>().currentUser;
    if (user != null) context.read<CampusProvider>().initialiser(user);
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: KademiColors.fondGeneral,
        body: NestedScrollView(
          headerSliverBuilder: (_, __) => [_buildSliverHeader()],
          body: TabBarView(
            controller: _tabController,
            children: const [
              CampusTabAnnonces(),
              CampusTabEvenements(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSliverHeader() {
    return SliverAppBar(
      pinned: true,
      floating: false,
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      elevation: 0,
      expandedHeight: 0,

      leading: Padding(
        padding: const EdgeInsets.all(8),
        child: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            decoration: BoxDecoration(
              color: KademiColors.fondChamp,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 18,
              color: KademiColors.bleuProfond,
            ),
          ),
        ),
      ),

      title: Row(
        children: [
          const Text(
            'Campus',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w700,
              fontSize: 18,
              color: KademiColors.textePrincipal,
            ),
          ),
          const SizedBox(width: 8),
          // Badge "Lomé" ou université
          Consumer<AuthProvider>(
            builder: (_, auth, __) {
              final uni = auth.currentUser?.university ?? '';
              if (uni.isEmpty) return const SizedBox.shrink();
              // Afficher un nom court
              final court = uni.contains('Lomé')
                  ? 'UL'
                  : uni.contains('Kara')
                      ? 'UK'
                      : uni.substring(0, 2).toUpperCase();
              return Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: KademiColors.bleuProfond.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: KademiColors.bleuProfond.withOpacity(0.2)),
                ),
                child: Text(
                  court,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: KademiColors.bleuProfond,
                  ),
                ),
              );
            },
          ),
        ],
      ),

      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: GestureDetector(
            onTap: _charger,
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: KademiColors.fondChamp,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.refresh_rounded,
                size: 20,
                color: KademiColors.bleuProfond,
              ),
            ),
          ),
        ),
      ],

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
            tabs: [
              // Onglet Annonces avec badge urgentes
              Consumer<CampusProvider>(
                builder: (_, campus, __) {
                  final nbUrgentes = campus.annoncesFiltrees
                      .where((a) => a.type.name == 'urgent')
                      .length;
                  return Tab(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Annonces'),
                        if (nbUrgentes > 0) ...[
                          const SizedBox(width: 6),
                          Container(
                            width: 18,
                            height: 18,
                            decoration: const BoxDecoration(
                              color: Color(0xFFDC2626),
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text(
                                '$nbUrgentes',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
              const Tab(text: 'Événements'),
            ],
          ),
        ),
      ),
    );
  }
}