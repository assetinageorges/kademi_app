// lib/views/messages/widgets/creer_groupe_sheet.dart
import 'package:flutter/material.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/providers/auth_provider.dart';
import 'package:kademi_app/data/providers/message_provider.dart';
import 'package:kademi_app/data/services/message_service.dart';
import 'package:provider/provider.dart';

class CreerGroupeSheet extends StatefulWidget {
  const CreerGroupeSheet({super.key});

  static Future<void> afficher(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const CreerGroupeSheet(),
    );
  }

  @override
  State<CreerGroupeSheet> createState() => _CreerGroupeSheetState();
}

class _CreerGroupeSheetState extends State<CreerGroupeSheet> {
  final _nomCtrl = TextEditingController();
  final _searchCtrl = TextEditingController();
  final _service = MessageService();

  List<Map<String, dynamic>> _resultats = [];
  List<Map<String, dynamic>> _selectionnes = [];
  bool _chargement = false;
  bool _creation = false;

  bool get _peutCreer =>
      _nomCtrl.text.trim().isNotEmpty && _selectionnes.isNotEmpty;

  @override
  void dispose() {
    _nomCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _chercher(String query) async {
    if (query.trim().isEmpty) {
      setState(() => _resultats = []);
      return;
    }
    setState(() => _chargement = true);
    final resultats = await _service.chercherUtilisateurs(query);
    final monId = context.read<AuthProvider>().currentUser?.id ?? '';
    setState(() {
      _resultats = resultats
          .where((u) => u['id'] != monId)
          .toList();
      _chargement = false;
    });
  }

  void _toggleSelection(Map<String, dynamic> user) {
    setState(() {
      final existe = _selectionnes.any((u) => u['id'] == user['id']);
      if (existe) {
        _selectionnes.removeWhere((u) => u['id'] == user['id']);
      } else {
        _selectionnes.add(user);
      }
    });
  }

  Future<void> _creerGroupe() async {
    if (!_peutCreer) return;
    setState(() => _creation = true);

    try {
      final auth = context.read<AuthProvider>();
      final user = auth.currentUser!;

      await context.read<MessageProvider>().creerGroupe(
        creePar: user.id,
        creeurNom: user.name,
        nom: _nomCtrl.text.trim(),
        membres: _selectionnes
            .map((u) => {
                  'id': u['id'] as String,
                  'nom': u['name'] as String,
                })
            .toList(),
      );

      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur : $e'),
            backgroundColor: KademiColors.erreur,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _creation = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            // ── En-tête ──────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 16, 12),
              child: Row(
                children: [
                  const Text(
                    'Nouveau groupe',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: KademiColors.textePrincipal,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded,
                        color: KademiColors.texteSecondaire),
                  ),
                ],
              ),
            ),

            // ── Nom du groupe ────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _nomCtrl,
                onChanged: (_) => setState(() {}),
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 14,
                  color: KademiColors.textePrincipal,
                ),
                decoration: InputDecoration(
                  hintText: 'Nom du groupe',
                  hintStyle: const TextStyle(
                      fontFamily: 'Poppins',
                      color: KademiColors.texteSecondaire),
                  prefixIcon: const Icon(Icons.group_rounded,
                      color: KademiColors.bleuMoyen, size: 20),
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
            const SizedBox(height: 12),

            // ── Membres sélectionnés ─────────────────────
            if (_selectionnes.isNotEmpty)
              SizedBox(
                height: 64,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _selectionnes.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final u = _selectionnes[i];
                    return _ChipMembre(
                      nom: u['name'] ?? '',
                      onRetirer: () => _toggleSelection(u),
                    );
                  },
                ),
              ),

            // ── Recherche ────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: TextField(
                controller: _searchCtrl,
                onChanged: _chercher,
                style: const TextStyle(
                    fontFamily: 'Poppins', fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'Rechercher un étudiant...',
                  hintStyle: const TextStyle(
                      fontFamily: 'Poppins',
                      color: KademiColors.texteSecondaire,
                      fontSize: 13),
                  prefixIcon: const Icon(Icons.search_rounded,
                      color: KademiColors.bleuMoyen, size: 20),
                  suffixIcon: _chargement
                      ? const Padding(
                          padding: EdgeInsets.all(12),
                          child: SizedBox(
                            width: 16,
                            height: 16,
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
                ),
              ),
            ),

            // ── Résultats ────────────────────────────────
            Expanded(
              child: ListView.builder(
                itemCount: _resultats.length,
                itemBuilder: (_, i) {
                  final u = _resultats[i];
                  final selectionne =
                      _selectionnes.any((s) => s['id'] == u['id']);
                  return _ResultatUtilisateur(
                    user: u,
                    selectionne: selectionne,
                    onTap: () => _toggleSelection(u),
                  );
                },
              ),
            ),

            // ── Bouton créer ─────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _peutCreer && !_creation
                      ? _creerGroupe
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: KademiColors.bleuProfond,
                    disabledBackgroundColor:
                        KademiColors.bleuMoyen.withOpacity(0.4),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: _creation
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2),
                        )
                      : Text(
                          _selectionnes.isEmpty
                              ? 'Ajouter des membres'
                              : 'Créer le groupe (${_selectionnes.length})',
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChipMembre extends StatelessWidget {
  final String nom;
  final VoidCallback onRetirer;

  const _ChipMembre({required this.nom, required this.onRetirer});

  @override
  Widget build(BuildContext context) {
    final initiales = nom.trim().split(' ').take(2)
        .map((p) => p.isNotEmpty ? p[0] : '').join().toUpperCase();
    return Column(
      children: [
        Stack(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: KademiColors.bleuProfond,
              child: Text(initiales,
                  style: const TextStyle(
                      color: Colors.white, fontSize: 12,
                      fontWeight: FontWeight.w700)),
            ),
            Positioned(
              top: -2,
              right: -2,
              child: GestureDetector(
                onTap: onRetirer,
                child: Container(
                  width: 16,
                  height: 16,
                  decoration: const BoxDecoration(
                    color: KademiColors.erreur,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close_rounded,
                      size: 10, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          nom.split(' ').first,
          style: const TextStyle(
              fontFamily: 'Poppins', fontSize: 10,
              color: KademiColors.texteSecondaire),
        ),
      ],
    );
  }
}

class _ResultatUtilisateur extends StatelessWidget {
  final Map<String, dynamic> user;
  final bool selectionne;
  final VoidCallback onTap;

  const _ResultatUtilisateur({
    required this.user,
    required this.selectionne,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final nom = user['name'] ?? '';
    final photo = user['photo_url'] as String?;
    final niveau = user['niveau'] as String? ?? '';
    final initiales = nom.trim().split(' ').take(2)
        .map((p) => p.isNotEmpty ? p[0] : '').join().toUpperCase();

    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        radius: 22,
        backgroundColor: KademiColors.bleuProfond,
        backgroundImage: photo != null ? NetworkImage(photo) : null,
        child: photo == null
            ? Text(initiales,
                style: const TextStyle(
                    color: Colors.white, fontSize: 12,
                    fontWeight: FontWeight.w700))
            : null,
      ),
      title: Text(nom,
          style: const TextStyle(
              fontFamily: 'Poppins', fontSize: 14,
              fontWeight: FontWeight.w500,
              color: KademiColors.textePrincipal)),
      subtitle: niveau.isNotEmpty
          ? Text(niveau,
              style: const TextStyle(
                  fontFamily: 'Poppins', fontSize: 12,
                  color: KademiColors.texteSecondaire))
          : null,
      trailing: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: selectionne ? KademiColors.bleuProfond : Colors.transparent,
          shape: BoxShape.circle,
          border: Border.all(
            color: selectionne
                ? KademiColors.bleuProfond
                : KademiColors.separateur,
            width: 2,
          ),
        ),
        child: selectionne
            ? const Icon(Icons.check_rounded, size: 14, color: Colors.white)
            : null,
      ),
    );
  }
}