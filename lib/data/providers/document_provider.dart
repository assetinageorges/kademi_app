// lib/data/providers/document_provider.dart
import 'dart:typed_data'; // ← Uint8List explicite
import 'package:flutter/foundation.dart'; // ← kIsWeb + ChangeNotifier
import 'package:supabase_flutter/supabase_flutter.dart';
import '../modeles/document_model.dart';
import '../modeles/user_model.dart';
import '../services/mandat_service.dart';
import '../services/publication_service.dart';
import '../services/document_service.dart';

class DocumentProvider extends ChangeNotifier {
  final DocumentService _service = DocumentService();

  List<DocumentModel> _documents = [];
  bool _chargement = false;
  String? _erreur;
  String _recherche = '';
  TypeFichier? _filtreType;

  // États upload — lus en temps réel par UploadDocumentSheet
  bool _enTraindUploader = false;
  double _progressionUpload = 0.0;

  // Progression téléchargement par doc id
  final Map<String, double> _progressionsTelechargement = {};

  // ── Getters globaux ───────────────────────────────────────
  bool get chargement => _chargement;
  String? get erreur => _erreur;
  String get recherche => _recherche;
  TypeFichier? get filtreType => _filtreType;
  List<DocumentModel> get tousLesDocuments => _documents;

  // ── Getters upload ────────────────────────────────────────
  bool get enTraindUploader => _enTraindUploader;
  double get progressionUpload => _progressionUpload;

  // ── Documents filtrés ─────────────────────────────────────
  List<DocumentModel> get documentsFiltres {
    return _documents.where((doc) {
      final matchRecherche =
          _recherche.isEmpty ||
          doc.titre.toLowerCase().contains(_recherche.toLowerCase()) ||
          doc.auteurNom.toLowerCase().contains(_recherche.toLowerCase());
      final matchType = _filtreType == null || doc.typeFichier == _filtreType;
      return matchRecherche && matchType;
    }).toList();
  }

  // Documents en cache local (Mobile uniquement)
  List<DocumentModel> get documentsLocaux => _documents
      .where((d) => d.cheminLocal != null && d.cheminLocal != 'web_download')
      .toList();

  double? progressionPour(String id) => _progressionsTelechargement[id];
  bool estEnTelechargement(String id) =>
      _progressionsTelechargement.containsKey(id);

  // Getter — documents épinglés (triés en premier)
  List<DocumentModel> get documentsEpingles =>
      _documents.where((d) => d.epingle).toList();
  // ═══════════════════════════════════════════════════════════
  // 1. CHARGER & RAFRAÎCHIR
  // ═══════════════════════════════════════════════════════════

  Future<void> charger(UserModel utilisateur) async {
    _chargement = true;
    _erreur = null;
    notifyListeners();

    try {
      final targetPath =
          '${utilisateur.niveau}_${utilisateur.domaine}_${utilisateur.university}'
              .toUpperCase()
              .replaceAll(' ', '_');
      debugPrint('👤 targetPath étudiant : $targetPath');
      _documents = await _service.chargerDocuments(targetPath);

      // Vérification cache local Mobile uniquement
      if (!kIsWeb) {
        for (final doc in _documents) {
          final chemin = await _service.cheminLocal(doc);
          if (chemin != null) doc.cheminLocal = chemin;
        }
      }
    } catch (e) {
      _erreur = 'Impossible de charger les documents';
    } finally {
      _chargement = false;
      notifyListeners();
    }
  }

  Future<void> rafraichir(UserModel utilisateur) async {
    await charger(utilisateur);
  }

  // ═══════════════════════════════════════════════════════════
  // 2. UPLOAD / PARTAGE
  // ═══════════════════════════════════════════════════════════

   /// [mandat] est obligatoire pour un délégué. Pour un admin ou une association,
  /// il reste null et l'ancien comportement s'applique (publicCible).
  Future<bool> partagerDocument({
    required Uint8List bytes,
    required String nomFichier,
    required String titre,
    required String publicCible,
    required UserModel utilisateur,
    MandatActif? mandat,
  }) async {
    _enTraindUploader = true;
    _progressionUpload = 0.2;
    _erreur = null;
    notifyListeners();

    try {
      final cheminPromo = cheminPromotion(utilisateur);

      // Délégué : la cible vient du mandat choisi. Les autres rôles gardent
      // le comportement d'origine.
      final String targetPath;
      final String? portee;
      final String? cibleId;

      if (mandat != null) {
        targetPath = cheminCiblePourMandat(mandat, cheminPromo);
        portee = mandat.portee;
        cibleId = mandat.cibleId;
      } else {
        targetPath = publicCible == 'ma_promo'
            ? cheminPromo
            : publicCible.toUpperCase();
        portee = null;
        cibleId = null;
      }

      _progressionUpload = 0.5;
      notifyListeners();

      await _service.uploaderEtEnregistrerDocument(
        bytes: bytes,
        nomFichier: nomFichier,
        titre: titre,
        targetPath: targetPath,
        userId: utilisateur.id,
        userName: utilisateur.name,
        tailleOctets: bytes.length,
        portee: portee,
        cibleId: cibleId,
      );

      _progressionUpload = 0.9;
      notifyListeners();

      _notifierNouveauDocument(
        auteurId: utilisateur.id,
        auteurNom: utilisateur.name,
        titreDocument: titre,
      );

      _progressionUpload = 1.0;
      notifyListeners();

      await charger(utilisateur);
      _resetEtatsUpload();
      return true;
    } on PublicationException catch (e) {
      _erreur = e.message;
      _enTraindUploader = false;
      notifyListeners();
      return false;
    } catch (e) {
      debugPrint('Erreur partagerDocument : $e');
      _erreur = 'Partage impossible. Vérifie ta connexion puis réessaie.';
      _enTraindUploader = false;
      notifyListeners();
      return false;
    }
  }

  void _resetEtatsUpload() {
    _enTraindUploader = false;
    _progressionUpload = 0.0;
    // Note : pas de notifyListeners() ici — appelé juste après charger()
  }

  Future<void> _notifierNouveauDocument({
    required String auteurId,
    required String auteurNom,
    required String titreDocument,
  }) async {
    try {
      await Supabase.instance.client.functions.invoke(
        'envoyer-notification',
        body: {
          'record': {
            'auteur_id': auteurId,
            'auteur_nom': auteurNom,
            'titre': titreDocument,
          },
        },
      );
      debugPrint('✅ Notification document envoyée');
    } catch (e) {
      // Non bloquant — l'upload a réussi même si la notif échoue
      debugPrint('⚠️ Notification document non envoyée : $e');
    }
  }

  // ═══════════════════════════════════════════════════════════
  // 3. TÉLÉCHARGEMENT ET CACHE LOCAL
  // ═══════════════════════════════════════════════════════════

  Future<void> telecharger(DocumentModel doc) async {
    if (estEnTelechargement(doc.id)) return;
    if (!kIsWeb && doc.cheminLocal != null) return; // Déjà en cache

    _progressionsTelechargement[doc.id] = 0.0;
    notifyListeners();

    try {
      final chemin = await _service.telecharger(
        doc,
        onProgress: (p) {
          _progressionsTelechargement[doc.id] = p;
          notifyListeners();
        },
      );
      if (!kIsWeb) doc.cheminLocal = chemin;
    } catch (_) {
      _erreur = 'Erreur lors du téléchargement';
    } finally {
      _progressionsTelechargement.remove(doc.id);
      notifyListeners();
    }
  }

  Future<void> supprimerLocal(DocumentModel doc) async {
    if (kIsWeb) return;
    await _service.supprimerLocal(doc);
    doc.cheminLocal = null;
    notifyListeners();
  }

  // ═══════════════════════════════════════════════════════════
  // 4. MODIFICATION ET SUPPRESSION
  // ═══════════════════════════════════════════════════════════

  Future<bool> modifierTitre(DocumentModel doc, String nouveauTitre) async {
    try {
      await _service.modifierTitreDocument(doc.id, nouveauTitre);
      final index = _documents.indexWhere((d) => d.id == doc.id);
      if (index != -1) {
        _documents[index] = _documents[index].copyWith(
          titre: nouveauTitre.trim(),
        );
        notifyListeners();
      }
      return true;
    } catch (_) {
      _erreur = 'Impossible de modifier le titre';
      notifyListeners();
      return false;
    }
  }

  Future<bool> supprimerDocumentDefinitif(DocumentModel doc) async {
    try {
      await _service.supprimerDocumentComplet(doc);
      _documents.removeWhere((d) => d.id == doc.id);
      notifyListeners();
      return true;
    } catch (_) {
      _erreur = 'Erreur lors de la suppression du document';
      notifyListeners();
      return false;
    }
  }

  Future<bool> basculerEpingle(DocumentModel doc) async {
    try {
      final supabase = Supabase.instance.client;
      await supabase.rpc('basculer_epingle', params: {'document_id': doc.id});

      // Mise à jour locale immédiate sans recharger
      final index = _documents.indexWhere((d) => d.id == doc.id);
      if (index != -1) {
        _documents[index] = _documents[index].copyWith(epingle: !doc.epingle);
        notifyListeners();
      }
      return true;
    } catch (e) {
      _erreur = 'Impossible de modifier l\'épinglage';
      notifyListeners();
      return false;
    }
  }

  // ═══════════════════════════════════════════════════════════
  // 5. RECHERCHE ET FILTRES
  // ══════════════════════════════════════════
  void rechercherDocuments(String query) {
    _recherche = query;
    notifyListeners();
  }

  void filtrerParType(TypeFichier? type) {
    _filtreType = type;
    notifyListeners();
  }
}
