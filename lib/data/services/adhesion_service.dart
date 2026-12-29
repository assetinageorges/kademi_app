// lib/data/services/adhesion_service.dart
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../modeles/conversation_model.dart';

class AdhesionException implements Exception {
  final String message;
  const AdhesionException(this.message);

  @override
  String toString() => message;
}

/// Une demande est déjà en attente pour ce canal (index unique côté base).
class DemandeDejaEnvoyeeException extends AdhesionException {
  const DemandeDejaEnvoyeeException()
    : super(
        'Tu as déjà envoyé une demande pour ce canal. '
        'Le créateur te répondra bientôt.',
      );
}

class DemandeAdhesionModel {
  final String id;
  final String conversationId;
  final String demandeurId;
  final String nom;
  final String? photoUrl;
  final String? niveau;
  final String? message;
  final DateTime createdAt;

  const DemandeAdhesionModel({
    required this.id,
    required this.conversationId,
    required this.demandeurId,
    required this.nom,
    required this.createdAt,
    this.photoUrl,
    this.niveau,
    this.message,
  });

  String get initiale {
    final n = nom.trim();
    return n.isEmpty ? '?' : n.substring(0, 1).toUpperCase();
  }

  String? get messageNettoye {
    final m = message?.trim();
    return (m == null || m.isEmpty) ? null : m;
  }

  factory DemandeAdhesionModel.depuisMap(Map<String, dynamic> map) {
    final brut = map['demandeur'];
    final profil = brut is Map
        ? Map<String, dynamic>.from(brut)
        : const <String, dynamic>{};
    return DemandeAdhesionModel(
      id: map['id']?.toString() ?? '',
      conversationId: map['conversation_id']?.toString() ?? '',
      demandeurId: map['demandeur_id']?.toString() ?? '',
      nom: profil['name']?.toString() ?? 'Étudiant',
      photoUrl: profil['photo_url']?.toString(),
      niveau: profil['niveau']?.toString(),
      message: map['message']?.toString(),
      createdAt:
          DateTime.tryParse(map['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

/// Adhésion aux canaux : côté créateur (traiter les demandes) et côté
/// étudiant (découvrir, rejoindre, demander l'accès).
class AdhesionService {
  AdhesionService({SupabaseClient? client})
    : _supabase = client ?? Supabase.instance.client;

  final SupabaseClient _supabase;

  // ── CÔTÉ CRÉATEUR ──────────────────────────────────────────

  Future<List<DemandeAdhesionModel>> chargerDemandesEnAttente(
    String conversationId,
  ) async {
    try {
      final data = await _supabase
          .from('demandes_adhesion')
          .select(
            'id, conversation_id, demandeur_id, message, statut, created_at, '
            'demandeur:profiles!demandes_adhesion_demandeur_id_fkey'
            '(name, photo_url, niveau)',
          )
          .eq('conversation_id', conversationId)
          .eq('statut', 'en_attente')
          .order('created_at', ascending: true);

      return (data as List)
          .map(
            (m) => DemandeAdhesionModel.depuisMap(
              Map<String, dynamic>.from(m as Map),
            ),
          )
          .toList();
    } catch (e) {
      debugPrint('Erreur chargerDemandesEnAttente : $e');
      throw const AdhesionException(
        'Impossible de charger les demandes. Vérifie ta connexion puis réessaie.',
      );
    }
  }

  Future<void> accepter({
    required String demandeId,
    required String traiteParId,
  }) => _traiter(
    demandeId: demandeId,
    traiteParId: traiteParId,
    statut: 'acceptee',
  );

  Future<void> refuser({
    required String demandeId,
    required String traiteParId,
  }) => _traiter(
    demandeId: demandeId,
    traiteParId: traiteParId,
    statut: 'refusee',
  );

  Future<void> _traiter({
    required String demandeId,
    required String traiteParId,
    required String statut,
  }) async {
    try {
      // .eq('statut','en_attente') : jamais de double traitement.
      // .select('id') : permet de détecter 0 ligne (déjà traitée, ou RLS).
      final lignes = await _supabase
          .from('demandes_adhesion')
          .update({
            'statut': statut,
            'traite_par': traiteParId,
            'traite_le': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', demandeId)
          .eq('statut', 'en_attente')
          .select('id');

      if ((lignes as List).isEmpty) {
        throw const AdhesionException(
          'Cette demande a déjà été traitée ou n\'existe plus.',
        );
      }
    } on AdhesionException {
      rethrow;
    } on PostgrestException catch (e) {
      if (e.message.contains('Limite de membres')) {
        throw const AdhesionException(
          'Ce canal a atteint sa limite de membres. '
          'Libère une place avant d\'accepter.',
        );
      }
      debugPrint('Erreur _traiter : ${e.message}');
      throw const AdhesionException(
        'L\'action n\'a pas pu aboutir. Réessaie dans un instant.',
      );
    } catch (e) {
      debugPrint('Erreur _traiter : $e');
      throw const AdhesionException(
        'L\'action n\'a pas pu aboutir. Vérifie ta connexion puis réessaie.',
      );
    }
  }

  /// Notification au candidat. Best-effort : n'échoue jamais côté appelant.
  Future<void> notifierDecision({
    required String candidatId,
    required String nomCanal,
    required String conversationId,
    required bool acceptee,
  }) async {
    try {
      await _supabase.functions.invoke(
        'envoyer-notification',
        body: {
          'cible_id': candidatId,
          'destinataire_id': candidatId,
          'titre': acceptee ? 'Demande acceptée' : 'Demande non retenue',
          'corps': acceptee
              ? 'Tu fais maintenant partie de « $nomCanal ».'
              : 'Ta demande pour rejoindre « $nomCanal » n\'a pas été retenue.',
          'type': 'adhesion',
          'conversation_id': conversationId,
          'route': acceptee ? '/messages/$conversationId' : '/messages',
        },
      );
    } catch (e) {
      debugPrint('Notification adhésion non envoyée : $e');
    }
  }

  RealtimeChannel ecouterDemandes(
    String conversationId,
    VoidCallback onChangement,
  ) {
    return _supabase
        .channel('demandes_adhesion_$conversationId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'demandes_adhesion',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'conversation_id',
            value: conversationId,
          ),
          callback: (_) => onChangement(),
        )
        .subscribe();
  }

  // ── CÔTÉ ÉTUDIANT ──────────────────────────────────────────

  Future<void> rejoindreCanal({
    required String conversationId,
    required String userId,
    required String userNom,
  }) async {
    try {
      await _supabase.from('conversation_membres').insert({
        'conversation_id': conversationId,
        'user_id': userId,
        'user_nom': userNom,
        'role': 'membre',
      });
    } on PostgrestException catch (e) {
      if (e.message.contains('Limite de membres')) {
        throw const AdhesionException('Ce canal est complet pour le moment.');
      }
      if (e.code == '23505') {
        throw const AdhesionException('Tu fais déjà partie de ce canal.');
      }
      if (e.code == '42501' || e.message.contains('row-level security')) {
        throw const AdhesionException(
          'Ce canal n\'est pas ouvert à l\'adhésion directe.',
        );
      }
      debugPrint('Erreur rejoindreCanal : ${e.message}');
      throw const AdhesionException('Impossible de rejoindre ce canal.');
    } catch (e) {
      debugPrint('Erreur rejoindreCanal : $e');
      throw const AdhesionException(
        'Impossible de rejoindre ce canal. Vérifie ta connexion.',
      );
    }
  }

  Future<void> demanderAdhesion({
    required String conversationId,
    required String demandeurId,
    String? message,
  }) async {
    try {
      await _supabase.from('demandes_adhesion').insert({
        'conversation_id': conversationId,
        'demandeur_id': demandeurId,
        'message': (message == null || message.trim().isEmpty)
            ? null
            : message.trim(),
      });
    } on PostgrestException catch (e) {
      if (e.code == '23505') throw const DemandeDejaEnvoyeeException();
      if (e.code == '42501' || e.message.contains('row-level security')) {
        throw const AdhesionException(
          'Tu ne peux pas demander l\'accès à ce canal.',
        );
      }
      debugPrint('Erreur demanderAdhesion : ${e.message}');
      throw const AdhesionException('Impossible d\'envoyer ta demande.');
    } catch (e) {
      debugPrint('Erreur demanderAdhesion : $e');
      throw const AdhesionException(
        'Impossible d\'envoyer ta demande. Vérifie ta connexion.',
      );
    }
  }

  Future<Set<String>> chargerMesDemandesEnAttente(String userId) async {
    try {
      final data = await _supabase
          .from('demandes_adhesion')
          .select('conversation_id')
          .eq('demandeur_id', userId)
          .eq('statut', 'en_attente');
      return (data as List)
          .map((m) => (m as Map)['conversation_id'].toString())
          .toSet();
    } catch (e) {
      debugPrint('Erreur chargerMesDemandesEnAttente : $e');
      throw const AdhesionException('Impossible de charger tes demandes.');
    }
  }

  Future<List<ConversationModel>> decouvrirCommunautes(String userId) async {
    try {
      final data = await _supabase.rpc(
        'decouvrir_communautes',
        params: {'p_user_id': userId},
      );
      return (data as List)
          .map(
            (m) => ConversationModel.depuisMap(
              Map<String, dynamic>.from(m as Map),
            ),
          )
          .where((c) => c.estVisible)
          .toList();
    } catch (e) {
      debugPrint('Erreur decouvrirCommunautes : $e');
      throw const AdhesionException(
        'Impossible de charger les communautés. Vérifie ta connexion puis réessaie.',
      );
    }
  }

  /// Le profil est-il rattaché à une université ? Sinon la découverte
  /// serait vide : on affiche « complète ton profil » plutôt qu'un vide trompeur.
  Future<bool> profilEstRattache(String userId) async {
    try {
      final profil = await _supabase
          .from('profiles')
          .select('universite_id')
          .eq('id', userId)
          .single();
      return profil['universite_id'] != null;
    } catch (e) {
      debugPrint('Erreur profilEstRattache : $e');
      throw const AdhesionException('Impossible de vérifier ton profil.');
    }
  }
}