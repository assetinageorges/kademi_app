// data/services/service_authentification.dart

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../modeles/user_model.dart';

class AuthService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // ── Flux d'état de session ──────────────────────────
  Stream<AuthState> get fluxEtatAuth =>
      _supabase.auth.onAuthStateChange;

  Stream<User?> get fluxUtilisateur =>
      _supabase.auth.onAuthStateChange
          .map((evenement) => evenement.session?.user);

  User? get utilisateurActuel => _supabase.auth.currentUser;

  // ── INSCRIPTION ────────────────────────────────────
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
        final profilData = donnees.copyWith(id: utilisateur.id).toMap();
        await _supabase.from('profiles').insert(profilData);
        return utilisateur;
      }
    } catch (e) {
      debugPrint("Erreur inscription : ${e.toString()}");
      rethrow;
    }
    return null;
  }

  // ── CONNEXION ──────────────────────────────────────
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
    } catch (e) {
      debugPrint("Erreur connexion : ${e.toString()}");
      rethrow;
    }
  }

  // ── RÉCUPÉRER LE PROFIL ────────────────────────────
  Future<UserModel?> obtenirProfil(String uid) async {
    try {
      final donnees = await _supabase
          .from('profiles')
          .select()
          .eq('id', uid)
          .single();
      return UserModel.fromMap(donnees);
    } catch (e) {
      debugPrint("Erreur récupération profil : ${e.toString()}");
      return null;
    }
  }

  // ── MISE À JOUR ONBOARDING ─────────────────────────
  // Appelée après l'inscription pour compléter le profil
  Future<void> mettreAJourProfil(
    String uid, {
    String? niveau,
    String? photoUrl,
    String? universite,
    String? domaine,
    String? departement,
    String? role,
  }) async {
    try {
      final Map<String, dynamic> miseAJour = {};

      if (niveau != null)       miseAJour['niveau']       = niveau;
      if (photoUrl != null)     miseAJour['photo_url']    = photoUrl; // snake_case
      if (universite != null)   miseAJour['university']   = universite;
      if (domaine != null)      miseAJour['domaine']      = domaine;
      if (departement != null)  miseAJour['departement']  = departement;
      if (role != null)         miseAJour['role']         = role;

      if (miseAJour.isEmpty) return; // Rien à mettre à jour

      await _supabase
          .from('profiles')
          .update(miseAJour)
          .eq('id', uid);
    } catch (e) {
      debugPrint("Erreur mise à jour profil : ${e.toString()}");
      rethrow;
    }
  }

  // ── DÉCONNEXION ────────────────────────────────────
  Future<void> seDeconnecter() async {
    await _supabase.auth.signOut();
  }
}