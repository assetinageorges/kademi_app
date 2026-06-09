// lib/views/documents/documents_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/modeles/user_model.dart';
import 'package:kademi_app/data/providers/auth_provider.dart';
import 'package:kademi_app/data/providers/document_provider.dart';
import 'package:provider/provider.dart';

import 'widgets/document_card.dart';
import 'widgets/document_filtre.dart';
import 'widgets/document_vide.dart';
import 'widgets/upload_document_sheet.dart';
import 'widgets/document_epingle.dart';

class DocumentsScreen extends StatefulWidget {
  const DocumentsScreen({super.key});

  @override
  State<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends State<DocumentsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _charger());
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _charger() {
    final user = context.read<AuthProvider>().currentUser;
    if (user != null) context.read<DocumentProvider>().charger(user);
  }

  // ── Rôles autorisés à uploader ────────────────────────────
  bool _peutUploader(UserModel? user) {
    return user?.role == RoleUtilisateur.delegue ||
        user?.role == RoleUtilisateur.association;
  }

  Future<void> _ouvrirUpload() async {
    final success = await UploadDocumentSheet.afficher(context);
    if (success == true && mounted) {
      _tabController.animateTo(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    final peutUploader = _peutUploader(user);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
      // ── On utilise Stack au lieu de Scaffold.floatingActionButton ──
      // Raison : NestedScrollView absorbe les gestes et cache le FAB natif
      child: Scaffold(
        backgroundColor: KademiColors.fondGeneral,
        body: Stack(
          children: [
            // ── Contenu principal ───────────────────────────
            NestedScrollView(
              headerSliverBuilder: (_, __) => [
                _buildSliverHeader(peutUploader: peutUploader),
              ],
              body: TabBarView(
                controller: _tabController,
                children: [_OngletTous(), _OngletLocaux()],
              ),
            ),

            // ── FAB positionné manuellement en bas à droite ─
            if (peutUploader)
              Positioned(
                right: 16,
                bottom: 24,
                child: SafeArea(child: _FabAjouter(onTap: _ouvrirUpload)),
              ),
          ],
        ),
      ),
    );
  }

  // ─── SLIVER HEADER ────────────────────────────────────────
  Widget _buildSliverHeader({required bool peutUploader}) {
    return SliverAppBar(
      expandedHeight: 0,
      pinned: true,
      floating: false,
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      elevation: 0,
      shadowColor: const Color(0x14000000),
      automaticallyImplyLeading: false,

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

      title: const Text(
        'Documents',
        style: TextStyle(
          fontFamily: 'Poppins',
          fontWeight: FontWeight.w700,
          fontSize: 18,
          color: KademiColors.textePrincipal,
        ),
      ),

      actions: [
        // ── Bouton + AppBar (délégué / association) ───────────
        if (peutUploader)
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: GestureDetector(
              onTap: _ouvrirUpload,
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: KademiColors.bleuProfond,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.add_rounded,
                  size: 22,
                  color: Colors.white,
                ),
              ),
            ),
          ),

        // ── Bouton refresh ────────────────────────────────────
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
        preferredSize: const Size.fromHeight(100),
        child: Container(
          color: Colors.white,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: _buildSearchBar(),
              ),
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
                tabs: [
                  const Tab(text: 'Tous'),
                  Consumer<DocumentProvider>(
                    builder: (_, prov, __) {
                      final nb = prov.documentsLocaux.length;
                      return Tab(
                        text: nb > 0 ? 'Hors ligne ($nb)' : 'Hors ligne',
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── BARRE DE RECHERCHE ───────────────────────────────────
  Widget _buildSearchBar() {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: KademiColors.fondChamp,
        borderRadius: BorderRadius.circular(12),
      ),
      child: TextField(
        controller: _searchCtrl,
        onChanged: (v) =>
            context.read<DocumentProvider>().rechercherDocuments(v),
        style: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 13,
          color: KademiColors.textePrincipal,
        ),
        decoration: InputDecoration(
          hintText: 'Rechercher un document...',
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
          suffixIcon: _searchCtrl.text.isNotEmpty
              ? GestureDetector(
                  onTap: () {
                    _searchCtrl.clear();
                    context.read<DocumentProvider>().rechercherDocuments('');
                  },
                  child: const Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: KademiColors.texteSecondaire,
                  ),
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
        ),
      ),
    );
  }
}

// ─── FAB custom extrait en widget ────────────────────────────
class _FabAjouter extends StatelessWidget {
  final VoidCallback onTap;
  const _FabAjouter({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: KademiColors.bleuProfond,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: KademiColors.bleuProfond.withOpacity(0.35),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.upload_file_rounded, color: Colors.white, size: 20),
            SizedBox(width: 8),
            Text(
              'Ajouter',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════
// ONGLET TOUS LES DOCUMENTS
// ════════════════════════════════════════════════════════════
class _OngletTous extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer2<DocumentProvider, AuthProvider>(
      builder: (context, docProvider, authProvider, _) {
        if (docProvider.chargement) return const _DocumentsSkeleton();

        if (docProvider.erreur != null) {
          return DocumentErreur(
            message: docProvider.erreur!,
            onRetry: () {
              final user = authProvider.currentUser;
              if (user != null) docProvider.charger(user);
            },
          );
        }

        final docs = docProvider.documentsFiltres;
        final epingles = docProvider.documentsEpingles;

        final role = authProvider.currentUser?.role;
        final peutEpingler =
            role == RoleUtilisateur.delegue ||
            role == RoleUtilisateur.association;

        debugPrint('👤 Rôle actuel : $role');
        debugPrint('📌 peutEpingler : $peutEpingler');

        return RefreshIndicator(
          color: KademiColors.bleuProfond,
          onRefresh: () async {
            final user = authProvider.currentUser;
            if (user != null) await docProvider.rafraichir(user);
          },
          child: CustomScrollView(
            slivers: [
              // ── Documents épinglés ───────────────────
              if (epingles.isNotEmpty)
                SliverToBoxAdapter(
                  child: SectionDocumentsEpingles(documents: epingles),
                ),

              // ── Filtres chips ──────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(0, 14, 0, 10),
                  child: DocumentFiltre(
                    filtreActif: docProvider.filtreType,
                    onFiltrer: docProvider.filtrerParType,
                  ),
                ),
              ),

              // ── Compteur ──────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: Text(
                    '${docs.length} document${docs.length > 1 ? 's' : ''}',
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      color: KademiColors.texteSecondaire,
                    ),
                  ),
                ),
              ),

              // ── Liste ou vide ──────────────────────────
              if (docs.isEmpty)
                SliverFillRemaining(
                  child: docProvider.recherche.isNotEmpty
                      ? DocumentRechercheVide(recherche: docProvider.recherche)
                      : const DocumentVide(),
                )
              else
                SliverPadding(
                  // ← padding bottom 100 pour laisser la place au FAB
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, i) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: DocumentCard(
                          doc: docs[i],
                          peutEpingler: peutEpingler,
                        ),
                      ),
                      childCount: docs.length,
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

// ════════════════════════════════════════════════════════════
// ONGLET HORS LIGNE
// ════════════════════════════════════════════════════════════
class _OngletLocaux extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<DocumentProvider>(
      builder: (context, provider, _) {
        final locaux = provider.documentsLocaux;

        if (locaux.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(40),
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
                      Icons.cloud_download_outlined,
                      size: 34,
                      color: KademiColors.bleuMoyen,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Aucun document hors ligne',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: KademiColors.textePrincipal,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Télécharge des documents depuis\nl\'onglet "Tous" pour y accéder\nsans connexion.',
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
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
          itemCount: locaux.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (_, i) => DocumentCard(doc: locaux[i]),
        );
      },
    );
  }
}

// ════════════════════════════════════════════════════════════
// SKELETON LOADER
// ════════════════════════════════════════════════════════════
class _DocumentsSkeleton extends StatefulWidget {
  const _DocumentsSkeleton();

  @override
  State<_DocumentsSkeleton> createState() => _DocumentsSkeletonState();
}

class _DocumentsSkeletonState extends State<_DocumentsSkeleton>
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
          itemCount: 5,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (_, i) => Container(
            height: 80,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: shimmer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        height: 12,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: shimmer,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: 10,
                        width: 120,
                        decoration: BoxDecoration(
                          color: shimmer,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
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
