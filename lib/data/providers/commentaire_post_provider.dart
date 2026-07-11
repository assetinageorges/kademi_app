// lib/data/providers/commentaire_post_provider.dart
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../modeles/commentaire_post_model.dart';
import '../services/commentaire_post_service.dart';

class CommentairePostProvider extends ChangeNotifier {
  final CommentairePostService _service = CommentairePostService();

  // ── État ─────────────────────────────────────────────────
  final Map<String, List<CommentairePostModel>> _parPost = {};
  final Map<String, bool> _chargement = {};
  final Map<String, RealtimeChannel> _canaux = {};
  String? _erreur;

  // ── Getters ──────────────────────────────────────────────
  List<CommentairePostModel> commentaires(String postId) =>
      _parPost[postId] ?? [];
  bool chargement(String postId) => _chargement[postId] ?? false;
  String? get erreur => _erreur;

  // ── Méthode utilitaire d'enrichissement ──────────────────
  CommentairePostModel _enrichirSiReponse(
    String postId,
    CommentairePostModel comm,
  ) {
    if (comm.replyTo == null) return comm;

    final parent = _parPost[postId]?.firstWhere(
      (c) => c.id == comm.replyTo,
      orElse: () => comm,
    );

    return comm.copyWith(
      replyAuteurNom: parent?.auteurNom,
      replyContenu: parent?.contenu,
    );
  }

  // ── Charger ──────────────────────────────────────────────
  Future<void> charger(String postId) async {
    _chargement[postId] = true;
    _erreur = null;
    notifyListeners();

    try {
      final liste = await _service.charger(postId);
      _parPost[postId] = liste;

      for (int i = 0; i < _parPost[postId]!.length; i++) {
        _parPost[postId]![i] = _enrichirSiReponse(postId, _parPost[postId]![i]);
      }

      _abonner(postId);
    } catch (e) {
      _erreur = 'Impossible de charger les commentaires';
    } finally {
      _chargement[postId] = false;
      notifyListeners();
    }
  }

  // ── Ajouter ──────────────────────────────────────────────
  Future<void> ajouter({
    required String postId,
    required String auteurId,
    required String contenu,
    String? replyTo,
  }) async {
    try {
      final nouveau = await _service.ajouter(
        postId: postId,
        auteurId: auteurId,
        contenu: contenu,
        replyTo: replyTo,
      );

      _parPost[postId] ??= [];

      if (_parPost[postId]!.any((c) => c.id == nouveau.id)) return;

      final enrichi = _enrichirSiReponse(postId, nouveau);
      _parPost[postId]!.add(enrichi);
      notifyListeners();
    } catch (e) {
      _erreur = 'Impossible d\'ajouter le commentaire';
      notifyListeners();
      rethrow;
    }
  }

  // ── Modifier (Nouveau & Optimiste) ───────────────────────
  Future<void> modifier({
    required String postId,
    required String commentaireId,
    required String nouveauContenu,
  }) async {
    // 1. Vérification de sécurité pour éviter les crashs de pointeurs nuls
    final listeCommentaires = _parPost[postId];
    if (listeCommentaires == null) return;

    final index = listeCommentaires.indexWhere((c) => c.id == commentaireId);
    if (index == -1) return;

    // 2. Sauvegarde de l'état initial pour un éventuel retour en arrière
    final avant = listeCommentaires[index];

    // 3. MISE À JOUR OPTIMISTE : On crée une nouvelle liste pour la robustesse de l'UI
    final listeCopie = List<CommentairePostModel>.from(listeCommentaires);
    listeCopie[index] = avant.copyWith(
      contenu: nouveauContenu,
      modifieLe:
          DateTime.now(),
    );

    _parPost[postId] = listeCopie;
    notifyListeners();

    try {
      // 4. Appel API asynchrone vers le service Supabase
      final modifie = await _service.modifier(
        commentaireId: commentaireId,
        nouveauContenu: nouveauContenu,
      );

      // 5. Validation finale avec les vraies données du serveur (ID, timestamps exacts)
      final listeFinale = List<CommentairePostModel>.from(_parPost[postId]!);
      final indexActuel = listeFinale.indexWhere((c) => c.id == commentaireId);
      if (indexActuel != -1) {
        listeFinale[indexActuel] = modifie;
        _parPost[postId] = listeFinale;
        notifyListeners();
      }
    } catch (e) {
      // 6. ROLLBACK : En cas d'erreur, on remet l'ancienne liste en place l'air de rien
      final listeRollback = List<CommentairePostModel>.from(_parPost[postId]!);
      final indexActuel = listeRollback.indexWhere(
        (c) => c.id == commentaireId,
      );
      if (indexActuel != -1) {
        listeRollback[indexActuel] = avant;
        _parPost[postId] = listeRollback;
        notifyListeners();
      }

      debugPrint('Erreur lors de la mise à jour optimiste : $e');
      rethrow;
    }
  }

  // ── Supprimer ─────────────────────────────────────────────
  Future<void> supprimer({
    required String postId,
    required String commentaireId,
  }) async {
    final avant = List<CommentairePostModel>.from(_parPost[postId] ?? []);
    _parPost[postId]?.removeWhere((c) => c.id == commentaireId);
    notifyListeners();

    try {
      await _service.supprimer(commentaireId);
    } catch (e) {
      _parPost[postId] = avant;
      notifyListeners();
      rethrow;
    }
  }

  // ── Realtime ──────────────────────────────────────────────
  void _abonner(String postId) {
    _canaux[postId]?.unsubscribe();
    _canaux[postId] = _service.ecouter(
      postId,

      // ── onNouveau ──────────────────────────────────
      (nouveau) {
        final existe =
            _parPost[postId]?.any((c) => c.id == nouveau.id) ?? false;
        if (existe) return;
        _parPost[postId] ??= [];

        final enrichi = _enrichirSiReponse(
          postId,
          nouveau,
        ); // 🔥 Corrigé : Enrichissement appliqué
        _parPost[postId]!.add(enrichi);
        notifyListeners();
      },

      // ── onSupprime ─────────────────────────────────
      (id) {
        final appartient = _parPost[postId]?.any((c) => c.id == id) ?? false;
        if (!appartient) return;
        _parPost[postId]?.removeWhere((c) => c.id == id);
        notifyListeners();
      },

      // ── onModifie ──────────────────────────────────
      (modifie) {
        final index = _parPost[postId]?.indexWhere((c) => c.id == modifie.id);
        if (index == null || index == -1) return;

        final enrichi = _enrichirSiReponse(
          postId,
          modifie,
        ); // 🔥 Corrigé : Enrichissement appliqué
        _parPost[postId]![index] = enrichi;
        notifyListeners();
      },
    );
  }

  // ── Nettoyage ─────────────────────────────────────────────
  void desabonner(String postId) {
    _canaux[postId]?.unsubscribe();
    _canaux.remove(postId);
  }

  @override
  void dispose() {
    for (final canal in _canaux.values) {
      canal.unsubscribe();
    }
    super.dispose();
  }
}
