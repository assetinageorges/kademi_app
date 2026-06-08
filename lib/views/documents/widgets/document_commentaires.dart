// lib/views/documents/widgets/document_commentaires.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/modeles/document_model.dart';
import 'package:kademi_app/data/providers/auth_provider.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// ─── Modèle commentaire ───────────────────────────────────────
class CommentaireModel {
  final String id;
  final String documentId;
  final String auteurId;
  final String auteurNom;
  final String? auteurPhoto;
  final String contenu;
  final DateTime createdAt;
  final int likes;

  CommentaireModel({
    required this.id,
    required this.documentId,
    required this.auteurId,
    required this.auteurNom,
    this.auteurPhoto,
    required this.contenu,
    required this.createdAt,
    this.likes = 0,
  });

  factory CommentaireModel.depuisMap(Map<String, dynamic> map) {
    return CommentaireModel(
      id: map['id'] ?? '',
      documentId: map['document_id'] ?? '',
      auteurId: map['auteur_id'] ?? '',
      auteurNom: map['auteur_nom'] ?? '',
      auteurPhoto: map['auteur_photo'],
      contenu: map['contenu'] ?? '',
      createdAt: DateTime.parse(map['created_at']),
      likes: map['likes'] ?? 0,
    );
  }

  String get tempsRelatif {
    final diff = DateTime.now().difference(createdAt);
    if (diff.inMinutes < 60) return 'il y a ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'il y a ${diff.inHours}h';
    if (diff.inDays == 1) return 'hier';
    return '${createdAt.day}/${createdAt.month}/${createdAt.year}';
  }
}

// ─── Sheet commentaires ───────────────────────────────────────
class DocumentCommentairesSheet extends StatefulWidget {
  final DocumentModel doc;

  const DocumentCommentairesSheet({super.key, required this.doc});

  static void afficher(BuildContext context, DocumentModel doc) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DocumentCommentairesSheet(doc: doc),
    );
  }

  @override
  State<DocumentCommentairesSheet> createState() =>
      _DocumentCommentairesSheetState();
}

class _DocumentCommentairesSheetState
    extends State<DocumentCommentairesSheet> {
  final _supabase = Supabase.instance.client;
  final _ctrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  List<CommentaireModel> _commentaires = [];
  bool _chargement = true;
  bool _envoi = false;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _charger() async {
    try {
      final data = await _supabase
          .from('document_commentaires')
          .select()
          .eq('document_id', widget.doc.id)
          .order('created_at', ascending: true);
      setState(() {
        _commentaires = (data as List)
            .map((e) =>
                CommentaireModel.depuisMap(e as Map<String, dynamic>))
            .toList();
        _chargement = false;
      });
    } catch (e) {
      setState(() => _chargement = false);
    }
  }

  Future<void> _envoyer() async {
    final texte = _ctrl.text.trim();
    if (texte.isEmpty || _envoi) return;

    HapticFeedback.lightImpact();
    final auth = context.read<AuthProvider>();
    final user = auth.currentUser;
    if (user == null) return;

    setState(() => _envoi = true);
    _ctrl.clear();

    try {
      final data = await _supabase
          .from('document_commentaires')
          .insert({
            'document_id': widget.doc.id,
            'auteur_id': user.id,
            'auteur_nom': user.name,
            'auteur_photo': user.photoUrl,
            'contenu': texte,
          })
          .select()
          .single();

      setState(() {
        _commentaires.add(
          CommentaireModel.depuisMap(data as Map<String, dynamic>),
        );
      });

      // Scroller vers le bas
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollCtrl.hasClients) {
          _scrollCtrl.animateTo(
            _scrollCtrl.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    } catch (_) {
    } finally {
      if (mounted) setState(() => _envoi = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.75,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            // ── En-tête ──────────────────────────────
            _buildHeader(),

            const Divider(height: 1, color: KademiColors.separateur),

            // ── Liste des commentaires ────────────────
            Expanded(
              child: _chargement
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: KademiColors.bleuProfond,
                        strokeWidth: 2,
                      ),
                    )
                  : _commentaires.isEmpty
                      ? _buildVide()
                      : ListView.separated(
                          controller: _scrollCtrl,
                          padding: const EdgeInsets.all(16),
                          itemCount: _commentaires.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
                          itemBuilder: (_, i) => _CarteCommentaire(
                            commentaire: _commentaires[i],
                            monId: context
                                    .read<AuthProvider>()
                                    .currentUser
                                    ?.id ??
                                '',
                            onSupprimer: () => _supprimer(_commentaires[i]),
                          ),
                        ),
            ),

            const Divider(height: 1, color: KademiColors.separateur),

            // ── Saisie ────────────────────────────────
            _buildSaisie(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 16, 12),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Questions & Commentaires',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: KademiColors.textePrincipal,
                ),
              ),
              Text(
                widget.doc.titre,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  color: KademiColors.texteSecondaire,
                ),
              ),
            ],
          ),
          const Spacer(),
          if (_commentaires.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: KademiColors.bleuProfond.withOpacity(0.08),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${_commentaires.length}',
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
    );
  }

  Widget _buildVide() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: KademiColors.bleuProfond.withOpacity(0.06),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.chat_bubble_outline_rounded,
              size: 28,
              color: KademiColors.bleuMoyen,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Aucun commentaire',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: KademiColors.textePrincipal,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Pose la première question !',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              color: KademiColors.texteSecondaire,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSaisie() {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: Row(
          children: [
            // Avatar
            Consumer<AuthProvider>(
              builder: (_, auth, __) {
                final user = auth.currentUser;
                final initiale =
                    user?.name.substring(0, 1).toUpperCase() ?? 'K';
                return CircleAvatar(
                  radius: 18,
                  backgroundColor: KademiColors.bleuProfond,
                  backgroundImage: user?.photoUrl != null
                      ? NetworkImage(user!.photoUrl!)
                      : null,
                  child: user?.photoUrl == null
                      ? Text(
                          initiale,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        )
                      : null,
                );
              },
            ),
            const SizedBox(width: 8),

            // Champ texte
            Expanded(
              child: Container(
                constraints: const BoxConstraints(maxHeight: 100),
                decoration: BoxDecoration(
                  color: KademiColors.fondChamp,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: TextField(
                  controller: _ctrl,
                  maxLines: null,
                  textCapitalization: TextCapitalization.sentences,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13,
                    color: KademiColors.textePrincipal,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'Pose une question...',
                    hintStyle: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      color: KademiColors.texteSecondaire,
                    ),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),

            // Bouton envoyer
            GestureDetector(
              onTap: _envoi ? null : _envoyer,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _ctrl.text.trim().isNotEmpty
                      ? KademiColors.bleuProfond
                      : KademiColors.fondChamp,
                  shape: BoxShape.circle,
                ),
                child: _envoi
                    ? const Padding(
                        padding: EdgeInsets.all(10),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Icon(
                        Icons.send_rounded,
                        size: 18,
                        color: _ctrl.text.trim().isNotEmpty
                            ? Colors.white
                            : KademiColors.bleuMoyen,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _supprimer(CommentaireModel c) async {
    try {
      await _supabase
          .from('document_commentaires')
          .delete()
          .eq('id', c.id);
      setState(() => _commentaires.removeWhere((x) => x.id == c.id));
    } catch (_) {}
  }
}

// ─── Carte commentaire ────────────────────────────────────────
class _CarteCommentaire extends StatelessWidget {
  final CommentaireModel commentaire;
  final String monId;
  final VoidCallback onSupprimer;

  const _CarteCommentaire({
    required this.commentaire,
    required this.monId,
    required this.onSupprimer,
  });

  @override
  Widget build(BuildContext context) {
    final estMoi = commentaire.auteurId == monId;
    final initiales = commentaire.auteurNom
        .trim()
        .split(' ')
        .take(2)
        .map((p) => p.isNotEmpty ? p[0] : '')
        .join()
        .toUpperCase();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Avatar
        CircleAvatar(
          radius: 18,
          backgroundColor: KademiColors.bleuProfond,
          backgroundImage: commentaire.auteurPhoto != null
              ? NetworkImage(commentaire.auteurPhoto!)
              : null,
          child: commentaire.auteurPhoto == null
              ? Text(
                  initiales,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                )
              : null,
        ),
        const SizedBox(width: 10),

        // Bulle
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Nom + heure
              Row(
                children: [
                  Text(
                    commentaire.auteurNom,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: KademiColors.textePrincipal,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    commentaire.tempsRelatif,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 10,
                      color: KademiColors.texteSecondaire,
                    ),
                  ),
                  if (estMoi) ...[
                    const Spacer(),
                    GestureDetector(
                      onTap: onSupprimer,
                      child: const Icon(
                        Icons.delete_outline_rounded,
                        size: 15,
                        color: KademiColors.erreur,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 4),

              // Contenu
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: estMoi
                      ? KademiColors.bleuProfond.withOpacity(0.06)
                      : KademiColors.fondChamp,
                  borderRadius: const BorderRadius.only(
                    topRight: Radius.circular(14),
                    bottomLeft: Radius.circular(14),
                    bottomRight: Radius.circular(14),
                  ),
                ),
                child: Text(
                  commentaire.contenu,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13,
                    height: 1.4,
                    color: KademiColors.textePrincipal,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}