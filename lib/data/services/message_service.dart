// lib/data/services/message_service.dart
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../modeles/conversation_model.dart';
import '../modeles/message_model.dart';
import '../modeles/user_model.dart';

/// Exception personnalisée pour remonter des messages clairs à l'UI/UX
class MessageException implements Exception {
  final String message;
  MessageException(this.message);

  @override
  String toString() => message;
}

class MessageService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // ── CONVERSATIONS ────────────────────────────────────────

  Future<List<ConversationModel>> chargerConversations(String userId) async {
    try {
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

      // Stack d'avatars pour groupes et communautés
      for (final conv in conversations) {
        if (conv.estGroupe || conv.estCommunaute) {
          conv.membresApercu = conv.membres
              .map((m) => m.userPhoto)
              .where((photo) => photo != null && photo.isNotEmpty)
              .take(3)
              .toList();
        }
      }

      // Rôle universitaire pour conversations directes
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
      throw MessageException('Impossible de charger vos conversations.');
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

  // ── SÉLECTEUR DE CIBLE DE DIFFUSION (Clean Architecture) ──

  Future<List<Map<String, dynamic>>> chargerCiblesPourPortee({
    required PorteeDiffusion portee,
    required String userId,
  }) async {
    try {
      final profil = await _supabase
          .from('profiles')
          .select('departement_id, faculte_id, universite_id')
          .eq('id', userId)
          .single();

      switch (portee) {
        case PorteeDiffusion.promotion:
          final data = await _supabase
              .from('promotions')
              .select('id, niveau, annee_academique')
              .eq('departement_id', profil['departement_id']);
          return (data as List)
              .map(
                (p) => {
                  'id': p['id'],
                  'label': '${p['niveau']} · ${p['annee_academique']}',
                },
              )
              .toList();

        case PorteeDiffusion.parcours:
          final data = await _supabase
              .from('departements')
              .select('id, nom')
              .eq('faculte_id', profil['faculte_id']);
          return (data as List)
              .map((d) => {'id': d['id'], 'label': d['nom']})
              .toList();

        case PorteeDiffusion.faculte:
          final data = await _supabase
              .from('facultes')
              .select('id, nom')
              .eq('universite_id', profil['universite_id']);
          return (data as List)
              .map((f) => {'id': f['id'], 'label': f['nom']})
              .toList();

        default:
          return [];
      }
    } catch (e) {
      debugPrint('Erreur lors du chargement des cibles de diffusion : $e');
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
      final existante = await _trouverDirect(monId, autreId);
      if (existante != null) return existante;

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

      conv.membres = await _chargerMembres(conv.id);
      return conv;
    } catch (e) {
      debugPrint('Erreur créer direct : $e');
      throw MessageException('Impossible de démarrer cette discussion.');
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

  // ── CRÉER UN GROUPE / COMMUNAUTÉ ─────────────────────────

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
    assert(
      type != 'partenaire',
      'Un canal partenaire naît de la validation d\'une demande_badge.',
    );

    try {
      final convData = await _supabase
          .from('conversations')
          .insert({
            'nom': nom,
            'type': type,
            'cree_par': creePar,
            'description': description,
            'photo_url': photoUrl,
            'portee_diffusion': porteeDiffusion?.valeurBdd,
            'cible_diffusion_id': cibleDiffusionId,
            'mode_adhesion': modeAdhesion,
            'derniere_activite': DateTime.now().toIso8601String(),
          })
          .select()
          .single();

      final conv = ConversationModel.depuisMap(convData);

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
        throw MessageException(
          'Tu as déjà un canal communautaire gratuit. Passe en Premium pour en créer davantage.',
        );
      }
      if (e.message.contains('non autorisee') ||
          e.message.contains('non autorisée')) {
        throw MessageException(
          'Cette portée de diffusion n\'est pas autorisée pour ton compte.',
        );
      }
      if (e.message.contains('appartenir à l\'université')) {
        throw MessageException(
          'La cible choisie n\'appartient pas à ton université.',
        );
      }
      if (e.code == '42501' || e.message.contains('row-level security')) {
        throw MessageException('Tu n\'as pas les droits nécessaires.');
      }
      throw MessageException('Erreur de création : ${e.message}');
    } catch (e) {
      debugPrint('Erreur créer groupe : $e');
      throw MessageException('Impossible de créer cet espace.');
    }
  }

  // ── UPLOAD PHOTO DE COMMUNAUTÉ ────────────────────────────

  Future<String> uploaderPhotoCommunaute(
    String userId,
    dynamic fichierBytes,
  ) async {
    try {
      final nomFichier =
          '$userId/communaute_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await _supabase.storage
          .from('communautes')
          .uploadBinary(
            nomFichier,
            fichierBytes,
            fileOptions: const FileOptions(
              upsert: true,
              contentType: 'image/jpeg',
            ),
          );
      return _supabase.storage.from('communautes').getPublicUrl(nomFichier);
    } catch (e) {
      debugPrint('Erreur upload photo : $e');
      throw MessageException('Échec de l\'envoi de la photo de couverture.');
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
        final lecturesList = map['lectures_count'] as List?;
        map['lectures_count'] = lecturesList != null && lecturesList.isNotEmpty
            ? (lecturesList.first['count'] as int? ?? 0)
            : 0;
        return MessageModel.depuisMap(map);
      }).toList();

      return messages.reversed.toList();
    } catch (e) {
      debugPrint('Erreur chargement messages : $e');
      throw MessageException('Erreur lors du chargement de la discussion.');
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
          })
          .select()
          .single();

      return MessageModel.depuisMap(data);
    } catch (e) {
      debugPrint('Erreur envoi message : $e');
      throw MessageException('Impossible d\'envoyer le message.');
    }
  }

  // ── LECTURES OPTIMISÉES (1 seul appel RPC/Batch) ──────────

  Future<void> marquerLu(String messageId, String userId) async {
    try {
      await _supabase.rpc(
        'marquer_message_lu',
        params: {'p_message_id': messageId},
      );
    } catch (e) {
      debugPrint('Erreur marquerLu : $e');
    }
  }

  /// ✅ OPTIMISÉ : Effectue l'opération en appel unique
  Future<void> marquerTousLus(String convId, String userId) async {
    try {
      await _supabase.rpc(
        'marquer_tous_messages_lus',
        params: {'p_conversation_id': convId, 'p_user_id': userId},
      );
    } catch (e) {
      debugPrint('Erreur marquerTousLus : $e');
    }
  }

  Future<void> supprimerMessage(String messageId) async {
    try {
      await _supabase.from('messages').delete().eq('id', messageId);
    } catch (e) {
      debugPrint('Erreur suppression message : $e');
      throw MessageException('Impossible de supprimer ce message.');
    }
  }

  // ── REALTIME & PRÉSENCE ───────────────────────────────────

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
        .subscribe();
  }

  RealtimeChannel rejoindrePresence({
    required String convId,
    required String userId,
    required String userNom,
    required void Function(List<Map<String, dynamic>> utilisateursEnLigne)
    onPresenceChange,
  }) {
    final canal = _supabase.channel('presence:$convId');

    List<Map<String, dynamic>> extraireUtilisateursUniques(
      List<SinglePresenceState> etats,
    ) {
      final Map<String, Map<String, dynamic>> utilisateursUniques = {};
      for (var etat in etats) {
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
        .onPresenceSync(
          (_) => onPresenceChange(
            extraireUtilisateursUniques(canal.presenceState()),
          ),
        )
        .onPresenceJoin(
          (_) => onPresenceChange(
            extraireUtilisateursUniques(canal.presenceState()),
          ),
        )
        .onPresenceLeave(
          (_) => onPresenceChange(
            extraireUtilisateursUniques(canal.presenceState()),
          ),
        )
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

  void ecouterTyping({
    required RealtimeChannel canal,
    required String monId,
    required void Function(String userId, String nom, bool frappe) onTyping,
  }) {
    canal.onBroadcast(
      event: 'typing',
      callback: (payload) {
        final userId = payload['user_id'] as String? ?? '';
        if (userId == monId) return;
        final nom = payload['user_nom'] as String? ?? '';
        final frappe = payload['frappe'] as bool? ?? false;
        onTyping(userId, nom, frappe);
      },
    );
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

  Future<void> notifierNouveauMessage({
    required String destinataireId,
    required String expediteurNom,
    required String contenu,
    required String convId,
  }) async {
    try {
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
          'conversation_id': convId,
          'expediteur_nom': expediteurNom,
          'route': '/messages/$convId',
        },
      );
    } catch (e) {
      debugPrint('Erreur notification message : $e');
    }
  }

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
          callback: (payload) {
            final messageId = payload.newRecord['message_id'] as String?;
            if (messageId != null) onMessageLu(messageId);
          },
        )
        .subscribe();
  }
}
