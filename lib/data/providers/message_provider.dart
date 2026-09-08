// lib/data/providers/message_provider.dart
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../modeles/conversation_model.dart';
import '../modeles/message_model.dart';
import '../services/message_service.dart';

class MessageProvider extends ChangeNotifier {
  final MessageService _service = MessageService();

  List<ConversationModel> _conversations = [];
  bool _chargement = false;
  String? _erreur;
  String _recherche = '';

  // Canal Realtime conversations
  RealtimeChannel? _canalConversations;

  // ── Getters ─────────────────────────────────────────────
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

  // Total non lus — pour le badge dans la bottom nav
  int get totalNonLus => _conversations.fold(0, (sum, c) => sum + c.nonLus);

  // ── INITIALISER ─────────────────────────────────────────
  Future<void> initialiser(String userId) async {
    _chargement = true;
    _erreur = null;
    notifyListeners();

    try {
      _conversations = await _service.chargerConversations(userId);
      _abonnerConversations(userId);
    } catch (e) {
      _erreur = 'Impossible de charger les messages';
    } finally {
      _chargement = false;
      notifyListeners();
    }
  }

  // ── CRÉER CONVERSATION DIRECTE ───────────────────────────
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
    // Ajouter si pas déjà présent
    if (!_conversations.any((c) => c.id == conv.id)) {
      _conversations.insert(0, conv);
      notifyListeners();
    }
    return conv;
  }

  // ── CRÉER UN GROUPE ──────────────────────────────────────
  Future<ConversationModel> creerGroupe({
    required String creePar,
    required String creeurNom,
    required String nom,
    required List<Map<String, String>> membres,
  }) async {
    final conv = await _service.creerGroupe(
      creePar: creePar,
      creeurNom: creeurNom,
      nom: nom,
      membres: membres,
    );
    _conversations.insert(0, conv);
    notifyListeners();
    return conv;
  }

  // ── MISE À JOUR DERNIER MESSAGE (appelé depuis ConversationScreen) ─
  void mettreAJourDernierMessage(
    String convId,
    String message,
    DateTime activite,
  ) {
    final index = _conversations.indexWhere((c) => c.id == convId);
    if (index == -1) return;

    final conv = _conversations[index];
    // Recréer avec nouvelles valeurs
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
      membresApercu: conv.membresApercu, 
      autreUtilisateurRole: conv.autreUtilisateurRole, 
      membres: conv.membres,
      nonLus: 0,
    );

    _conversations.removeAt(index);
    _conversations.insert(0, mise);
    notifyListeners();
  }

  // ── RECHERCHE ────────────────────────────────────────────
  void rechercherConversations(String query) {
    _recherche = query;
    notifyListeners();
  }

  // ── REALTIME ─────────────────────────────────────────────
  void _abonnerConversations(String userId) {
    _canalConversations = _service.ecouterConversations(userId, () async {
      _conversations = await _service.chargerConversations(userId);
      notifyListeners();
    });
  }

  // ── RAFRAÎCHIR ───────────────────────────────────────────
  Future<void> rafraichir(String userId) async {
    await initialiser(userId);
  }

  @override
  void dispose() {
    _canalConversations?.unsubscribe();
    super.dispose();
  }
}
