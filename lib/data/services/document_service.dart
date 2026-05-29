// lib/data/services/document_service.dart
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../modeles/document_model.dart';

class DocumentService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // ── CHARGER LES DOCUMENTS D'UNE PROMO ───────────────────
  Future<List<DocumentModel>> chargerDocuments(String targetPath) async {
    try {
      final data = await _supabase
          .from('documents')
          .select()
          .eq('target_path', targetPath)
          .order('created_at', ascending: false)
          .limit(50);

      return (data as List).map((e) => DocumentModel.depuisMap(e)).toList();
    } catch (e) {
      debugPrint('Erreur chargement documents : $e');
      rethrow;
    }
  }

  // ── TÉLÉCHARGER UN DOCUMENT ──────────────────────────────
  /// Télécharge le fichier depuis [url] et le sauvegarde dans
  /// le dossier privé de l'app (Documents/Kademi/).
  /// Appelle [onProgress] avec 0.0 → 1.0 pendant le téléchargement.
  Future<String> telecharger(
    DocumentModel doc, {
    void Function(double progress)? onProgress,
  }) async {
    try {
      // 1. Créer le dossier Kademi dans les documents de l'app
      final dir = await _dossierKademi();

      // 2. Nom de fichier propre
      final extension = _extensionDepuisUrl(doc.fichierUrl);
      final nomFichier =
          '${doc.id}_${doc.titre.replaceAll(RegExp(r'[^\w]'), '_')}.$extension';
      final fichier = File('${dir.path}/$nomFichier');

      // 3. Si déjà téléchargé, retourner directement
      if (await fichier.exists()) {
        return fichier.path;
      }

      // 4. Télécharger via HTTP avec suivi de progression
      final request = http.Request('GET', Uri.parse(doc.fichierUrl));
      final response = await request.send();

      if (response.statusCode != 200) {
        throw Exception('Erreur HTTP ${response.statusCode}');
      }

      final totalBytes = response.contentLength ?? 0;
      int recusBytes = 0;

      final sink = fichier.openWrite();
      await for (final chunk in response.stream) {
        sink.add(chunk);
        recusBytes += chunk.length;
        if (totalBytes > 0) {
          onProgress?.call(recusBytes / totalBytes);
        }
      }
      await sink.close();
      onProgress?.call(1.0);

      // 5. Incrémenter le compteur dans Supabase (non bloquant)
      _incrementerCompteur(doc.id);

      return fichier.path;
    } catch (e) {
      debugPrint('Erreur téléchargement : $e');
      rethrow;
    }
  }

  // ── VÉRIFIER SI TÉLÉCHARGÉ LOCALEMENT ───────────────────
  Future<String?> cheminLocal(DocumentModel doc) async {
    try {
      final dir = await _dossierKademi();
      final extension = _extensionDepuisUrl(doc.fichierUrl);
      final nomFichier =
          '${doc.id}_${doc.titre.replaceAll(RegExp(r'[^\w]'), '_')}.$extension';
      final fichier = File('${dir.path}/$nomFichier');
      if (await fichier.exists()) return fichier.path;
      return null;
    } catch (_) {
      return null;
    }
  }

  // ── UPLOADER UN DOCUMENT (délégué) ──────────────────────
  Future<String> uploaderDocument({
    required Uint8List bytes,
    required String nomFichier,
    required String uid,
    required String targetPath,
  }) async {
    try {
      final chemin = '$uid/documents/$nomFichier';
      await _supabase.storage.from('documents').uploadBinary(
        chemin,
        bytes,
        fileOptions: const FileOptions(upsert: true),
      );
      return _supabase.storage.from('documents').getPublicUrl(chemin);
    } catch (e) {
      debugPrint('Erreur upload document : $e');
      rethrow;
    }
  }

  // ── SUPPRIMER UN FICHIER LOCAL ───────────────────────────
  Future<void> supprimerLocal(DocumentModel doc) async {
    try {
      final chemin = await cheminLocal(doc);
      if (chemin != null) {
        await File(chemin).delete();
      }
    } catch (e) {
      debugPrint('Erreur suppression locale : $e');
    }
  }

  // ── HELPERS PRIVÉS ───────────────────────────────────────

  Future<Directory> _dossierKademi() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/Kademi');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  String _extensionDepuisUrl(String url) {
    final uri = Uri.parse(url);
    final path = uri.path;
    final dot = path.lastIndexOf('.');
    if (dot != -1 && dot < path.length - 1) {
      return path.substring(dot + 1).toLowerCase();
    }
    return 'pdf';
  }

  void _incrementerCompteur(String documentId) {
    _supabase
        .rpc('incrementer_telechargement', params: {'document_id': documentId})
        .then((_) {})
        .catchError((e) => debugPrint('Compteur erreur : $e'));
  }
}