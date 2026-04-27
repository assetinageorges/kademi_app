// Créer un compte avec Email/MDP.
// Enregistrer les infos du UserModel dans Firestore juste après l'inscription.
// Gérer la déconnexion.

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../modeles/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  //detect les changements d'état (Connecté / Déconnecté)
  Stream<User?> get userStream => _auth.authStateChanges();

  //INSCRIPTION
  Future<User?> registerWithEmail(
    String email,
    String password,
    UserModel userData,
  ) async {
    try {
      print("Tentative d'inscription pour : $email avec le pass : $password");

      // Création du compte dans Firebase Auth
      UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );
      User? user = result.user;
      if (user != null) {
        // Une fois le compte créé, on enregistre ses infos dans Firestore
        // On utilise l'UID de Firebase Auth comme ID de document
        await _db.collection('users').doc(user.uid).set(userData.toMap());
        return user;
      }
    } catch (e) {
      print("Erreur Inscription: ${e.toString()}");
      rethrow; // On renvoie l'erreur pour l'afficher dans l'UI plus tard
    }
    return null;
  }

  Future<void> updateAdditionalInfo(
    String uid,
    String niveau,
    String? photoUrl,
  ) async {
    try {
      await _db.collection("users").doc(uid).update({
        'niveau': niveau,
        'photoUrl': photoUrl,
      });
    } catch (e) {
      print("Erreur lors de la mise à jour Firestore : $e");
      rethrow;
    }
  }

  // 3. CONNEXION (Login)
  Future<User?> loginWithEmail(String email, String password) async {
    try {
      UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return result.user;
    } catch (e) {
      print("Erreur Connexion: ${e.toString()}");
      rethrow;
    }
  }

  // 4. RÉCUPÉRER LES INFOS DE L'UTILISATEUR (Profil Firestore)
  Future<UserModel?> getUserData(String uid) async {
    try {
      DocumentSnapshot doc = await _db.collection('users').doc(uid).get();
      if (doc.exists) {
        return UserModel.fromMap(doc.data() as Map<String, dynamic>);
      }
    } catch (e) {
      print("Erreur Récupération Profil: ${e.toString()}");
    }
    return null;
  }

  // 5. DÉCONNEXION
  Future<void> signOut() async {
    await _auth.signOut();
  }
}
