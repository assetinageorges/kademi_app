// lib/views/messages/conversation_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async'; // ← Timer
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/core/navigation/navigation_state.dart';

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

  String _texteTyping() {
    final noms = _utilisateursEnTrain.keys
        .map(
          (id) => _cache.values
              .firstWhere(
                (m) => m.expediteurId == id,
                orElse: () => _messages.firstWhere(
                  (m) => m.expediteurId == id,
                  orElse: () => _messages.first,
                ),
              )
              .expediteurNom
              .split(' ')
              .first,
        )
        .toList();

    if (noms.isEmpty) return '';
    if (noms.length == 1) return '${noms[0]} est en train d\'écrire...';
    return '${noms.join(', ')} écrivent...';
  }

  // Map id → message pour retrouver les messages cités
  final Map<String, MessageModel> _cache = {};

  RealtimeChannel? _canal;
  RealtimeChannel? _canalPresence;
  RealtimeChannel? _canalLectures;
  final Map<String, bool> _utilisateursEnTrain = {}; // userId → frappe
  final Set<String> _utilisateursEnLigne = {};
  Timer? _typingTimer; // Pour arrêter le typing après 2s sans frappe

  @override
  void initState() {
    super.initState();
    // ① S'abonner d'abord — ne rien rater
    _abonner();
    _abonnerLectures();
    _rejoindrePresence();

    // ② Charger ensuite — les messages reçus pendant le chargement
    //    seront captés par le canal déjà actif
    _chargerMessages();

    // Marquer tous les messages comme lus à l'ouverture
    _service.marquerTousLus(widget.conversation.id, widget.monId);

    // ← Signaler qu'on entre dans cette conversation
    NavigationState.instance.ouvrirConversation(widget.conversation.id);
  }

  @override
  void dispose() {
    // ← Signaler qu'on quitte la conversation
    NavigationState.instance.fermerConversation();

    _canalPresence?.unsubscribe();
    _canalLectures?.unsubscribe();
    _canal?.unsubscribe();
    _scrollCtrl.dispose();
    _typingTimer?.cancel();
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
        // ← Vérifier par ID réel (pas tmp_xxx) ET par contenu+heure
        final dejaDans = _messages.any(
          (m) =>
              m.id == nouveau.id ||
              // Doublon optimiste : même expéditeur + même contenu + < 5s d'écart
              (m.expediteurId == nouveau.expediteurId &&
                  m.contenu == nouveau.contenu &&
                  nouveau.createdAt.difference(m.createdAt).inSeconds.abs() <
                      5 &&
                  m.id.startsWith('tmp_')),
        );

        if (dejaDans) {
          // Remplacer le message optimiste par le vrai
          setState(() {
            _messages.removeWhere(
              (m) =>
                  m.id.startsWith('tmp_') &&
                  m.contenu == nouveau.contenu &&
                  m.expediteurId == nouveau.expediteurId,
            );
            _messages.add(nouveau);
            _cache[nouveau.id] = nouveau;
          });
          return;
        }

        // Nouveau message d'un autre utilisateur
        _cache[nouveau.id] = nouveau;
        setState(() => _messages.add(nouveau));
        _scrollerEnBas();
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
      createdAt: DateTime.now(),
      luParMoi: true,
      lecturesCount: 0,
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
      _notifierMembres(contenu);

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

  // ─── NOTIFIER LES AUTRES MEMBRES ─────────────────────────────
  Future<void> _notifierMembres(String contenu) async {
    // Récupérer les autres membres de la conversation
    final autresMembers = widget.conversation.membres
        .where((m) => m.userId != widget.monId)
        .toList();

    for (final membre in autresMembers) {
      await _service.notifierNouveauMessage(
        destinataireId: membre.userId,
        expediteurNom: widget.monNom,
        contenu: contenu,
        convId: widget.conversation.id,
      );
    }
  }

  // ─── SUPPRIMER ───────────────────────────────────────────
  Future<void> _supprimerMessage(MessageModel msg) async {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Supprimer ce message ?',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
        content: const Text(
          'Ce message sera supprimé pour tout le monde.',
          style: TextStyle(fontFamily: 'Poppins', fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Annuler',
              style: TextStyle(fontFamily: 'Poppins'),
            ),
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
            child: const Text(
              'Supprimer',
              style: TextStyle(
                fontFamily: 'Poppins',
                color: KademiColors.erreur,
                fontWeight: FontWeight.w600,
              ),
            ),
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
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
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
                          const SizedBox(height: 1),
                          // ── Sous-titre dynamique ──────────────────
                          if (_quelquUnEcrit)
                            Text(
                              _texteTyping(),
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 11,
                                color: KademiColors.bleuCyan,
                                fontStyle: FontStyle.italic,
                              ),
                            )
                          else if (!(widget.conversation.estGroupe ||
                                  widget.conversation.estCommunaute) &&
                              _utilisateursEnLigne.isNotEmpty)
                            Row(
                              children: const [
                                _PointEnLigne(),
                                SizedBox(width: 4),
                                Text(
                                  'En ligne',
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 11,
                                    color: Color(0xFF059669),
                                  ),
                                ),
                              ],
                            )
                          else if (widget.conversation.estGroupe ||
                              widget.conversation.estCommunaute)
                            Text(
                              '${widget.conversation.membres.length} membres'
                              '${_utilisateursEnLigne.isNotEmpty ? ' · ${_utilisateursEnLigne.length} en ligne' : ''}',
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
                // envoyer signal typing via Supabase Presence
                if (_canalPresence != null) {
                  _service.envoyerTyping(
                    canal: _canalPresence!,
                    userId: widget.monId,
                    userNom: widget.monNom,
                    frappe: frappe,
                  );
                }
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
        final afficherDate = precedent == null || !msg.memJourQue(precedent);

        // Afficher avatar si le message précédent est d'un autre auteur
        final afficherAvatar =
            !estMoi &&
            (precedent == null || precedent.expediteurId != msg.expediteurId);

        // Afficher nom dans les groupes
        final afficherNom =
            (widget.conversation.estGroupe ||
                widget.conversation.estCommunaute) &&
            !estMoi &&
            afficherAvatar;
        // Message cité
        final replyMsg = msg.replyTo != null ? _cache[msg.replyTo] : null;

        return Column(
          children: [
            if (afficherDate) DateSeparateur(date: msg.createdAt),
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

  void _rejoindrePresence() {
    _canalPresence = _service.rejoindrePresence(
      convId: widget.conversation.id,
      userId: widget.monId,
      userNom: widget.monNom,
      onPresenceChange: (utilisateurs) {
        if (!mounted) return;
        final enLigne = <String>{};
        for (final u in utilisateurs) {
          final uid = u['user_id'] as String? ?? '';
          if (uid != widget.monId) enLigne.add(uid);
        }
        setState(
          () => _utilisateursEnLigne
            ..clear()
            ..addAll(enLigne),
        );
      },
    );

    _service.ecouterTyping(
      canal: _canalPresence!,
      monId: widget.monId,
      onTyping: (userId, nom, frappe) {
        if (!mounted) return;
        setState(() {
          if (frappe) {
            _utilisateursEnTrain[userId] = true;
          } else {
            _utilisateursEnTrain.remove(userId);
          }
          _quelquUnEcrit = _utilisateursEnTrain.isNotEmpty;
        });
      },
    );
  }

  // ─── MÉTHODE _abonnerLectures — au niveau de la classe ────────
  void _abonnerLectures() {
    _canalLectures = _service.ecouterLectures(widget.conversation.id, (
      messageId,
    ) {
      if (!mounted) return;
      setState(() {
        final index = _messages.indexWhere((m) => m.id == messageId);
        if (index != -1) {
          final msg = _messages[index];
          // N'incrémenter que si c'est MON message lu par quelqu'un d'autre
          if (msg.expediteurId == widget.monId) {
            _messages[index] = msg.copyWith(
              lecturesCount: msg.lecturesCount + 1,
            );
            _cache[messageId] = _messages[index];
          }
        }
      });
    });
  }
}

// ─── Avatar dans l'AppBar ────────────────────────────────────
class _AvatarAppBar extends StatelessWidget {
  final ConversationModel conversation;
  final String monId;

  const _AvatarAppBar({required this.conversation, required this.monId});

  @override
  Widget build(BuildContext context) {
    final estMultiUtilisateur =
        conversation.estGroupe || conversation.estCommunaute;
    final couleur = estMultiUtilisateur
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

class _PointEnLigne extends StatefulWidget {
  const _PointEnLigne();

  @override
  State<_PointEnLigne> createState() => _PointEnLigneState();
}

class _PointEnLigneState extends State<_PointEnLigne>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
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
      builder: (_, __) => Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          color: Color.lerp(
            const Color(0xFF059669),
            const Color(0xFF34D399),
            _anim.value,
          ),
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}
