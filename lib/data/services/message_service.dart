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

      // ── Aperçu photos pour le stack d'avatars (groupes/classes) ──
      // Gratuit : déjà présent dans conversation_membres, aucune requête ajoutée
      for (final conv in conversations) {
        if (conv.estGroupe || conv.estCommunaute) {
          conv.membresApercu = conv.membres
              .map((m) => m.userPhoto)
              .take(3)
              .toList();
        }
      }

      // ── Rôle universitaire de l'interlocuteur (DM uniquement) ────
      // 1 seule requête groupée pour toutes les conversations directes
      final directes = conversations.where((c) => c.estDirect).toList();
      if (directes.isNotEmpty) {
        final autreIdParConv = <String, String>{};
        for (final conv in directes) {
          final autre = conv.membres.firstWhere(
            (m) => m.userId != userId,
            orElse: () =>
                MembreModel(conversationId: conv.id, userId: '', userNom: ''),
          );
          if (autre.userId.isNotEmpty) autreIdParConv[conv.id] = autre.userId;
        }
        if (autreIdParConv.isNotEmpty) {
          final profilsData = await _supabase
              .from('profiles')
              .select('id, role')
              .inFilter('id', autreIdParConv.values.toSet().toList());

          final roleParUserId = <String, String>{
            for (final p in profilsData as List)
              p['id'] as String: p['role'] as String? ?? 'etudiant',
          };
          for (final conv in directes) {
            final autreId = autreIdParConv[conv.id];
            if (autreId != null) {
              conv.autreUtilisateurRole = roleParUserId[autreId];
            }
          }
        }
      }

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
    assert(
      type != 'partenaire',
      'Un canal partenaire naît de la validation d\'une demande_badge, jamais d\'un appel client.',
    );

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
    } on PostgrestException catch (e) {
      if (e.message.contains('Passe en Premium')) {
        throw Exception(
          'Tu as déjà un canal communautaire gratuit. Passe en Premium pour en créer davantage.',
        );
      }
      if (e.code == '42501' || e.message.contains('row-level security')) {
        throw Exception('Tu n\'as pas les droits pour créer ce type de canal.');
      }
      debugPrint('Erreur créer groupe : ${e.message}');
      rethrow;
    } catch (e) {
      debugPrint('Erreur créer groupe : $e');
      rethrow;
    }
  }

  // ── MESSAGES ─────────────────────────────────────────────

  Future<List<MessageModel>> chargerMessages(
    String convId, {
    int limite = 50,
    String? avant,
  }) async {
    try {
      var query = _supabase
          .from('messages')
          .select('''
          *,
          lectures_count:message_lectures(count)
        ''')
          .eq('conversation_id', convId);

      if (avant != null) query = query.lt('created_at', avant);

      final data = await query
          .order('created_at', ascending: false)
          .limit(limite);

      final messages = (data as List).map((e) {
        final map = Map<String, dynamic>.from(e);
        // Extraire le count du JOIN
        final lecturesList = map['lectures_count'] as List?;
        map['lectures_count'] = lecturesList != null && lecturesList.isNotEmpty
            ? (lecturesList.first['count'] as int? ?? 0)
            : 0;
        return MessageModel.depuisMap(map);
      }).toList();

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
            // ← lu_par supprimé — géré par message_lectures
          })
          .select()
          .single();

      return MessageModel.depuisMap(data);
    } catch (e) {
      debugPrint('Erreur envoi message : $e');
      rethrow;
    }
  }

  Future<void> notifierNouveauMessage({
    required String destinataireId,
    required String expediteurNom,
    required String contenu,
    required String convId,
  }) async {
    try {
      debugPrint('📤 Envoi notif à : $destinataireId');
      await _supabase.functions.invoke(
        'envoyer-notification',
        body: {
          'cible_id': destinataireId,
          'destinataire_id': destinataireId,
          'titre': expediteurNom,
          'corps': contenu.length > 80
              ? '${contenu.substring(0, 80)}...'
              : contenu,
          'type': 'message',
          'conversation_id': convId, // ← clé pour le filtre foreground
          'expediteur_nom': expediteurNom,
          'route': '/messages/$convId',
        },
      );
      debugPrint('📤 Notification envoyée à : $destinataireId');
    } catch (e) {
      debugPrint('Erreur notification message : $e');
      // Non bloquant
    }
  }

  // ─── LECTURE ─────────────────────────────────────────────────
  RealtimeChannel ecouterLectures(
    String convId,
    void Function(String messageId) onMessageLu,
  ) {
    return _supabase
        .channel('lectures_$convId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'message_lectures',
          // Pas de filtre direct sur conversation_id (pas dans message_lectures)
          // On filtre côté callback
          callback: (payload) {
            final messageId = payload.newRecord['message_id'] as String?;
            if (messageId != null) onMessageLu(messageId);
          },
        )
        .subscribe();
  }

  /// Marque un message comme lu par userId (via RPC atomique)
  Future<void> marquerLu(String messageId, String userId) async {
    try {
      await _supabase.rpc(
        'marquer_message_lu',
        params: {'p_message_id': messageId},
        // auth.uid() est lu côté serveur — userId non nécessaire
      );
    } catch (e) {
      debugPrint('Erreur marquerLu : $e');
    }
  }

  /// Marque tous les messages non lus d'une conversation comme lus
  Future<void> marquerTousLus(String convId, String userId) async {
    try {
      // ① Récupérer les IDs déjà lus par cet user
      final dejaLus = await _supabase
          .from('message_lectures')
          .select('message_id')
          .eq('utilisateur_id', userId);

      final idsDejaLus = (dejaLus as List)
          .map((e) => e['message_id'] as String)
          .toList();

      // ② Récupérer les messages non lus de cette conversation
      var query = _supabase
          .from('messages')
          .select('id')
          .eq('conversation_id', convId)
          .neq('expediteur_id', userId);

      // ③ Exclure les déjà lus si nécessaire
      final nonLus = idsDejaLus.isEmpty
          ? await query
          : await query.not(
              'id',
              'in',
              '(${idsDejaLus.map((id) => '"$id"').join(',')})',
            );

      if ((nonLus as List).isEmpty) return;

      // ④ Marquer via RPC — 1 appel par message
      for (final msg in nonLus) {
        await _supabase.rpc(
          'marquer_message_lu',
          params: {'p_message_id': msg['id']},
        );
      }
    } catch (e) {
      debugPrint('Erreur marquerTousLus : $e');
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
    final canal = _supabase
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
              final msg = MessageModel.depuisMap(payload.newRecord);
              onNouveauMessage(msg);
            } catch (e) {
              debugPrint('Erreur realtime message : $e');
            }
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.delete,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'conversation_id',
            value: convId,
          ),
          callback: (payload) {
            final id = payload.oldRecord['id'] as String?;
            if (id != null) onMessageSupprime(id);
          },
        )
        .subscribe((status, error) {
          // ← Logger le statut pour diagnostiquer
          debugPrint('📡 Realtime messages_$convId : $status');
          if (error != null) {
            debugPrint('❌ Erreur Realtime : $error');
          }
        });

    return canal;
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
  // ─── PRÉSENCE ────────────────────────────────────────────────

  /// Rejoint le canal de présence d'une conversation
  /// Retourne le canal pour que l'appelant puisse s'en désabonner
  RealtimeChannel rejoindrePresence({
    required String convId,
    required String userId,
    required String userNom,
    required void Function(List<Map<String, dynamic>> utilisateursEnLigne)
    onPresenceChange,
  }) {
    final canal = _supabase.channel('presence:$convId');

    // 🚀 CORRECTION : On utilise le vrai type List<SinglePresenceState> de Supabase
    List<Map<String, dynamic>> _extraireUtilisateursUniques(
      List<SinglePresenceState> etats,
    ) {
      final Map<String, Map<String, dynamic>> utilisateursUniques = {};

      for (var etat in etats) {
        // Chaque etat contient une liste de 'presences'
        for (var p in etat.presences) {
          final payload = Map<String, dynamic>.from(p.payload);
          final idEtudiant = payload['user_id'] as String?;

          if (idEtudiant != null) {
            utilisateursUniques[idEtudiant] = payload;
          }
        }
      }

      return utilisateursUniques.values.toList();
    }

    canal
        .onPresenceSync((_) {
          onPresenceChange(_extraireUtilisateursUniques(canal.presenceState()));
        })
        .onPresenceJoin((_) {
          onPresenceChange(_extraireUtilisateursUniques(canal.presenceState()));
        })
        .onPresenceLeave((_) {
          onPresenceChange(_extraireUtilisateursUniques(canal.presenceState()));
        })
        .subscribe((status, _) async {
          if (status == RealtimeSubscribeStatus.subscribed) {
            await canal.track({
              'user_id': userId,
              'user_nom': userNom,
              'en_ligne': true,
              'derniere_activite': DateTime.now().toIso8601String(),
            });
          }
        });

    return canal;
  }

  /// Met à jour le statut "en train d'écrire"
  Future<void> envoyerTyping({
    required RealtimeChannel canal,
    required String userId,
    required String userNom,
    required bool frappe,
  }) async {
    await canal.sendBroadcastMessage(
      event: 'typing',
      payload: {'user_id': userId, 'user_nom': userNom, 'frappe': frappe},
    );
  }

  /// Écoute les événements "typing" sur le canal
  void ecouterTyping({
    required RealtimeChannel canal,
    required String monId,
    required void Function(String userId, String nom, bool frappe) onTyping,
  }) {
    canal.onBroadcast(
      event: 'typing',
      callback: (payload) {
        final userId = payload['user_id'] as String? ?? '';
        if (userId == monId) return; // Ignorer mes propres événements
        final nom = payload['user_nom'] as String? ?? '';
        final frappe = payload['frappe'] as bool? ?? false;
        onTyping(userId, nom, frappe);
      },
    );
  }
}
