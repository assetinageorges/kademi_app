// lib/views/messages/messages_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/providers/auth_provider.dart';
import 'package:kademi_app/data/providers/message_provider.dart';
import 'package:kademi_app/data/services/message_service.dart';
import 'package:provider/provider.dart';

import 'conversation_screen.dart';
import 'widgets/conversation_tile.dart';
import 'widgets/creer_groupe_sheet.dart';

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  final _searchCtrl = TextEditingController();
  bool _rechercheActive = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _charger());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _charger() {
    final user = context.read<AuthProvider>().currentUser;
    if (user != null) context.read<MessageProvider>().initialiser(user.id);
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
        body: _buildBody(),
        floatingActionButton: _buildFAB(),
      ),
    );
  }

  // ─── APP BAR ─────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar() {
    return PreferredSize(
      preferredSize: Size.fromHeight(_rechercheActive ? 64 : 64),
      child: Container(
        color: Colors.white,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: _rechercheActive
                  ? _BarreRecherche(
                      ctrl: _searchCtrl,
                      onChanged: (v) => context
                          .read<MessageProvider>()
                          .rechercherConversations(v),
                      onFermer: () {
                        setState(() => _rechercheActive = false);
                        _searchCtrl.clear();
                        context
                            .read<MessageProvider>()
                            .rechercherConversations('');
                      },
                    )
                  : Row(
                      children: [
                        // Bouton retour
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
                        // Recherche
                        GestureDetector(
                          onTap: () =>
                              setState(() => _rechercheActive = true),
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

        if (msgProvider.chargement) return const _ConversationsSkeleton();

        if (msgProvider.erreur != null) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.wifi_off_rounded,
                    size: 48, color: KademiColors.bleuMoyen),
                const SizedBox(height: 12),
                Text(msgProvider.erreur!,
                    style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 13,
                        color: KademiColors.texteSecondaire)),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () => _charger(),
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

        final conversations = msgProvider.conversations;

        if (conversations.isEmpty) {
          return _ConversationsVide(
            onNouvelleDiscussion: () => _nouvelleDiscussion(context, user.id,
                user.name),
          );
        }

        return RefreshIndicator(
          color: KademiColors.bleuProfond,
          onRefresh: () async => msgProvider.rafraichir(user.id),
          child: ListView.separated(
            itemCount: conversations.length,
            separatorBuilder: (_, __) => const Divider(
              height: 1,
              indent: 72,
              color: KademiColors.separateur,
            ),
            itemBuilder: (_, i) {
              final conv = conversations[i];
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
            },
          ),
        );
      },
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
              borderRadius: BorderRadius.circular(16)),
          onPressed: () {
            HapticFeedback.lightImpact();
            _afficherChoixType(context, user.id, user.name);
          },
          child: const Icon(Icons.edit_rounded,
              color: Colors.white, size: 22),
        );
      },
    );
  }

  // ─── NOUVEAU CHAT ─────────────────────────────────────────
  void _afficherChoixType(
      BuildContext context, String userId, String userName) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: KademiColors.separateur,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text('Nouvelle discussion',
                style: TextStyle(
                    fontFamily: 'Poppins', fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: KademiColors.textePrincipal)),
            const SizedBox(height: 16),
            _ChoixTypeItem(
              icon: Icons.person_rounded,
              couleur: KademiColors.bleuCyan,
              titre: 'Message direct',
              sousTitre: 'Discuter avec un étudiant',
              onTap: () {
                Navigator.pop(context);
                _nouvelleDiscussion(context, userId, userName);
              },
            ),
            const SizedBox(height: 10),
            _ChoixTypeItem(
              icon: Icons.group_rounded,
              couleur: const Color(0xFF7C3AED),
              titre: 'Nouveau groupe',
              sousTitre: 'Créer une discussion de groupe',
              onTap: () {
                Navigator.pop(context);
                CreerGroupeSheet.afficher(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _nouvelleDiscussion(
      BuildContext context, String userId, String userName) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _RechercheUtilisateur(
        monId: userId,
        monNom: userName,
      ),
    );
  }
}

// ─── Recherche utilisateur pour direct ───────────────────────
class _RechercheUtilisateur extends StatefulWidget {
  final String monId;
  final String monNom;

  const _RechercheUtilisateur({
    required this.monId,
    required this.monNom,
  });

  @override
  State<_RechercheUtilisateur> createState() =>
      _RechercheUtilisateurState();
}

class _RechercheUtilisateurState extends State<_RechercheUtilisateur> {
  final _searchCtrl = TextEditingController();
  final _service = MessageService();
  List<Map<String, dynamic>> _resultats = [];
  bool _chargement = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _chercher(String query) async {
    if (query.trim().isEmpty) {
      setState(() => _resultats = []);
      return;
    }
    setState(() => _chargement = true);
    final res = await _service.chercherUtilisateurs(query);
    setState(() {
      _resultats = res.where((u) => u['id'] != widget.monId).toList();
      _chargement = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.75,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 16, 12),
              child: Row(
                children: [
                  const Text('Nouvelle conversation',
                      style: TextStyle(
                          fontFamily: 'Poppins', fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: KademiColors.textePrincipal)),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded,
                        color: KademiColors.texteSecondaire),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _searchCtrl,
                autofocus: true,
                onChanged: _chercher,
                style: const TextStyle(
                    fontFamily: 'Poppins', fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'Rechercher un étudiant...',
                  hintStyle: const TextStyle(
                      fontFamily: 'Poppins',
                      color: KademiColors.texteSecondaire),
                  prefixIcon: const Icon(Icons.search_rounded,
                      color: KademiColors.bleuMoyen, size: 20),
                  suffixIcon: _chargement
                      ? const Padding(
                          padding: EdgeInsets.all(12),
                          child: SizedBox(
                            width: 16, height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: KademiColors.bleuProfond),
                          ),
                        )
                      : null,
                  filled: true,
                  fillColor: KademiColors.fondChamp,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                        color: KademiColors.bleuProfond, width: 1.5),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _resultats.isEmpty
                  ? Center(
                      child: Text(
                        _searchCtrl.text.isEmpty
                            ? 'Tape un nom pour rechercher'
                            : 'Aucun étudiant trouvé',
                        style: const TextStyle(
                            fontFamily: 'Poppins', fontSize: 13,
                            color: KademiColors.texteSecondaire),
                      ),
                    )
                  : ListView.builder(
                      itemCount: _resultats.length,
                      itemBuilder: (_, i) {
                        final u = _resultats[i];
                        return ListTile(
                          onTap: () async {
                            Navigator.pop(context);
                            final conv = await context
                                .read<MessageProvider>()
                                .creerDirect(
                                  monId: widget.monId,
                                  monNom: widget.monNom,
                                  autreId: u['id'],
                                  autreNom: u['name'],
                                );
                            if (context.mounted) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ConversationScreen(
                                    conversation: conv,
                                    monId: widget.monId,
                                    monNom: widget.monNom,
                                  ),
                                ),
                              );
                            }
                          },
                          leading: CircleAvatar(
                            backgroundColor: KademiColors.bleuProfond,
                            backgroundImage: u['photo_url'] != null
                                ? NetworkImage(u['photo_url'])
                                : null,
                            child: u['photo_url'] == null
                                ? Text(
                                    (u['name'] as String)
                                        .substring(0, 1)
                                        .toUpperCase(),
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700))
                                : null,
                          ),
                          title: Text(u['name'] ?? '',
                              style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: KademiColors.textePrincipal)),
                          subtitle: u['niveau'] != null
                              ? Text(u['niveau'],
                                  style: const TextStyle(
                                      fontFamily: 'Poppins',
                                      fontSize: 12,
                                      color: KademiColors.texteSecondaire))
                              : null,
                          trailing: const Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 14,
                              color: KademiColors.texteSecondaire),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Widgets utilitaires ──────────────────────────────────────
class _BarreRecherche extends StatelessWidget {
  final TextEditingController ctrl;
  final void Function(String) onChanged;
  final VoidCallback onFermer;

  const _BarreRecherche({
    required this.ctrl,
    required this.onChanged,
    required this.onFermer,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 40,
            decoration: BoxDecoration(
              color: KademiColors.fondChamp,
              borderRadius: BorderRadius.circular(12),
            ),
            child: TextField(
              controller: ctrl,
              autofocus: true,
              onChanged: onChanged,
              style: const TextStyle(
                  fontFamily: 'Poppins', fontSize: 14),
              decoration: const InputDecoration(
                hintText: 'Rechercher...',
                hintStyle: TextStyle(
                    fontFamily: 'Poppins',
                    color: KademiColors.texteSecondaire),
                prefixIcon: Icon(Icons.search_rounded,
                    color: KademiColors.bleuMoyen, size: 18),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        TextButton(
          onPressed: onFermer,
          child: const Text('Annuler',
              style: TextStyle(
                  fontFamily: 'Poppins',
                  color: KademiColors.bleuProfond)),
        ),
      ],
    );
  }
}

class _ChoixTypeItem extends StatelessWidget {
  final IconData icon;
  final Color couleur;
  final String titre;
  final String sousTitre;
  final VoidCallback onTap;

  const _ChoixTypeItem({
    required this.icon,
    required this.couleur,
    required this.titre,
    required this.sousTitre,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: couleur.withOpacity(0.05),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: couleur.withOpacity(0.2)),
        ),
        child: Row(
          children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                color: couleur.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: couleur, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titre,
                      style: const TextStyle(
                          fontFamily: 'Poppins', fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: KademiColors.textePrincipal)),
                  Text(sousTitre,
                      style: const TextStyle(
                          fontFamily: 'Poppins', fontSize: 12,
                          color: KademiColors.texteSecondaire)),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded,
                size: 14, color: couleur.withOpacity(0.6)),
          ],
        ),
      ),
    );
  }
}

class _ConversationsVide extends StatelessWidget {
  final VoidCallback onNouvelleDiscussion;

  const _ConversationsVide({required this.onNouvelleDiscussion});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72, height: 72,
            decoration: BoxDecoration(
              color: KademiColors.bleuProfond.withOpacity(0.06),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.forum_outlined,
                size: 34, color: KademiColors.bleuMoyen),
          ),
          const SizedBox(height: 16),
          const Text('Aucune conversation',
              style: TextStyle(
                  fontFamily: 'Poppins', fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: KademiColors.textePrincipal)),
          const SizedBox(height: 6),
          const Text('Commence une discussion\navec un étudiant.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontFamily: 'Poppins', fontSize: 13,
                  color: KademiColors.texteSecondaire, height: 1.6)),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: onNouvelleDiscussion,
            icon: const Icon(Icons.edit_rounded, size: 16),
            label: const Text('Nouvelle discussion',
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

class _ConversationsSkeleton extends StatefulWidget {
  const _ConversationsSkeleton();

  @override
  State<_ConversationsSkeleton> createState() =>
      _ConversationsSkeletonState();
}

class _ConversationsSkeletonState extends State<_ConversationsSkeleton>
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
            padding: const EdgeInsets.symmetric(
                horizontal: 16, vertical: 12),
            child: Row(
              children: [
                CircleAvatar(radius: 26, backgroundColor: shimmer),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                          height: 12, width: 140,
                          decoration: BoxDecoration(
                              color: shimmer,
                              borderRadius: BorderRadius.circular(4))),
                      const SizedBox(height: 8),
                      Container(
                          height: 10, width: 200,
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