// lib/data/services/service_authentification.dart
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../modeles/user_model.dart';

class AuthService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // ── Flux d'état de session ───────────────────────────────
  Stream<AuthState> get fluxEtatAuth => _supabase.auth.onAuthStateChange;

  Stream<User?> get fluxUtilisateur => _supabase.auth.onAuthStateChange
      .map((evenement) => evenement.session?.user);

  User? get utilisateurActuel => _supabase.auth.currentUser;

  // ── INSCRIPTION ──────────────────────────────────────────
  Future<User?> inscrireAvecEmail(
    String email,
    String motDePasse,
    UserModel donnees,
  ) async {
    try {
      final AuthResponse resultat = await _supabase.auth.signUp(
        email: email.trim(),
        password: motDePasse.trim(),
      );

      final User? utilisateur = resultat.user;
      if (utilisateur != null) {
        await _supabase
            .from('profiles')
            .insert(donnees.copyWith(id: utilisateur.id).toMap());
        return utilisateur;
      }
    } on AuthRetryableFetchException {
      // Pas de réseau pendant l'inscription
      throw Exception('Pas de connexion internet. Vérifie ton réseau.');
    } catch (e) {
      debugPrint('Erreur inscription : $e');
      rethrow;
    }
    return null;
  }

  // ── CONNEXION ────────────────────────────────────────────
  Future<User?> connecterAvecEmail(
    String email,
    String motDePasse,
  ) async {
    try {
      final AuthResponse resultat = await _supabase.auth.signInWithPassword(
        email: email.trim(),
        password: motDePasse.trim(),
      );
      return resultat.user;
    } on AuthRetryableFetchException {
      throw Exception('Pas de connexion internet. Vérifie ton réseau.');
    } on AuthException catch (e) {
      // Mauvais identifiants, email non confirmé, etc.
      throw Exception(_messageErreurAuth(e.message));
    } catch (e) {
      debugPrint('Erreur connexion : $e');
      rethrow;
    }
  }

  // ── RÉCUPÉRER LE PROFIL ──────────────────────────────────
  // Retourne null si hors ligne — l'appelant gère ce cas.
  Future<UserModel?> obtenirProfil(String uid) async {
    try {
      final donnees = await _supabase
          .from('profiles')
          .select()
          .eq('id', uid)
          .single();
      return UserModel.fromMap(donnees);
    } on AuthRetryableFetchException {
      // Hors ligne — on ne rethrow pas, on retourne null
      // AuthProvider utilisera la session locale
      debugPrint('Profil non récupéré : hors ligne');
      return null;
    } catch (e) {
      debugPrint('Erreur récupération profil : $e');
      return null;
    }
  }

  // ── MISE À JOUR PROFIL ───────────────────────────────────
  Future<void> mettreAJourProfil(
    String uid, {
    String? niveau,
    String? photoUrl,
    String? couvertureUrl,
    String? universite,
    String? domaine,
    String? departement,
    String? role,
  }) async {
    final Map<String, dynamic> miseAJour = {};

    if (niveau != null)      miseAJour['niveau']      = niveau;
    if (photoUrl != null)    miseAJour['photo_url']   = photoUrl;
    if (couvertureUrl != null) miseAJour['couverture_url'] = couvertureUrl;
    if (universite != null)  miseAJour['university']  = universite;
    if (domaine != null)     miseAJour['domaine']     = domaine;
    if (departement != null) miseAJour['departement'] = departement;
    if (role != null)        miseAJour['role']        = role;

    if (miseAJour.isEmpty) return;

    try {
      await _supabase.from('profiles').update(miseAJour).eq('id', uid);
    } on AuthRetryableFetchException {
      throw Exception('Pas de connexion internet. Réessaie plus tard.');
    } catch (e) {
      debugPrint('Erreur mise à jour profil : $e');
      rethrow;
    }
  }

  // ── DÉCONNEXION ──────────────────────────────────────────
  Future<void> seDeconnecter() async {
    await _supabase.auth.signOut();
  }

  // ── Messages d'erreur lisibles ───────────────────────────
  String _messageErreurAuth(String message) {
    final msg = message.toLowerCase();
    if (msg.contains('invalid login')) return 'Email ou mot de passe incorrect.';
    if (msg.contains('email not confirmed')) return 'Confirme ton email avant de te connecter.';
    if (msg.contains('too many requests')) return 'Trop de tentatives. Réessaie dans quelques minutes.';
    return message;
  }
}