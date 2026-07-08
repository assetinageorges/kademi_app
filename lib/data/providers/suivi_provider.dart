// lib/data/providers/suivi_provider.dart
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../modeles/suivi_model.dart';

class SuiviProvider extends ChangeNotifier {
  final SupabaseClient _supabase = Supabase.instance.client;

  // ── État ────────────────────────────────────────────────────
  List<SuiviModel> _abonnes = []; // ceux qui me suivent
  List<SuiviModel> _abonnements = []; // ceux que je suis
  bool _chargementAbonnes = false;
  bool _chargementAbonnements = false;
  String? _erreur;

  // Cache local — IDs des profils suivis par l'utilisateur connecté
  // Permet de vérifier instantanément si je suis quelqu'un
  final Set<String> _idsAbonnements = {};

  // ── Getters ─────────────────────────────────────────────────
  List<SuiviModel> get abonnes => _abonnes;
  List<SuiviModel> get abonnements => _abonnements;
  bool get chargementAbonnes => _chargementAbonnes;
  bool get chargementAbonnements => _chargementAbonnements;
  String? get erreur => _erreur;
  int get nombreAbonnes => _abonnes.length;
  int get nombreAbonnements => _abonnements.length;

  // ═══════════════════════════════════════════════════════════
  // 1. VÉRIFIER SI JE SUIS UN PROFIL
  // ═══════════════════════════════════════════════════════════

  /// Retourne true si l'utilisateur connecté suit [cibleId]
  /// Utilise le cache local pour une réponse instantanée
  bool estAbonne(String cibleId) => _idsAbonnements.contains(cibleId);

  /// Vérifie en base si l'utilisateur connecté suit [cibleId]
  /// À appeler à l'ouverture d'un profil pour initialiser le cache
  Future<bool> verifierSiAbonne(String cibleId) async {
    try {
      final monId = _supabase.auth.currentUser?.id;
      if (monId == null) return false;

      final data = await _supabase
          .from('suivis')
          .select('id')
          .eq('abonne_id', monId)
          .eq('cible_id', cibleId)
          .maybeSingle();

      final estSuivi = data != null;

      // Mettre à jour le cache
      if (estSuivi) {
        _idsAbonnements.add(cibleId);
      } else {
        _idsAbonnements.remove(cibleId);
      }

      notifyListeners();
      return estSuivi;
    } catch (e) {
      debugPrint('Erreur verifierSiAbonne : $e');
      return false;
    }
  }

  // ═══════════════════════════════════════════════════════════
  // 2. SUIVRE UN PROFIL
  // ═══════════════════════════════════════════════════════════

  /// S'abonner à [cibleId]
  /// Mise à jour optimiste du cache avant la requête
  Future<void> suivre(String cibleId) async {
    final monId = _supabase.auth.currentUser?.id;
    if (monId == null) throw Exception('Utilisateur non connecté');
    if (monId == cibleId) throw Exception('Impossible de se suivre soi-même');

    // Mise à jour optimiste — l'UI réagit immédiatement
    _idsAbonnements.add(cibleId);
    notifyListeners();

    try {
      await _supabase.from('suivis').insert({
        'abonne_id': monId,
        'cible_id': cibleId,
      });

      _notifierNouveauSuivi(monId: monId, cibleId: cibleId);
      debugPrint('✅ Suivi ajouté : $cibleId');
    } catch (e) {
      // Rollback du cache si erreur
      _idsAbonnements.remove(cibleId);
      notifyListeners();
      debugPrint('Erreur suivre : $e');
      rethrow; 
    }
  }

  Future<void> _notifierNouveauSuivi({
    required String monId,
    required String cibleId,
  }) async {
    try {
      // Récupérer mon nom pour la notification
      final profil = await _supabase
          .from('profiles')
          .select('name')
          .eq('id', monId)
          .single();

      final monNom = profil['name'] as String? ?? 'Quelqu\'un';

      await _supabase.functions.invoke(
        'envoyer-notification',
        body: {
          'destinataire_id': cibleId,
          'cible_id': cibleId,
          'titre': '👤 Nouveau abonné',
          'corps': '$monNom a commencé à vous suivre',
          'type': 'follow',
          'route': '/profil/$monId',
        },
      );
    } catch (e) {
      // Non bloquant
      debugPrint('Notification follow non envoyée : $e');
    }
  }

  // ═══════════════════════════════════════════════════════════
  // 3. NE PLUS SUIVRE UN PROFIL
  // ═══════════════════════════════════════════════════════════

  /// Se désabonner de [cibleId]
  /// Mise à jour optimiste du cache avant la requête
  Future<void> nePlusSuivre(String cibleId) async {
    final monId = _supabase.auth.currentUser?.id;
    if (monId == null) throw Exception('Utilisateur non connecté');

    // Mise à jour optimiste
    _idsAbonnements.remove(cibleId);
    notifyListeners();

    try {
      await _supabase
          .from('suivis')
          .delete()
          .eq('abonne_id', monId)
          .eq('cible_id', cibleId);

      debugPrint('✅ Suivi retiré : $cibleId');
    } catch (e) {
      // Rollback du cache si erreur
      _idsAbonnements.add(cibleId);
      notifyListeners();
      debugPrint('Erreur nePlusSuivre : $e');
      rethrow;
    }
  }

  // ═══════════════════════════════════════════════════════════
  // 4. BASCULER SUIVI / NON SUIVI (toggle)
  // ═══════════════════════════════════════════════════════════

  /// Toggle : suit si non abonné, se désabonne sinon
  /// Retourne le nouvel état (true = maintenant abonné)
  Future<bool> basculerSuivi(String cibleId) async {
    if (estAbonne(cibleId)) {
      await nePlusSuivre(cibleId);
      return false;
    } else {
      await suivre(cibleId);
      return true;
    }
  }

  // ═══════════════════════════════════════════════════════════
  // 5. CHARGER LES ABONNÉS D'UN PROFIL
  // ═══════════════════════════════════════════════════════════

  /// Récupère la liste des personnes qui suivent [userId]
  Future<void> chargerAbonnes(String userId) async {
    _chargementAbonnes = true;
    _erreur = null;
    notifyListeners();

    try {
      final data = await _supabase
          .from('suivis')
          .select('''
            id,
            abonne_id,
            cible_id,
            created_at,
            profil_abonne:profiles!abonne_id (
              id,
              name,
              photo_url,
              niveau,
              university
            )
          ''')
          .eq('cible_id', userId)
          .order('created_at', ascending: false);

      _abonnes = (data as List)
          .map((e) => SuiviModel.depuisMap(e as Map<String, dynamic>))
          .toList();

      debugPrint('👥 ${_abonnes.length} abonnés chargés');
    } catch (e) {
      _abonnes = [];
      _erreur = 'Impossible de charger les abonnés';
      debugPrint('Erreur chargerAbonnes : $e');
    } finally {
      _chargementAbonnes = false;
      notifyListeners();
    }
  }

  // ═══════════════════════════════════════════════════════════
  // 6. CHARGER LES ABONNEMENTS D'UN PROFIL
  // ═══════════════════════════════════════════════════════════

  /// Récupère la liste des personnes que [userId] suit
  Future<void> chargerAbonnements(String userId) async {
    _chargementAbonnements = true;
    _erreur = null;
    notifyListeners();

    try {
      final data = await _supabase
          .from('suivis')
          .select('''
            id,
            abonne_id,
            cible_id,
            created_at,
            profil_cible:profiles!cible_id (
              id,
              name,
              photo_url,
              niveau,
              university
            )
          ''')
          .eq('abonne_id', userId)
          .order('created_at', ascending: false);

      _abonnements = (data as List)
          .map((e) => SuiviModel.depuisMap(e as Map<String, dynamic>))
          .toList();

      // Mettre à jour le cache si c'est l'utilisateur connecté
      final monId = _supabase.auth.currentUser?.id;
      if (userId == monId) {
        _idsAbonnements
          ..clear()
          ..addAll(_abonnements.map((s) => s.cibleId));
      }

      debugPrint('👤 ${_abonnements.length} abonnements chargés');
    } catch (e) {
      _abonnements = [];
      _erreur = 'Impossible de charger les abonnements';
      debugPrint('Erreur chargerAbonnements : $e');
    } finally {
      _chargementAbonnements = false;
      notifyListeners();
    }
  }

  // ═══════════════════════════════════════════════════════════
  // 7. INITIALISER AU LOGIN
  // ══════════════════════════════════════════════════
  Future<void> initialiserCache() async {
    final monId = _supabase.auth.currentUser?.id;
    if (monId == null) return;
    await chargerAbonnements(monId);
  }

  /// Réinitialiser à la déconnexion
  void reinitialiser() {
    _abonnes = [];
    _abonnements = [];
    _idsAbonnements.clear();
    _erreur = null;
    _chargementAbonnes = false;
    _chargementAbonnements = false;
    notifyListeners();
  }
}
