// lib/data/providers/document_provider.dart
import 'package:flutter/foundation.dart';
import '../modeles/document_model.dart';
import '../modeles/user_model.dart';
import '../services/document_service.dart';

class DocumentProvider extends ChangeNotifier {
  final DocumentService _service = DocumentService();

  List<DocumentModel> _documents = [];
  bool _chargement = false;
  String? _erreur;
  String _recherche = '';
  TypeFichier? _filtreType; // null = tous

  // Progression de téléchargement par document id
  final Map<String, double> _progressions = {};

  // ── Getters ─────────────────────────────────────────────
  bool get chargement => _chargement;
  String? get erreur => _erreur;
  String get recherche => _recherche;
  TypeFichier? get filtreType => _filtreType;

  // Documents filtrés selon recherche + type
  List<DocumentModel> get documentsFiltres {
    return _documents.where((doc) {
      final matchRecherche = _recherche.isEmpty ||
          doc.titre.toLowerCase().contains(_recherche.toLowerCase()) ||
          doc.auteurNom.toLowerCase().contains(_recherche.toLowerCase());

      final matchType =
          _filtreType == null || doc.typeFichier == _filtreType;

      return matchRecherche && matchType;
    }).toList();
  }

  // Documents téléchargés localement
  List<DocumentModel> get documentsLocaux =>
      _documents.where((d) => d.estTelecherge).toList();

  double? progressionPour(String id) => _progressions[id];
  bool estEnTelechargeement(String id) => _progressions.containsKey(id);

  // ── CHARGER ─────────────────────────────────────────────
  Future<void> charger(UserModel utilisateur) async {
    _chargement = true;
    _erreur = null;
    notifyListeners();

    try {
      final targetPath =
          '${utilisateur.niveau}_${utilisateur.domaine}_${utilisateur.university}'
              .toUpperCase()
              .replaceAll(' ', '_');

      _documents = await _service.chargerDocuments(targetPath);

      // Vérifier quels documents sont déjà téléchargés localement
      for (final doc in _documents) {
        final chemin = await _service.cheminLocal(doc);
        if (chemin != null) doc.cheminLocal = chemin;
      }
    } catch (e) {
      _erreur = 'Impossible de charger les documents';
    } finally {
      _chargement = false;
      notifyListeners();
    }
  }

  // ── TÉLÉCHARGER ──────────────────────────────────────────
  Future<void> telecharger(DocumentModel doc) async {
    if (estEnTelechargeement(doc.id)) return;
    if (doc.estTelecherge) return;

    _progressions[doc.id] = 0.0;
    notifyListeners();

    try {
      final chemin = await _service.telecharger(
        doc,
        onProgress: (p) {
          _progressions[doc.id] = p;
          notifyListeners();
        },
      );

      // Mettre à jour le chemin local dans le modèle
      doc.cheminLocal = chemin;
    } catch (e) {
      // Erreur → retirer la progression
    } finally {
      _progressions.remove(doc.id);
      notifyListeners();
    }
  }

  // ── SUPPRIMER LOCAL ──────────────────────────────────────
  Future<void> supprimerLocal(DocumentModel doc) async {
    await _service.supprimerLocal(doc);
    doc.cheminLocal = null;
    notifyListeners();
  }

  // ── RECHERCHE ────────────────────────────────────────────
  void rechercherDocuments(String query) {
    _recherche = query;
    notifyListeners();
  }

  // ── FILTRE TYPE ──────────────────────────────────────────
  void filtrerParType(TypeFichier? type) {
    _filtreType = type;
    notifyListeners();
  }

  // ── RAFRAÎCHIR ───────────────────────────────────────────
  Future<void> rafraichir(UserModel utilisateur) async {
    await charger(utilisateur);
  }
}