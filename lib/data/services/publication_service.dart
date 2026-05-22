// data/services/publication_service.dart

import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../modeles/post_model.dart';
import '../modeles/annonce_model.dart';
import '../modeles/evenement_model.dart';

class PublicationService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // ── POSTS ───────────────────────────────────────────────

  Future<void> creerPost(PostModel post) async {
    try {
      await _supabase.from('posts').insert(post.versMap());
    } catch (e) {
      debugPrint("Erreur création post : $e");
      rethrow;
    }
  }

  Stream<List<PostModel>> ecouterPosts() {
    return _supabase
        .from('posts')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .map((data) => data.map(PostModel.depuisMap).toList());
  }

  // ── ANNONCES (délégué) ──────────────────────────────────

  Future<void> creerAnnonce(AnnonceModel annonce) async {
    try {
      await _supabase.from('annonces').insert(annonce.versMap());
    } catch (e) {
      debugPrint("Erreur création annonce : $e");
      rethrow;
    }
  }

  Stream<List<AnnonceModel>> ecouterAnnonces(String targetPath) {
    return _supabase
        .from('annonces')
        .stream(primaryKey: ['id'])
        .eq('target_path', targetPath)
        .order('created_at', ascending: false)
        .map((data) => data.map(AnnonceModel.depuisMap).toList());
  }

  // ── ÉVÉNEMENTS (association) ────────────────────────────

  Future<void> creerEvenement(EvenementModel evenement) async {
    try {
      await _supabase.from('evenements').insert(evenement.versMap());
    } catch (e) {
      debugPrint("Erreur création événement : $e");
      rethrow;
    }
  }

  Stream<List<EvenementModel>> ecouterEvenements() {
    return _supabase
        .from('evenements')
        .stream(primaryKey: ['id'])
        .order('date_evenement', ascending: true)
        .map((data) => data.map(EvenementModel.depuisMap).toList());
  }

  // ── UPLOAD IMAGE ────────────────────────────────────────

  Future<String?> uploaderImage({
    required String bucket,
    required String uid,
    required String dossier,
  }) async {
    try {
      final picker = ImagePicker();
      final XFile? fichier = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 70,
      );
      if (fichier == null) return null;

      final String chemin = '$uid/$dossier/${DateTime.now().millisecondsSinceEpoch}.jpg';

      await _supabase.storage.from(bucket).upload(
        chemin,
        File(fichier.path),
        fileOptions: const FileOptions(upsert: true),
      );

      return _supabase.storage.from(bucket).getPublicUrl(chemin);
    } catch (e) {
      debugPrint("Erreur upload image : $e");
      rethrow;
    }
  }
}