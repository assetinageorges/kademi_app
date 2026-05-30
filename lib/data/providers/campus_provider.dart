// lib/data/providers/campus_provider.dart
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../modeles/annonce_model.dart';
import '../modeles/evenement_model.dart';
import '../modeles/user_model.dart';

class CampusProvider extends ChangeNotifier {
  final SupabaseClient _supabase = Supabase.instance.client;

  List<AnnonceModel> _annonces = [];
  List<EvenementModel> _evenements = [];
  bool _chargementAnnonces = false;
  bool _chargementEvenements = false;
  String? _erreurAnnonces;
  String? _erreurEvenements;

  // Filtre actif sur les annonces
  TypeAnnonce? _filtreAnnonce; // null = toutes

  // ── Getters ─────────────────────────────────────────────
  bool get chargementAnnonces => _chargementAnnonces;
  bool get chargementEvenements => _chargementEvenements;
  String? get erreurAnnonces => _erreurAnnonces;
  String? get erreurEvenements => _erreurEvenements;
  TypeAnnonce? get filtreAnnonce => _filtreAnnonce;

  List<AnnonceModel> get annoncesFiltrees {
    if (_filtreAnnonce == null) return _annonces;
    return _annonces
        .where((a) => a.type == _filtreAnnonce)
        .toList();
  }

  // Événements triés : à venir d'abord
  List<EvenementModel> get evenements {
    final liste = [..._evenements];
    liste.sort((a, b) => a.dateEvenement.compareTo(b.dateEvenement));
    return liste;
  }

  List<EvenementModel> get evenementsAVenir =>
      evenements.where((e) => e.estAVenir).toList();

  List<EvenementModel> get evenementsPasses =>
      evenements.where((e) => !e.estAVenir).toList();

  // ── INITIALISER ─────────────────────────────────────────
  Future<void> initialiser(UserModel utilisateur) async {
    await Future.wait([
      _chargerAnnonces(utilisateur),
      _chargerEvenements(),
    ]);
  }

  // ── ANNONCES ────────────────────────────────────────────
  Future<void> _chargerAnnonces(UserModel utilisateur) async {
    _chargementAnnonces = true;
    _erreurAnnonces = null;
    notifyListeners();

    try {
      final targetPath =
          '${utilisateur.niveau}_${utilisateur.domaine}_${utilisateur.university}'
              .toUpperCase()
              .replaceAll(' ', '_');

      final data = await _supabase
          .from('annonces')
          .select()
          .eq('target_path', targetPath)
          .order('created_at', ascending: false);

      _annonces =
          (data as List).map((e) => AnnonceModel.depuisMap(e)).toList();
    } catch (e) {
      _erreurAnnonces = 'Impossible de charger les annonces';
      debugPrint('Erreur annonces : $e');
    } finally {
      _chargementAnnonces = false;
      notifyListeners();
    }
  }

  // ── ÉVÉNEMENTS ───────────────────────────────────────────
  Future<void> _chargerEvenements() async {
    _chargementEvenements = true;
    _erreurEvenements = null;
    notifyListeners();

    try {
      final data = await _supabase
          .from('evenements')
          .select()
          .order('date_evenement', ascending: true);

      _evenements =
          (data as List).map((e) => EvenementModel.depuisMap(e)).toList();
    } catch (e) {
      _erreurEvenements = 'Impossible de charger les événements';
      debugPrint('Erreur événements : $e');
    } finally {
      _chargementEvenements = false;
      notifyListeners();
    }
  }

  // ── FILTRER ANNONCES ─────────────────────────────────────
  void filtrerAnnonces(TypeAnnonce? type) {
    _filtreAnnonce = type;
    notifyListeners();
  }

  // ── RAFRAÎCHIR ───────────────────────────────────────────
  Future<void> rafraichir(UserModel utilisateur) async {
    await initialiser(utilisateur);
  }

  // ── MARQUER ANNONCE VUE ──────────────────────────────────
  Future<void> marquerAnnonceVue(String annonceId) async {
    try {
      await _supabase.rpc(
        'incrementer_vue_annonce',
        params: {'annonce_id': annonceId},
      );
      // Mise à jour locale
      final index = _annonces.indexWhere((a) => a.id == annonceId);
      if (index != -1) {
        final a = _annonces[index];
        _annonces[index] = AnnonceModel(
          id: a.id,
          delegueId: a.delegueId,
          delegueNom: a.delegueNom,
          titre: a.titre,
          contenu: a.contenu,
          type: a.type,
          pieceJointeUrl: a.pieceJointeUrl,
          vusCount: (a.vusCount ?? 0) + 1,
          targetPath: a.targetPath,
          createdAt: a.createdAt,
        );
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Erreur marquage vue : $e');
    }
  }
}