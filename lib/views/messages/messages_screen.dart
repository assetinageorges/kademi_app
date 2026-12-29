// lib/views/messages/messages_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/providers/auth_provider.dart';
import 'package:kademi_app/data/providers/message_provider.dart';
import 'package:provider/provider.dart';

import 'conversation_screen.dart';
import 'widgets/barre_recherche_messages.dart';
import 'widgets/conversation_tile.dart';
import 'widgets/messages_etats.dart';
import 'widgets/nouvelle_conversation_sheet.dart';
import 'widgets/community_card.dart';
import 'onglet_decouvrir_view.dart';

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen>
    with SingleTickerProviderStateMixin {
  final _searchCtrl = TextEditingController();
  bool _rechercheActive = false;
  late final TabController _ongletCtrl; // ← Communauté / Discussions

  @override
  void initState() {
    super.initState();
    _ongletCtrl = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _charger());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _ongletCtrl.dispose();
    super.dispose();
  }

  void _charger() {
    final user = context.read<AuthProvider>().currentUser;
    if (user != null) context.read<MessageProvider>().initialiser(user.id);
  }

  Future<void> _actualiser(MessageProvider p, String userId) async {
    final messager = ScaffoldMessenger.of(context);
    final ok = await p.rafraichir(userId);
    if (!ok && mounted) {
      messager.showSnackBar(
        const SnackBar(
          content: Text(
            'Actualisation impossible. Vérifie ta connexion.',
            style: TextStyle(fontFamily: 'Poppins'),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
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
        appBar: _buildAppBar(),
        body: Column(
          children: [
            if (!_rechercheActive) _buildOngletsFiltre(),
            Expanded(child: _buildBody()),
          ],
        ),
        floatingActionButton: _buildFAB(),
      ),
    );
  }

  // ─── ONGLETS : Communauté (prioritaire) / Discussions ─────
  Widget _buildOngletsFiltre() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Container(
        height: 42,
        decoration: BoxDecoration(
          color: KademiColors.fondChamp,
          borderRadius: BorderRadius.circular(12),
        ),
        child: TabBar(
          controller: _ongletCtrl,
          indicator: BoxDecoration(
            color: KademiColors.bleuProfond,
            borderRadius: BorderRadius.circular(10),
          ),
          indicatorSize: TabBarIndicatorSize.tab,
          indicatorPadding: const EdgeInsets.all(3),
          dividerColor: Colors.transparent,
          labelColor: Colors.white,
          unselectedLabelColor: KademiColors.texteSecondaire,
          labelStyle: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
          unselectedLabelStyle: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
          tabs: const [
            Tab(text: 'Communauté'),
            Tab(text: 'Discussions'),
            Tab(text: 'Découvrir'),
          ],
        ),
      ),
    );
  }

  // ─── APP BAR ─────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar() {
    return PreferredSize(
      preferredSize: const Size.fromHeight(64),
      child: Container(
        color: Colors.white,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: _rechercheActive
                  ? BarreRechercheMessages(
                      ctrl: _searchCtrl,
                      onChanged: (v) => context
                          .read<MessageProvider>()
                          .rechercherConversations(v),
                      onFermer: () {
                        setState(() => _rechercheActive = false);
                        _searchCtrl.clear();
                        context.read<MessageProvider>().rechercherConversations(
                          '',
                        );
                      },
                    )
                  : Row(
                      children: [
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            width: 38,
                            height: 38,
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
                        const SizedBox(width: 12),
                        const Text(
                          'Messages',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontWeight: FontWeight.w700,
                            fontSize: 18,
                            color: KademiColors.textePrincipal,
                          ),
                        ),
                        const Spacer(),
                        GestureDetector(
                          onTap: () => setState(() => _rechercheActive = true),
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: KademiColors.fondChamp,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.search_rounded,
                              size: 20,
                              color: KademiColors.bleuProfond,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }

  // ─── BODY ─────────────────────────────────────────────────
  Widget _buildBody() {
    return Consumer2<MessageProvider, AuthProvider>(
      builder: (context, msgProvider, authProvider, _) {
        final user = authProvider.currentUser;
        if (user == null) return const SizedBox.shrink();

        if (msgProvider.chargement) return const ConversationsSkeleton();

        if (msgProvider.erreur != null) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.wifi_off_rounded,
                  size: 48,
                  color: KademiColors.bleuMoyen,
                ),
                const SizedBox(height: 12),
                Text(
                  msgProvider.erreur!,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13,
                    color: KademiColors.texteSecondaire,
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () => _charger(),
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text(
                    'Réessayer',
                    style: TextStyle(fontFamily: 'Poppins'),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: KademiColors.bleuProfond,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        // ── Séparation : Cercles / Repères / Partenaires vs Discussions ──
        final toutes = msgProvider.conversations;
        final associations = toutes.where((c) => c.estAssociation).toList();
        final communautaires = toutes.where((c) => c.estCommunautaire).toList();
        final partenaires = toutes
            .where((c) => c.estPartenaire && c.estVisible)
            .toList();
        final discussions = toutes
            .where((c) => c.estDirect || c.estGroupe)
            .toList();

        return TabBarView(
          controller: _ongletCtrl,
          children: [
            _buildOngletCommunaute(
              associations,
              communautaires,
              partenaires,
              user,
              msgProvider,
            ),
            _buildOngletDiscussions(discussions, user, msgProvider),
            const OngletDecouvrirView(),
          ],
        );
      },
    );
  }

  Widget _buildOngletCommunaute(
    List associations,
    List communautaires,
    List partenaires,
    dynamic user,
    dynamic msgProvider,
  ) {
    if (associations.isEmpty && communautaires.isEmpty && partenaires.isEmpty) {
      return EtatVideConversations(
        icon: Icons.groups_rounded,
        titre: 'Aucune communauté pour le moment',
        sousTitre:
            'Rejoins un Cercle ou un Repère\npour recevoir les infos et échanger.',
        labelBouton: 'Créer un canal',
        onAction: () =>
            afficherChoixNouvelleConversation(context, user.id, user.name),
      );
    }
    return RefreshIndicator(
      color: KademiColors.bleuProfond,
      onRefresh: () => _actualiser(msgProvider, user.id),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          if (associations.isNotEmpty) ...[
            const EnteteSectionConversations(
              icon: Icons.diversity_3_rounded,
              titre: 'Cercles Reconnus',
              couleur: Color(0xFF7C3AED),
            ),
            ...associations.map((c) => _cardCommunaute(c, user)),
          ],
          if (communautaires.isNotEmpty) ...[
            const EnteteSectionConversations(
              icon: Icons.explore_rounded,
              titre: 'Repères Étudiants',
              couleur: KademiColors.bleuCyan,
            ),
            ...communautaires.map((c) => _cardCommunaute(c, user)),
          ],
          if (partenaires.isNotEmpty) ...[
            const EnteteSectionConversations(
              icon: Icons.workspace_premium_rounded,
              titre: 'Partenaires Certifiés',
              couleur: Color(0xFFB45309),
            ),
            ...partenaires.map((c) => _cardCommunaute(c, user)),
          ],
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _cardCommunaute(dynamic c, dynamic user) {
    return CommunityCard(
      conv: c,
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ConversationScreen(
            conversation: c,
            monId: user.id,
            monNom: user.name,
            monPhoto: user.photoUrl,
          ),
        ),
      ),
    );
  }

  Widget _buildOngletDiscussions(
    List discussions,
    dynamic user,
    dynamic msgProvider,
  ) {
    if (discussions.isEmpty) {
      return EtatVideConversations(
        icon: Icons.forum_outlined,
        titre: 'Aucune discussion',
        sousTitre: 'Commence une discussion\navec un étudiant.',
        labelBouton: 'Nouvelle discussion',
        onAction: () =>
            afficherRechercheUtilisateur(context, user.id, user.name),
      );
    }
    return RefreshIndicator(
      color: KademiColors.bleuProfond,
      onRefresh: () => _actualiser(msgProvider, user.id),
      child: ListView.separated(
        itemCount: discussions.length,
        separatorBuilder: (_, __) => const Divider(
          height: 1,
          indent: 72,
          color: KademiColors.separateur,
        ),
        itemBuilder: (_, i) => _tileConversation(discussions[i], user),
      ),
    );
  }

  Widget _tileConversation(dynamic conv, dynamic user) {
    return ConversationTile(
      conv: conv,
      monId: user.id,
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ConversationScreen(
            conversation: conv,
            monId: user.id,
            monNom: user.name,
            monPhoto: user.photoUrl,
          ),
        ),
      ),
    );
  }

  // ─── FAB ─────────────────────────────────────────────────
  Widget _buildFAB() {
    return Consumer<AuthProvider>(
      builder: (context, auth, _) {
        final user = auth.currentUser;
        if (user == null) return const SizedBox.shrink();
        return FloatingActionButton(
          backgroundColor: KademiColors.bleuProfond,
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          onPressed: () {
            HapticFeedback.lightImpact();
            afficherChoixNouvelleConversation(context, user.id, user.name);
          },
          child: const Icon(Icons.edit_rounded, color: Colors.white, size: 22),
        );
      },
    );
  }
}
