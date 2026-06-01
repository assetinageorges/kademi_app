// lib/views/messages/conversation_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/modeles/conversation_model.dart';
import 'package:kademi_app/data/modeles/message_model.dart';
import 'package:kademi_app/data/providers/message_provider.dart';
import 'package:kademi_app/data/services/message_service.dart';
import 'package:kademi_app/views/widgets-reutile/creer_publication/widgets/image_picker_sheet.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'widgets/message_bubble.dart';
import 'widgets/message_input.dart';

class ConversationScreen extends StatefulWidget {
  final ConversationModel conversation;
  final String monId;
  final String monNom;
  final String? monPhoto;

  const ConversationScreen({
    super.key,
    required this.conversation,
    required this.monId,
    required this.monNom,
    this.monPhoto,
  });

  @override
  State<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends State<ConversationScreen> {
  final MessageService _service = MessageService();
  final ScrollController _scrollCtrl = ScrollController();

  List<MessageModel> _messages = [];
  bool _chargement = true;
  bool _envoi = false;
  bool _quelquUnEcrit = false;
  MessageModel? _replyMessage;

  // Map id → message pour retrouver les messages cités
  final Map<String, MessageModel> _cache = {};

  RealtimeChannel? _canal;

  @override
  void initState() {
    super.initState();
    _chargerMessages();
    _abonner();
  }

  @override
  void dispose() {
    _canal?.unsubscribe();
    _scrollCtrl.dispose();
    super.dispose();
  }

  // ─── CHARGEMENT ──────────────────────────────────────────
  Future<void> _chargerMessages() async {
    try {
      final msgs = await _service.chargerMessages(widget.conversation.id);
      for (final m in msgs) _cache[m.id] = m;
      setState(() {
        _messages = msgs;
        _chargement = false;
      });
      _scrollerEnBas();
    } catch (e) {
      setState(() => _chargement = false);
    }
  }

  // ─── REALTIME ────────────────────────────────────────────
  void _abonner() {
    _canal = _service.ecouterMessages(
      widget.conversation.id,
      (nouveau) {
        // Ignorer si c'est le mien (déjà ajouté optimistement)
        if (nouveau.expediteurId == widget.monId &&
            _messages.any((m) => m.id == nouveau.id)) return;
        _cache[nouveau.id] = nouveau;
        setState(() => _messages.add(nouveau));
        _scrollerEnBas();
        // Marquer comme lu
        _service.marquerLu(nouveau.id, widget.monId);
      },
      (id) => setState(() {
        _messages.removeWhere((m) => m.id == id);
        _cache.remove(id);
      }),
    );
  }

  // ─── ENVOYER TEXTE ───────────────────────────────────────
  Future<void> _envoyer(String contenu) async {
    if (contenu.isEmpty || _envoi) return;
    HapticFeedback.lightImpact();

    final replyId = _replyMessage?.id;
    setState(() {
      _replyMessage = null;
      _envoi = true;
    });

    // Message optimiste
    final optimiste = MessageModel(
      id: 'tmp_${DateTime.now().millisecondsSinceEpoch}',
      conversationId: widget.conversation.id,
      expediteurId: widget.monId,
      expediteurNom: widget.monNom,
      expediteurPhoto: widget.monPhoto,
      contenu: contenu,
      type: 'texte',
      replyTo: replyId,
      luPar: [widget.monId],
      createdAt: DateTime.now(),
    );
    setState(() => _messages.add(optimiste));
    _scrollerEnBas();

    try {
      final reel = await _service.envoyerMessage(
        convId: widget.conversation.id,
        expediteurId: widget.monId,
        expediteurNom: widget.monNom,
        expediteurPhoto: widget.monPhoto,
        contenu: contenu,
        replyTo: replyId,
      );
      _cache[reel.id] = reel;
      setState(() {
        _messages.removeWhere((m) => m.id == optimiste.id);
        _messages.add(reel);
      });

      // Mettre à jour la liste des conversations
      if (mounted) {
        context.read<MessageProvider>().mettreAJourDernierMessage(
          widget.conversation.id,
          contenu,
          DateTime.now(),
        );
      }
    } catch (_) {
      // Retirer le message optimiste en cas d'erreur
      setState(() => _messages.removeWhere((m) => m.id == optimiste.id));
    } finally {
      if (mounted) setState(() => _envoi = false);
    }
  }

  // ─── ENVOYER IMAGE ───────────────────────────────────────
  void _envoyerImage() {
    ImagePickerSheet.afficher(
      context,
      bucket: 'messages',
      uid: widget.monId,
      dossier: 'images',
      onImage: (url) async {
        if (url == null) return;
        await _service.envoyerMessage(
          convId: widget.conversation.id,
          expediteurId: widget.monId,
          expediteurNom: widget.monNom,
          expediteurPhoto: widget.monPhoto,
          contenu: '📷 Image',
          type: 'image',
          imageUrl: url,
        );
      },
    );
  }

  // ─── SUPPRIMER ───────────────────────────────────────────
  Future<void> _supprimerMessage(MessageModel msg) async {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
        title: const Text('Supprimer ce message ?',
            style: TextStyle(
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w700, fontSize: 15)),
        content: const Text(
            'Ce message sera supprimé pour tout le monde.',
            style: TextStyle(fontFamily: 'Poppins', fontSize: 13)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler',
                style: TextStyle(fontFamily: 'Poppins')),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await _service.supprimerMessage(msg.id);
              setState(() {
                _messages.removeWhere((m) => m.id == msg.id);
                _cache.remove(msg.id);
              });
            },
            child: const Text('Supprimer',
                style: TextStyle(
                    fontFamily: 'Poppins',
                    color: KademiColors.erreur,
                    fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  void _scrollerEnBas({bool anime = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        if (anime) {
          _scrollCtrl.animateTo(
            _scrollCtrl.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        } else {
          _scrollCtrl.jumpTo(_scrollCtrl.position.maxScrollExtent);
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final nom = widget.conversation.nomAffiche(widget.monId);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: KademiColors.fondGeneral,

        // ── AppBar ───────────────────────────────────────
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(64),
          child: Container(
            color: Colors.white,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 8),
                child: Row(
                  children: [
                    // Retour
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 20,
                        color: KademiColors.bleuProfond,
                      ),
                    ),

                    // Avatar
                    _AvatarAppBar(
                      conversation: widget.conversation,
                      monId: widget.monId,
                    ),
                    const SizedBox(width: 10),

                    // Nom + statut
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            nom,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              color: KademiColors.textePrincipal,
                            ),
                          ),
                          if (_quelquUnEcrit)
                            const Text(
                              'en train d\'écrire...',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 11,
                                color: KademiColors.bleuCyan,
                                fontStyle: FontStyle.italic,
                              ),
                            )
                          else if (widget.conversation.estGroupe)
                            Text(
                              '${widget.conversation.membres.length} membres',
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 11,
                                color: KademiColors.texteSecondaire,
                              ),
                            ),
                        ],
                      ),
                    ),

                    // Actions
                    IconButton(
                      onPressed: () {},
                      icon: const Icon(
                        Icons.more_vert_rounded,
                        color: KademiColors.bleuProfond,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),

        // ── Body : liste de messages ──────────────────────
        body: Column(
          children: [
            Expanded(
              child: _chargement
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: KademiColors.bleuProfond,
                        strokeWidth: 2,
                      ),
                    )
                  : _messages.isEmpty
                      ? const _ChatVide()
                      : _buildListe(),
            ),

            // ── Barre de saisie ──────────────────────────
            MessageInput(
              onEnvoyer: _envoyer,
              onEnvoyerImage: _envoyerImage,
              replyMessage: _replyMessage,
              onAnnulerReply: () => setState(() => _replyMessage = null),
              onTyping: (frappe) {
                // TODO : envoyer signal typing via Supabase Presence
              },
            ),
          ],
        ),
      ),
    );
  }

  // ─── LISTE DES MESSAGES ───────────────────────────────────
  Widget _buildListe() {
    return ListView.builder(
      controller: _scrollCtrl,
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: _messages.length,
      itemBuilder: (_, i) {
        final msg = _messages[i];
        final estMoi = msg.expediteurId == widget.monId;
        final precedent = i > 0 ? _messages[i - 1] : null;

        // Séparateur de date
        final afficherDate =
            precedent == null || !msg.memJourQue(precedent);

        // Afficher avatar si le message précédent est d'un autre auteur
        final afficherAvatar = !estMoi &&
            (precedent == null ||
                precedent.expediteurId != msg.expediteurId);

        // Afficher nom dans les groupes
        final afficherNom = widget.conversation.estGroupe &&
            !estMoi &&
            afficherAvatar;

        // Message cité
        final replyMsg =
            msg.replyTo != null ? _cache[msg.replyTo] : null;

        return Column(
          children: [
            if (afficherDate)
              DateSeparateur(date: msg.createdAt),
            MessageBubble(
              message: msg,
              estMoi: estMoi,
              afficherAvatar: afficherAvatar,
              afficherNom: afficherNom,
              replyMessage: replyMsg,
              onReply: (m) => setState(() => _replyMessage = m),
              onSupprimer: _supprimerMessage,
            ),
          ],
        );
      },
    );
  }
}

// ─── Avatar dans l'AppBar ────────────────────────────────────
class _AvatarAppBar extends StatelessWidget {
  final ConversationModel conversation;
  final String monId;

  const _AvatarAppBar({
    required this.conversation,
    required this.monId,
  });

  @override
  Widget build(BuildContext context) {
    final couleur = conversation.estClasse
        ? const Color(0xFFD97706)
        : conversation.estGroupe
            ? const Color(0xFF7C3AED)
            : KademiColors.bleuProfond;

    final initiales = conversation.initiales(monId);

    return CircleAvatar(
      radius: 20,
      backgroundColor: couleur,
      backgroundImage: conversation.photoUrl != null
          ? NetworkImage(conversation.photoUrl!)
          : null,
      child: conversation.photoUrl == null
          ? Text(
              initiales,
              style: const TextStyle(
                color: Colors.white,
                fontFamily: 'Poppins',
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            )
          : null,
    );
  }
}

// ─── État vide ────────────────────────────────────────────────
class _ChatVide extends StatelessWidget {
  const _ChatVide();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: KademiColors.bleuProfond.withOpacity(0.06),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.chat_bubble_outline_rounded,
              size: 30,
              color: KademiColors.bleuMoyen,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Démarrez la conversation !',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: KademiColors.textePrincipal,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Envoie un premier message.',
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
}