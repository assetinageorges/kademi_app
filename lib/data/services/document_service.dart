// lib/data/services/document_service.dart
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:universal_html/html.dart' as html;
import 'package:universal_io/io.dart' as io;
import '../modeles/document_model.dart';

import 'publication_service.dart';

class DocumentService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // ═══════════════════════════════════════════════════════════════
  // 1. CHARGEMENT ET LECTURE (FETCH)
  // ═══════════════════════════════════════════════════════════════

  /// Charger les documents d'une promotion/cible spécifique
  Future<List<DocumentModel>> chargerDocuments(String targetPath) async {
    try {
      debugPrint('📂 Chargement pour targetPath : $targetPath');
      final data = await _supabase
          .from('documents')
          .select()
          .or(
            'target_path.eq.$targetPath,target_path.eq.CAMPUS,target_path.eq.FILIERE',
          )
          .order('created_at', ascending: false)
          .limit(50);
      debugPrint('📄 Documents trouvés : ${(data as List).length}');
      return (data as List).map((e) => DocumentModel.depuisMap(e)).toList();
    } catch (e) {
      debugPrint('Erreur chargement documents : $e');
      rethrow;
    }
  }

  /// Récupérer uniquement les documents publiés par l'utilisateur connecté
  Future<List<DocumentModel>> chargerMesDocuments(String userId) async {
    try {
      final data = await _supabase
          .from('documents')
          .select()
          .eq('auteur_id', userId)
          .order('created_at', ascending: false);

      return (data as List).map((e) => DocumentModel.depuisMap(e)).toList();
    } catch (e) {
      debugPrint('Erreur chargement mes documents : $e');
      rethrow;
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // 2. TÉLÉCHARGEMENT ET CACHE LOCAL
  // ═══════════════════════════════════════════════════════════════

  /// Télécharger un document (Gestion hybride Web / APK Android Mobile)
  Future<String> telecharger(
    DocumentModel doc, {
    void Function(double progress)? onProgress,
  }) async {
    try {
      // ── CAS 1 : SI WEB (Netlify / Navigateurs) ──────────────────────────
      if (kIsWeb) {
        onProgress?.call(0.1);

        final urlUri = Uri.parse(doc.fichierUrl);
        final urlForceDownload = urlUri
            .replace(
              queryParameters: {...urlUri.queryParameters, 'download': ''},
            )
            .toString();

        final anchor = html.AnchorElement(href: urlForceDownload)
          ..setAttribute("download", doc.titre)
          ..target = '_blank';

        anchor.click();

        onProgress?.call(1.0);
        _incrementerCompteur(doc.id);
        return 'web_download';
      }

      // ── CAS 2 : SI MOBILE ──────────────────────────────────────────────
      final dir = await _dossierKademi();
      final extension = _extensionDepuisUrl(doc.fichierUrl);
      final nomFichier =
          '${doc.id}_${doc.titre.replaceAll(RegExp(r'[^\w]'), '_')}.$extension';
      final fichier = io.File('${dir.path}/$nomFichier');

      // Si déjà présent en cache local, on retourne son chemin instantanément
      if (await fichier.exists()) {
        return fichier.path;
      }

      final request = http.Request('GET', Uri.parse(doc.fichierUrl));
      final response = await request.send();

      if (response.statusCode != 200) {
        throw Exception('Erreur HTTP ${response.statusCode}');
      }

      final totalBytes = response.contentLength ?? 0;
      int recusBytes = 0;

      final sink = fichier.openWrite();

      // Fluidité UI : traitement asynchrone non bloquant
      await Future.delayed(const Duration(milliseconds: 5));

      await for (final chunk in response.stream) {
        sink.add(chunk);
        recusBytes += chunk.length;
        if (totalBytes > 0) {
          onProgress?.call(recusBytes / totalBytes);
        }
      }
      await sink.close();
      onProgress?.call(1.0);

      _incrementerCompteur(doc.id);
      return fichier.path;
    } catch (e) {
      debugPrint('Erreur téléchargement : $e');
      rethrow;
    }
  }

  /// Vérifier l'existence physique du fichier en local (Mobile)
  Future<String?> cheminLocal(DocumentModel doc) async {
    if (kIsWeb) return null;

    try {
      final dir = await _dossierKademi();
      final extension = _extensionDepuisUrl(doc.fichierUrl);
      final nomFichier =
          '${doc.id}_${doc.titre.replaceAll(RegExp(r'[^\w]'), '_')}.$extension';
      final fichier = io.File('${dir.path}/$nomFichier');
      if (await fichier.exists()) return fichier.path;
      return null;
    } catch (_) {
      return null;
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // 3. ENREGISTREMENT ET UPLOAD (ÉCRITURE BDD + STORAGE)
  // ═══════════════════════════════════════════════════════════════

  /// [portee] et [cibleId] viennent du mandat choisi.
  /// Pour un admin ou une association, ils restent null.
  Future<void> uploaderEtEnregistrerDocument({
    required Uint8List bytes,
    required String nomFichier,
    required String titre,
    required String targetPath,
    required String userId,
    required String userName,
    required int tailleOctets,
    String? portee,
    String? cibleId,
  }) async {
    final extension = nomFichier.split('.').last.toLowerCase().trim();
    final nomUniqueStorage =
        '${userId}_${DateTime.now().millisecondsSinceEpoch}.$extension';
    final cheminStorage = '$userId/documents/$nomUniqueStorage';

    // 1. Fichier sur le Storage
    await _supabase.storage
        .from('documents')
        .uploadBinary(
          cheminStorage,
          bytes,
          fileOptions: FileOptions(
            contentType: _mimeType(extension),
            upsert: true,
          ),
        );

    final urlFinale = Uri.parse(
      _supabase.storage.from('documents').getPublicUrl(cheminStorage),
    ).toString();

    // 2. Ligne en base. Si la base refuse (mandat, portée), on supprime le fichier.
    try {
      await _supabase.from('documents').insert({
        'auteur_id': userId,
        'auteur_nom': userName,
        'titre': titre.trim(),
        'fichier_url': urlFinale,
        'type_fichier': _parseType(extension),
        'taille_octets': tailleOctets,
        'target_path': targetPath,
        'telechargements': 0,
        'portee': portee,
        'cible_id': cibleId,
      });
    } on PostgrestException catch (e) {
      debugPrint('Erreur enregistrement document : ${e.message}');
      await _supabase.storage.from('documents').remove([cheminStorage]);
      throw PublicationException(e.message);
    } catch (e) {
      debugPrint('Erreur enregistrement document : $e');
      await _supabase.storage.from('documents').remove([cheminStorage]);
      rethrow;
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // 4. MODIFICATION ET SUPPRESSION (UPDATE & DELETE)
  // ═══════════════════════════════════════════════════════════════

  /// Modifier le titre d'un document existant
  Future<void> modifierTitreDocument(
    String documentId,
    String nouveauTitre,
  ) async {
    try {
      await _supabase
          .from('documents')
          .update({'titre': nouveauTitre.trim()})
          .eq('id', documentId);
    } catch (e) {
      debugPrint('Erreur modification titre document : $e');
      rethrow;
    }
  }

  /// Supprimer complètement un document (Storage, BDD et Cache Mobile local)
  Future<void> supprimerDocumentComplet(DocumentModel doc) async {
    try {
      // 1. Suppression du cache physique sur le téléphone si mobile
      await supprimerLocal(doc);

      // 2. Nettoyage et extraction du chemin du fichier depuis son URL publique pour le Storage
      final uri = Uri.parse(doc.fichierUrl);
      final pathSegments = uri.pathSegments;
      final bucketIndex = pathSegments.indexOf('documents');

      if (bucketIndex != -1 && bucketIndex < pathSegments.length - 1) {
        final cheminStorage = pathSegments.sublist(bucketIndex + 1).join('/');
        // Suppression dans le bucket
        await _supabase.storage.from('documents').remove([cheminStorage]);
      }

      // 3. Suppression définitive de la ligne en BDD
      await _supabase.from('documents').delete().eq('id', doc.id);
    } catch (e) {
      debugPrint('Erreur suppression complète du document : $e');
      rethrow;
    }
  }

  /// Supprimer uniquement le fichier local (Libère de l'espace sur l'appareil)
  Future<void> supprimerLocal(DocumentModel doc) async {
    if (kIsWeb) return;
    try {
      final chemin = await cheminLocal(doc);
      if (chemin != null) {
        await io.File(chemin).delete();
      }
    } catch (e) {
      debugPrint('Erreur suppression locale : $e');
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // HELPERS PRIVÉS DE FORMATTAGE
  // ═══════════════════════════════════════════════════════════════

  Future<io.Directory> _dossierKademi() async {
    if (kIsWeb) return io.Directory('');

    final base = await getApplicationDocumentsDirectory();
    final dir = io.Directory('${base.path}/Kademi');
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

  Future<void> _incrementerCompteur(String documentId) async {
    try {
      await _supabase.rpc(
        'incrementer_telechargement',
        params: {'document_id': documentId},
      );
    } catch (e) {
      debugPrint('Compteur erreur : $e');
    }
  }

  String _mimeType(String ext) {
    switch (ext) {
      case 'pdf':
        return 'application/pdf';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'doc':
        return 'application/msword';
      case 'docx':
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      default:
        return 'application/octet-stream';
    }
  }

  String _parseType(String ext) {
    switch (ext) {
      case 'pdf':
        return 'pdf';
      case 'jpg':
      case 'jpeg':
      case 'png':
        return 'image';
      case 'doc':
      case 'docx':
        return 'docx';
      default:
        return 'autre';
    }
  }
}
