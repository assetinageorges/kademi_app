import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../modeles/user_model.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  
  UserModel? _currentUser;   // Les infos Firestore de l'étudiant
  bool _isLoading = false;   // Pour afficher un petit cercle de chargement

  // Getters pour utiliser ces infos dans l'UI
  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _currentUser != null;

  // 1. INITIALISATION (Vérifier si quelqu'un est déjà connecté)
  AuthProvider() {
    _checkCurrentUser();
  }

  Future<void> _checkCurrentUser() async {
    User? firebaseUser = FirebaseAuth.instance.currentUser;
    if (firebaseUser != null) {
      _currentUser = await _authService.getUserData(firebaseUser.uid);
      notifyListeners(); // On prévient l'app que le profil est chargé
    }
  }

  // 2. FONCTION DE CONNEXION (Login)
  Future<bool> login(String email, String password) async {
    _setLoading(true);
    try {
      User? user = await _authService.loginWithEmail(email, password);
      if (user != null) {
        _currentUser = await _authService.getUserData(user.uid);
        _setLoading(false);
        notifyListeners();
        return true;
      }
    } catch (e) {
      _setLoading(false);
      rethrow; 
    }
    return false;
  }

  // 3. FONCTION DE DÉCONNEXION (Logout)
  Future<void> logout() async {
    await _authService.signOut();
    _currentUser = null;
    notifyListeners(); // L'app va automatiquement repasser à l'écran de Login
  }

  // Petit outil interne pour le chargement
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}