// data/services/publication_service.dart
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../modeles/post_model.dart';
import '../modeles/annonce_model.dart';
import '../modeles/evenement_model.dart';

class PublicationException implements Exception {
  final String message;
  const PublicationException(this.message);

  @override
  String toString() => message;
}

class PublicationService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // ── POSTS ────────────────────────────────────────────────

  Future<void> creerPost(PostModel post) async {
    try {
      await _supabase.from('posts').insert(post.versMap());
    } catch (e) {
      debugPrint('Erreur création post : $e');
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

  // ── ANNONCES (délégué) ───────────────────────────────────

  /// [portee] et [cibleId] viennent du mandat choisi par le délégué.
  /// La base refuse toute portée qui ne correspond à aucun mandat actif,
  /// et le message de la base est renvoyé tel quel à l'utilisateur.
  Future<void> creerAnnonce(
    AnnonceModel annonce, {
    required String portee,
    String? cibleId,
  }) async {
    try {
      await _supabase.from('annonces').insert({
        ...annonce.versMap(),
        'portee': portee,
        'cible_id': cibleId,
      });
    } on PostgrestException catch (e) {
      debugPrint('Erreur création annonce : ${e.message}');
      throw PublicationException(e.message);
    } catch (e) {
      debugPrint('Erreur création annonce : $e');
      throw const PublicationException(
        'Publication impossible. Vérifie ta connexion puis réessaie.',
      );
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

  // ── ÉVÉNEMENTS (association) ─────────────────────────────

  Future<void> creerEvenement(EvenementModel evenement) async {
    try {
      await _supabase.from('evenements').insert(evenement.versMap());
    } catch (e) {
      debugPrint('Erreur création événement : $e');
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

  // ── UPLOAD IMAGE ─────────────────────────────────────────
  /// Uploade une image depuis [source] (galerie ou caméra) vers Supabase Storage.
  ///
  /// [onProgress] : callback 0.0 → 1.0 pour la barre de progression.
  /// Fonctionne sur **mobile ET web** (utilise `uploadBinary` sur web).
  Future<String?> uploaderImage({
    required String bucket,
    required String uid,
    required String dossier,
    required ImageSource source,
    void Function(double progress)? onProgress,
  }) async {
    try {
      final picker = ImagePicker();
      final XFile? fichier = await picker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1080,
      );
      if (fichier == null) return null; // Annulé par l'utilisateur

      // Début upload → 10 %
      onProgress?.call(0.1);

      final String extension = fichier.path.split('.').last.toLowerCase();
      final String chemin =
          '$uid/$dossier/${DateTime.now().millisecondsSinceEpoch}.$extension';

      // ── Lecture des bytes (compatible Web + Mobile) ──────
      final Uint8List bytes = await fichier.readAsBytes();
      onProgress?.call(0.4);

      // ── Upload binaire → fonctionne partout ──────────────
      await _supabase.storage
          .from(bucket)
          .uploadBinary(
            chemin,
            bytes,
            fileOptions: FileOptions(
              upsert: true,
              contentType: 'image/$extension',
            ),
          );
      onProgress?.call(0.9);

      final String url = _supabase.storage.from(bucket).getPublicUrl(chemin);
      onProgress?.call(1.0);

      return url;
    } on StorageException catch (e) {
      debugPrint('Supabase Storage error : ${e.message}');
      rethrow;
    } catch (e) {
      debugPrint('Erreur upload image : $e');
      rethrow;
    }
  }

  // ── SUPPRIMER IMAGE ──────────────────────────────────────
  /// Supprime un fichier du Storage à partir de son URL publique.
  Future<void> supprimerImage({
    required String bucket,
    required String url,
  }) async {
    try {
      // Extrait le chemin relatif depuis l'URL publique
      final uri = Uri.parse(url);
      final segments = uri.pathSegments;
      // URL pattern: .../storage/v1/object/public/{bucket}/{chemin}
      final bucketIndex = segments.indexOf(bucket);
      if (bucketIndex == -1) return;
      final chemin = segments.sublist(bucketIndex + 1).join('/');
      await _supabase.storage.from(bucket).remove([chemin]);
    } catch (e) {
      debugPrint('Erreur suppression image : $e');
      // Non bloquant — on ne rethrow pas
    }
  }
}
