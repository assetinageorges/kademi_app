// Créer un compte avec Email/MDP.
// Enregistrer les infos du UserModel dans Firestore juste après l'inscription.
// Gérer la déconnexion.

import 'package:supabase_flutter/supabase_flutter.dart';

import '../modeles/user_model.dart';

class AuthService {
  final SupabaseClient _supabase = Supabase.instance.client;
  Stream<AuthState> get AuthStateStream =>
      _supabase.auth.onAuthStateChange;

  //detect les changements d'état (Connecté / Déconnecté)
  Stream<User?> get userStream =>
      _supabase.auth.onAuthStateChange.map((event) => event.session?.user);

  //INSCRIPTION
  Future<User?> registerWithEmail(
    String email,
    String password,
    UserModel userData,
  ) async {
    try {
      print("Tentative d'inscription pour : $email avec le pass : $password ${userData.university} ${userData.domaine} ${userData.departement}");

      // Création du compte dans supabase Auth
      final AuthResponse result = await _supabase.auth.signUp(
        email: email.trim(),
        password: password.trim(),
      );
      final User? user = result.user;
      if (user != null) {
        final profilData = userData.copyWith(id: user.id).toMap();
        // Enregistrement des infos supplémentaires dans la table "profiles" de Supabase
        await _supabase
            .from('profiles')
            .insert(profilData);
            return user;
      }
    } catch (e) {
      print("Erreur Inscription: ${e.toString()}");
      rethrow; // On renvoie l'erreur pour l'afficher dans l'UI plus tard
    }
    return null;
  }

// MISE À JOUR DU PROFIL (Niveau & Photo)
  Future<void> updateAdditionalInfo(
    String uid,
    String niveau,
    String? photoUrl,
  ) async {
    try {
      await _supabase.from('profiles').update({
        'niveau': niveau,
        'photoUrl': photoUrl,
      }).eq('id', uid);
    } catch (e) {
      print("Erreur lors de la mise à jour Firestore : $e");
      rethrow;
    }
  }

  // CONNEXION (Login)
  Future<User?> loginWithEmail(String email, String password) async {
    try {
      final AuthResponse result = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );
      return result.user;
    } catch (e) {
      print("Erreur Connexion: ${e.toString()}");
      rethrow;
    }
  }

  // RÉCUPÉRER LES INFOS DE L'UTILISATEUR (Profil Firestore)
  Future<UserModel?> getUserData(String uid) async {
    try {
      final data = await _supabase
        .from('profiles')
        .select()
        .eq('id', uid)
        .single();
      return UserModel.fromMap(data);
    } catch (e) {
      print("Erreur Récupération Profil: ${e.toString()}");
      return null;
    }
  }

  // DÉCONNEXION
  Future<void> signOut() async {
    await _supabase.auth.signOut();
  }
}
