// data/providers/feed_provider.dart
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../modeles/post_model.dart';
import '../modeles/annonce_model.dart';
import '../modeles/user_model.dart';

class FeedProvider extends ChangeNotifier {
  final SupabaseClient _supabase = Supabase.instance.client;

  // ── État ────────────────────────────────────────────────
  List<PostModel> _posts = [];
  List<AnnonceModel> _annonces = [];
  bool _chargementPosts = false;
  bool _chargementAnnonces = false;
  String? _erreur;

  // Subscriptions Realtime
  RealtimeChannel? _channelPosts;
  RealtimeChannel? _channelAnnonces;

  // ── Getters ─────────────────────────────────────────────
  List<PostModel> get posts => _posts;
  List<AnnonceModel> get annonces => _annonces;
  bool get chargementPosts => _chargementPosts;
  bool get chargementAnnonces => _chargementAnnonces;
  String? get erreur => _erreur;

  // Feed combiné : annonces urgentes d'abord + posts
  List<dynamic> get feedCombine {
    final urgentes = _annonces
        .where((a) => a.type == TypeAnnonce.urgent)
        .toList();
    return [...urgentes, ..._posts];
  }

  // ── Initialisation ──────────────────────────────────────
  // Appelé depuis home_screen quand l'utilisateur est connu
  Future<void> initialiser(UserModel utilisateur) async {
    await Future.wait([_chargerPosts(), _chargerAnnonces(utilisateur)]);
    _abonnerRealtime(utilisateur);
  }

  // ── POSTS ───────────────────────────────────────────────
  Future<void> _chargerPosts() async {
    _chargementPosts = true;
    _erreur = null;
    notifyListeners();

    try {
      final data = await _supabase
          .from('posts')
          .select()
          .order('created_at', ascending: false)
          .limit(30);

      _posts = (data as List).map((e) => PostModel.depuisMap(e)).toList();
    } catch (e) {
      _erreur = "Impossible de charger le feed";
      debugPrint("Erreur chargement posts : $e");
    } finally {
      _chargementPosts = false;
      notifyListeners();
    }
  }

  Future<void> chargerPostsUtilisateur(String userId) async {
    try {
      final data = await Supabase.instance.client
          .from('posts')
          .select()
          .eq('auteur_id', userId)
          .order('created_at', ascending: false);

      // Fusionner avec les posts existants sans doublon
      final nouveaux = (data as List)
          .map((e) => PostModel.depuisMap(e))
          .where((p) => !_posts.any((ex) => ex.id == p.id))
          .toList();

      _posts = [..._posts, ...nouveaux];
      notifyListeners();
    } catch (e) {
      debugPrint('Erreur chargerPostsUtilisateur : $e');
    }
  }

  // ── ANNONCES ────────────────────────────────────────────
  Future<void> _chargerAnnonces(UserModel utilisateur) async {
    _chargementAnnonces = true;
    notifyListeners();

    try {
      final targetPath = _construireTargetPath(utilisateur);

      final data = await _supabase
          .from('annonces')
          .select()
          .eq('target_path', targetPath)
          .order('created_at', ascending: false)
          .limit(20);

      _annonces = (data as List).map((e) => AnnonceModel.depuisMap(e)).toList();
    } catch (e) {
      debugPrint("Erreur chargement annonces : $e");
    } finally {
      _chargementAnnonces = false;
      notifyListeners();
    }
  }

  // ── REALTIME ────────────────────────────────────────────
  void _abonnerRealtime(UserModel utilisateur) {
    final targetPath = _construireTargetPath(utilisateur);

    // Canal posts
    _channelPosts = _supabase
        .channel('posts_feed')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'posts',
          callback: (payload) {
            try {
              final nouveauPost = PostModel.depuisMap(payload.newRecord);
              _posts.insert(0, nouveauPost);
              notifyListeners();
            } catch (e) {
              debugPrint("Erreur Realtime post : $e");
            }
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'posts',
          callback: (payload) {
            try {
              final postMaj = PostModel.depuisMap(payload.newRecord);
              final index = _posts.indexWhere((p) => p.id == postMaj.id);
              if (index != -1) {
                _posts[index] = postMaj;
                notifyListeners();
              }
            } catch (e) {
              debugPrint("Erreur Realtime update post : $e");
            }
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.delete,
          schema: 'public',
          table: 'posts',
          callback: (payload) {
            final id = payload.oldRecord['id'];
            _posts.removeWhere((p) => p.id == id);
            notifyListeners();
          },
        )
        .subscribe();

    // Canal annonces (filtré par target_path côté client)
    _channelAnnonces = _supabase
        .channel('annonces_feed')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'annonces',
          callback: (payload) {
            try {
              final annonce = AnnonceModel.depuisMap(payload.newRecord);
              // On filtre côté client si target_path correspond
              if (annonce.targetPath == targetPath) {
                _annonces.insert(0, annonce);
                notifyListeners();
              }
            } catch (e) {
              debugPrint("Erreur Realtime annonce : $e");
            }
          },
        )
        .subscribe();
  }

  // ── LIKE ────────────────────────────────────────────────
  Future<void> toggleLike(String postId, String userId) async {
    try {
      // Vérifier si déjà liké
      final existant = await _supabase
          .from('likes')
          .select()
          .eq('post_id', postId)
          .eq('user_id', userId)
          .maybeSingle();

      if (existant != null) {
        // Retirer le like
        await _supabase
            .from('likes')
            .delete()
            .eq('post_id', postId)
            .eq('user_id', userId);

        await _supabase.rpc('decrementer_like', params: {'post_id': postId});
      } else {
        // Ajouter le like
        await _supabase.from('likes').insert({
          'post_id': postId,
          'user_id': userId,
        });

        await _supabase.rpc('incrementer_like', params: {'post_id': postId});
      }

      // Mise à jour locale optimiste
      final index = _posts.indexWhere((p) => p.id == postId);
      if (index != -1) {
        final post = _posts[index];
        _posts[index] = post.copyWith(
          likesCount: existant != null
              ? post.likesCount - 1
              : post.likesCount + 1,
        );
        notifyListeners();
      }
    } catch (e) {
      debugPrint("Erreur toggle like : $e");
    }
  }

  // ── MARQUER ANNONCE VUE ─────────────────────────────────
  Future<void> marquerAnnonceVue(String annonceId) async {
    try {
      await _supabase.rpc(
        'incrementer_vue_annonce',
        params: {'annonce_id': annonceId},
      );
    } catch (e) {
      debugPrint("Erreur marquage vue : $e");
    }
  }

  // ── RAFRAÎCHIR ──────────────────────────────────────────
  Future<void> rafraichir(UserModel utilisateur) async {
    await Future.wait([_chargerPosts(), _chargerAnnonces(utilisateur)]);
  }

  // ── UTILITAIRES ─────────────────────────────────────────
  String _construireTargetPath(UserModel u) {
    return "${u.niveau}_${u.domaine}_${u.university}".toUpperCase().replaceAll(
      ' ',
      '_',
    );
  }

  // ── NETTOYAGE ───────────────────────────────────────────
  @override
  void dispose() {
    _channelPosts?.unsubscribe();
    _channelAnnonces?.unsubscribe();
    super.dispose();
  }

  RoleUtilisateur roleDepuisString(String role) {
    return RoleUtilisateur.values.firstWhere(
      (r) => r.name == role,
      orElse: () => RoleUtilisateur.etudiant,
    );
  }
}
