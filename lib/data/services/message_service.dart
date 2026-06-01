// lib/data/services/message_service.dart
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../modeles/conversation_model.dart';
import '../modeles/message_model.dart';

class MessageService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // ── CONVERSATIONS ────────────────────────────────────────

  Future<List<ConversationModel>> chargerConversations(String userId) async {
    try {
      // Conversations où l'utilisateur est membre
      final membresData = await _supabase
          .from('conversation_membres')
          .select('conversation_id')
          .eq('user_id', userId);

      final ids = (membresData as List)
          .map((m) => m['conversation_id'] as String)
          .toList();

      if (ids.isEmpty) return [];

      final data = await _supabase
          .from('conversations')
          .select('*, conversation_membres(*)')
          .inFilter('id', ids)
          .order('derniere_activite', ascending: false);

      final conversations = (data as List).map((map) {
        final conv = ConversationModel.depuisMap(map);
        // On extrait les membres déjà inclus dans la réponse
        if (map['conversation_membres'] != null) {
          final membresList = map['conversation_membres'] as List;
          conv.membres = membresList
              .map<MembreModel>(
                (m) => MembreModel.depuisMap(m as Map<String, dynamic>),
              )
              .toList();
        } else {
          conv.membres = [];
        }
        return conv;
      }).toList();

      // Charger les membres pour chaque conversation
      // for (final conv in conversations) {
      //   conv.membres = await _chargerMembres(conv.id);
      // }

      return conversations;
    } catch (e) {
      debugPrint('Erreur chargement conversations : $e');
      rethrow;
    }
  }

  Future<List<MembreModel>> _chargerMembres(String convId) async {
    try {
      final data = await _supabase
          .from('conversation_membres')
          .select()
          .eq('conversation_id', convId);
      return (data as List)
          .map((e) => MembreModel.depuisMap(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  // ── CRÉER UNE CONVERSATION DIRECTE ───────────────────────

  Future<ConversationModel> creerDirect({
    required String monId,
    required String monNom,
    required String autreId,
    required String autreNom,
  }) async {
    try {
      // Vérifier si une conversation directe existe déjà
      final existante = await _trouverDirect(monId, autreId);
      if (existante != null) return existante;

      // Créer la conversation
      final convData = await _supabase
          .from('conversations')
          .insert({
            'type': 'direct',
            'cree_par': monId,
            'derniere_activite': DateTime.now().toIso8601String(),
          })
          .select('*, conversation_membres(*)')
          .single();

      final conv = ConversationModel.depuisMap(convData);

      // Ajouter les deux membres
      await _supabase.from('conversation_membres').insert([
        {
          'conversation_id': conv.id,
          'user_id': monId,
          'user_nom': monNom,
          'role': 'admin',
        },
        {
          'conversation_id': conv.id,
          'user_id': autreId,
          'user_nom': autreNom,
          'role': 'membre',
        },
      ]);

      // Recharger une fois pour avoir la liste des membres à jour
      final membresData = await _supabase
          .from('conversation_membres')
          .select()
          .eq('conversation_id', conv.id);

      conv.membres = List<MembreModel>.from(
        membresData.map((m) => MembreModel.depuisMap(m)),
      );
      return conv;
    } catch (e) {
      debugPrint('Erreur créer direct : $e');
      rethrow;
    }
  }

  Future<ConversationModel?> _trouverDirect(
    String userId1,
    String userId2,
  ) async {
    try {
      final m1 = await _supabase
          .from('conversation_membres')
          .select('conversation_id')
          .eq('user_id', userId1);

      final ids1 = (m1 as List)
          .map((m) => m['conversation_id'] as String)
          .toSet();

      final m2 = await _supabase
          .from('conversation_membres')
          .select('conversation_id')
          .eq('user_id', userId2);

      final ids2 = (m2 as List)
          .map((m) => m['conversation_id'] as String)
          .toSet();

      final communs = ids1.intersection(ids2);
      if (communs.isEmpty) return null;

      for (final id in communs) {
        final data = await _supabase
            .from('conversations')
            .select()
            .eq('id', id)
            .eq('type', 'direct')
            .maybeSingle();
        if (data != null) {
          final conv = ConversationModel.depuisMap(data);
          conv.membres = await _chargerMembres(conv.id);
          return conv;
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // ── CRÉER UN GROUPE ──────────────────────────────────────

  Future<ConversationModel> creerGroupe({
    required String creePar,
    required String creeurNom,
    required String nom,
    required List<Map<String, String>> membres,
    String type = 'groupe',
  }) async {
    try {
      final convData = await _supabase
          .from('conversations')
          .insert({
            'nom': nom,
            'type': type,
            'cree_par': creePar,
            'derniere_activite': DateTime.now().toIso8601String(),
          })
          .select()
          .single();

      final conv = ConversationModel.depuisMap(convData);

      // Membres : créateur admin + autres
      final membresMaps = [
        {
          'conversation_id': conv.id,
          'user_id': creePar,
          'user_nom': creeurNom,
          'role': 'admin',
        },
        ...membres.map(
          (m) => {
            'conversation_id': conv.id,
            'user_id': m['id'],
            'user_nom': m['nom'],
            'role': 'membre',
          },
        ),
      ];

      await _supabase.from('conversation_membres').insert(membresMaps);
      conv.membres = await _chargerMembres(conv.id);
      return conv;
    } catch (e) {
      debugPrint('Erreur créer groupe : $e');
      rethrow;
    }
  }

  // ── MESSAGES ─────────────────────────────────────────────

  Future<List<MessageModel>> chargerMessages(
    String convId, {
    int limite = 50,
    String? avant, // created_at pour pagination
  }) async {
    try {
      var query = _supabase
          .from('messages')
          .select()
          .eq('conversation_id', convId);
        // On applique les filtres additionnels (AVANT le tri/limite)  
      if (avant != null) {
        query = query.lt(
          'created_at',
          avant,
        ); 
      }

      if (avant != null) {
        query = query.lt('created_at', avant);
      }

      final data = await query
        .order('created_at', ascending: false)
        .limit(limite);
        
      final messages = (data as List)
          .map((e) => MessageModel.depuisMap(e as Map<String, dynamic>))
          .toList();
      // Remettre dans l'ordre chronologique
      return messages.reversed.toList();
    } catch (e) {
      debugPrint('Erreur chargement messages : $e');
      rethrow;
    }
  }

  Future<MessageModel> envoyerMessage({
    required String convId,
    required String expediteurId,
    required String expediteurNom,
    String? expediteurPhoto,
    required String contenu,
    String type = 'texte',
    String? imageUrl,
    String? replyTo,
  }) async {
    try {
      final data = await _supabase
          .from('messages')
          .insert({
            'conversation_id': convId,
            'expediteur_id': expediteurId,
            'expediteur_nom': expediteurNom,
            'expediteur_photo': expediteurPhoto,
            'contenu': contenu,
            'type': type,
            'image_url': imageUrl,
            'reply_to': replyTo,
            'lu_par': [expediteurId], // auto-lu par l'envoyeur
          })
          .select()
          .single();

      // Mettre à jour dernier_message + derniere_activite
      await _supabase
          .from('conversations')
          .update({
            'dernier_message': type == 'image' ? '📷 Image' : contenu,
            'derniere_activite': DateTime.now().toIso8601String(),
          })
          .eq('id', convId);

      return MessageModel.depuisMap(data);
    } catch (e) {
      debugPrint('Erreur envoi message : $e');
      rethrow;
    }
  }

  Future<void> marquerLu(String messageId, String userId) async {
    try {
      await _supabase.rpc(
        'marquer_message_lu',
        params: {'message_id': messageId, 'user_id': userId},
      );
    } catch (e) {
      debugPrint('Erreur marquage lu : $e');
    }
  }

  Future<void> supprimerMessage(String messageId) async {
    try {
      await _supabase.from('messages').delete().eq('id', messageId);
    } catch (e) {
      debugPrint('Erreur suppression message : $e');
      rethrow;
    }
  }

  // ── REALTIME ─────────────────────────────────────────────

  RealtimeChannel ecouterMessages(
    String convId,
    void Function(MessageModel) onNouveauMessage,
    void Function(String messageId) onMessageSupprime,
  ) {
    return _supabase
        .channel('messages_$convId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'conversation_id',
            value: convId,
          ),
          callback: (payload) {
            try {
              onNouveauMessage(MessageModel.depuisMap(payload.newRecord));
            } catch (e) {
              debugPrint('Erreur realtime message : $e');
            }
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.delete,
          schema: 'public',
          table: 'messages',
          callback: (payload) {
            final id = payload.oldRecord['id'] as String?;
            if (id != null) onMessageSupprime(id);
          },
        )
        .subscribe();
  }

  RealtimeChannel ecouterConversations(
    String userId,
    VoidCallback onChangement,
  ) {
    return _supabase
        .channel('conversations_$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'conversations',
          callback: (_) => onChangement(),
        )
        .subscribe();
  }

  // ── CHERCHER DES UTILISATEURS ──  ──────────────────────────

  Future<List<Map<String, dynamic>>> chercherUtilisateurs(String query) async {
    try {
      final data = await _supabase
          .from('profiles')
          .select('id, name, photo_url, university, niveau')
          .ilike('name', '%$query%')
          .limit(20);
      return List<Map<String, dynamic>>.from(data as List);
    } catch (e) {
      debugPrint('Erreur recherche utilisateurs : $e');
      return [];
    }
  }
}
