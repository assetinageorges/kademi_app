// lib/data/services/commentaire_post_service.dart
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../modeles/commentaire_post_model.dart';

class CommentairePostService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // ── Charger les commentaires d'un post ───────────────────
  Future<List<CommentairePostModel>> charger(String postId) async {
    try {
      final data = await _supabase
          .from('commentaires_posts')
          .select('''
            id,
            post_id,
            auteur_id,
            contenu,
            reply_to,
            likes_count,
            created_at,
            auteur:profiles!auteur_id (
              id,
              name,
              photo_url
            )
          ''')
          .eq('post_id', postId)
          .order('created_at', ascending: true);

      return (data as List)
          .map((e) => CommentairePostModel.depuisMap(e))
          .toList();
    } catch (e) {
      debugPrint('Erreur chargement commentaires : $e');
      rethrow;
    }
  }

  // ── Ajouter un commentaire ────────────────────────────────
  Future<CommentairePostModel> ajouter({
    required String postId,
    required String auteurId,
    required String contenu,
    String? replyTo,
  }) async {
    try {
      final data = await _supabase
          .from('commentaires_posts')
          .insert({
            'post_id': postId,
            'auteur_id': auteurId,
            'contenu': contenu,
            'reply_to': replyTo,
          })
          .select('''
            id,
            post_id,
            auteur_id,
            contenu,
            reply_to,
            likes_count,
            created_at,
            auteur:profiles!auteur_id (
              id,
              name,
              photo_url
            )
          ''')
          .single();

      return CommentairePostModel.depuisMap(data);
    } catch (e) {
      debugPrint('Erreur ajout commentaire : $e');
      rethrow;
    }
  }

  // ── Modifier un commentaire existant ──────────────────────
  Future<CommentairePostModel> modifier({
    required String commentaireId,
    required String nouveauContenu,
  }) async {
    try {
      final data = await _supabase
          .from('commentaires_posts')
          .update({'contenu': nouveauContenu})
          .eq('id', commentaireId)
          .select('''
          id, 
          post_id, 
          auteur_id, 
          contenu,
          reply_to, 
          likes_count, 
          created_at, 
          modifie_le,
          auteur:profiles!auteur_id (id, name, photo_url) 
        ''')
          .single();

      return CommentairePostModel.depuisMap(data);
    } catch (e) {
      debugPrint('Erreur modification commentaire : $e');
      rethrow;
    }
  }

  // ── Supprimer un commentaire ──────────────────────────────
  Future<void> supprimer(String commentaireId) async {
    try {
      await _supabase
          .from('commentaires_posts')
          .delete()
          .eq('id', commentaireId);
    } catch (e) {
      debugPrint('Erreur suppression commentaire : $e');
      rethrow;
    }
  }

  // ── Realtime ──────────────────────────────────────────────
  RealtimeChannel ecouter(
    String postId,
    void Function(CommentairePostModel) onNouveau,
    void Function(String id) onSupprime,
    void Function(CommentairePostModel) onModifie,
  ) {
    return _supabase
        .channel('commentaires_$postId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'commentaires_posts',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'post_id',
            value: postId,
          ),
          callback: (payload) async {
            try {
              final data = await _supabase
                  .from('commentaires_posts')
                  .select('''
                  id, post_id, auteur_id, contenu,
                  reply_to, likes_count, created_at,
                  auteur:profiles!auteur_id (id, name, photo_url)
                ''')
                  .eq('id', payload.newRecord['id'])
                  .single();
              onNouveau(CommentairePostModel.depuisMap(data));
            } catch (e) {
              debugPrint('Erreur realtime commentaire : $e');
            }
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.delete,
          schema: 'public',
          table: 'commentaires_posts',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'post_id',
            value: postId,
          ),
          callback: (payload) {
            final id = payload.oldRecord['id'] as String?;
            if (id != null) onSupprime(id);
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'commentaires_posts',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'post_id',
            value: postId,
          ),
          callback: (payload) async {
            try {
              final data = await _supabase
                  .from('commentaires_posts')
                  .select('''
                  id, post_id, auteur_id, contenu,
                  reply_to, likes_count, created_at,
                  auteur:profiles!auteur_id (id, name, photo_url)
                ''')
                  .eq('id', payload.newRecord['id'])
                  .single();

              onModifie(CommentairePostModel.depuisMap(data));
            } catch (e) {
              debugPrint('Erreur realtime UPDATE commentaire : $e');
            }
          },
        )
        .subscribe();
  }
}
