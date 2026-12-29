// lib/data/providers/message_provider.dart
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../modeles/conversation_model.dart';
import '../modeles/user_model.dart';
import '../services/message_service.dart';

class MessageProvider extends ChangeNotifier {
  final MessageService _service = MessageService();

  List<ConversationModel> _conversations = [];
  bool _chargement = false;
  bool _dernierChargementOk = true;
  bool _disposed = false;
  String? _erreur;
  String _recherche = '';

  RealtimeChannel? _canalConversations;

  bool get chargement => _chargement;
  String? get erreur => _erreur;

  List<ConversationModel> get conversations {
    if (_recherche.isEmpty) return _conversations;
    return _conversations.where((c) {
      return c.nom?.toLowerCase().contains(_recherche.toLowerCase()) ??
          c.membres.any(
            (m) => m.userNom.toLowerCase().contains(_recherche.toLowerCase()),
          );
    }).toList();
  }

  int get totalNonLus => _conversations.fold(0, (sum, c) => sum + c.nonLus);

  /// Les appels asynchrones peuvent se terminer après dispose().
  void _notifier() {
    if (!_disposed) notifyListeners();
  }

  Future<void> initialiser(String userId, {bool silencieux = false}) async {
    if (!silencieux) {
      _chargement = true;
      _erreur = null;
      _notifier();
    }
    try {
      _conversations = await _service.chargerConversations(userId);
      _erreur = null;
      _dernierChargementOk = true;
      _abonnerConversations(userId);
    } catch (e) {
      _dernierChargementOk = false;
      // Un rafraîchissement silencieux raté garde la liste affichée.
      if (!silencieux || _conversations.isEmpty) {
        _erreur = 'Impossible de charger les messages';
      }
    } finally {
      if (!silencieux) _chargement = false;
      _notifier();
    }
  }

  /// Rafraîchissement sans squelette. Renvoie false si l'actualisation a
  /// échoué, pour que l'écran puisse le signaler à l'utilisateur.
  Future<bool> rafraichir(String userId) async {
    await initialiser(userId, silencieux: true);
    return _dernierChargementOk;
  }

  Future<ConversationModel> creerDirect({
    required String monId,
    required String monNom,
    required String autreId,
    required String autreNom,
  }) async {
    final conv = await _service.creerDirect(
      monId: monId,
      monNom: monNom,
      autreId: autreId,
      autreNom: autreNom,
    );
    if (!_conversations.any((c) => c.id == conv.id)) {
      _conversations.insert(0, conv);
      _notifier();
    }
    return conv;
  }

  Future<ConversationModel> creerGroupe({
    required String creePar,
    required String creeurNom,
    required String nom,
    String? description,
    String? photoUrl,
    PorteeDiffusion? porteeDiffusion,
    String? cibleDiffusionId,
    String modeAdhesion = 'libre',
    required List<Map<String, String>> membres,
    String type = 'groupe',
  }) async {
    final conv = await _service.creerGroupe(
      creePar: creePar,
      creeurNom: creeurNom,
      nom: nom,
      description: description,
      photoUrl: photoUrl,
      porteeDiffusion: porteeDiffusion,
      cibleDiffusionId: cibleDiffusionId,
      modeAdhesion: modeAdhesion,
      membres: membres,
      type: type,
    );
    _conversations.insert(0, conv);
    _notifier();
    return conv;
  }

  void mettreAJourDernierMessage(
    String convId,
    String message,
    DateTime activite,
  ) {
    final index = _conversations.indexWhere((c) => c.id == convId);
    if (index == -1) return;

    final conv = _conversations[index];
    final mise = ConversationModel(
      id: conv.id,
      nom: conv.nom,
      type: conv.type,
      photoUrl: conv.photoUrl,
      creePar: conv.creePar,
      dernierMessage: message,
      derniereActivite: activite,
      createdAt: conv.createdAt,
      description: conv.description,
      membresCount: conv.membresCount,
      limiteMembres: conv.limiteMembres,
      statutValidation: conv.statutValidation,
      membresApercu: conv.membresApercu,
      autreUtilisateurRole: conv.autreUtilisateurRole,
      porteeDiffusion: conv.porteeDiffusion,
      cibleDiffusionId: conv.cibleDiffusionId,
      modeAdhesion: conv.modeAdhesion,
      membres: conv.membres,
      nonLus: 0,
    );

    _conversations.removeAt(index);
    _conversations.insert(0, mise);
    _notifier();
  }

  void rechercherConversations(String query) {
    _recherche = query;
    _notifier();
  }

  void _abonnerConversations(String userId) {
    _canalConversations?.unsubscribe(); // ferme l'ancien canal
    _canalConversations = _service.ecouterConversations(userId, () async {
      try {
        final liste = await _service.chargerConversations(userId);
        if (_disposed) return;
        _conversations = liste;
        _notifier();
      } catch (_) {
        // on garde la liste actuelle
      }
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _canalConversations?.unsubscribe();
    super.dispose();
  }
}
