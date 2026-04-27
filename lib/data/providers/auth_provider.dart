import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../modeles/user_model.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();

  UserModel? _currentUser; // Les infos Firestore de l'étudiant
  bool _isLoading = false; // Pour afficher un petit cercle de chargement

  // Getters pour utiliser ces infos dans l'UI
  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _currentUser != null;

  // variable pour l'inscription
  String? _selectedUniversity;
  String? _selectedDomain;
  String? _selectedDepartement;

  // Getters pour recuperer apres
  String? get selectedUniversity => _selectedUniversity;
  String? get selectedDomain => _selectedDomain;
  String? get selectedDepartement => _selectedDepartement;

  //  Sauvegarder les infos academiques
  void setAcademicInfo({
    required String university,
    required String domaine,
    required String departement,
  }) {
    _selectedUniversity = university;
    _selectedDomain = domaine;
    _selectedDepartement = departement;

    notifyListeners();
  }

  // CREATION DE COMPTE
  Future<void> registerComplete({
    required String name,
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    try {
      UserModel initialData = UserModel(
        id: " ",
        name: name,
        email: email,
        university: _selectedUniversity ?? " ",
        domaine: _selectedDomain ?? '',
        departement: _selectedDepartement ?? 'Général',
      );
      final user = await _authService.registerWithEmail(
        email,
        password,
        initialData,
      );
      if (user == null) {
        throw Exception("L'inscription a échoué. Veuillez réessayer.");
      }
    } catch (e) {
      rethrow;
    } finally {
      _setLoading(false);
      notifyListeners();
    }
  }

Future<void> selectNiveau(String niveauChoisi) async{
  if (_currentUser == null) return;
  try {
    _isLoading=true;
    notifyListeners();
    await _authService.updateAdditionalInfo(_currentUser!.id, niveauChoisi, _currentUser!.photoUrl);
    _currentUser=_currentUser!.copyWith(niveau: niveauChoisi);
    _isLoading = false;
    notifyListeners();
    } catch (e){
      _isLoading=false;
      notifyListeners(); 
      rethrow;
  }
}
  // INITIALISATION (Vérifier si quelqu'un est déjà connecté)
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

  // FONCTION DE CONNEXION (Login)
  Future<void> login(String email, String password) async {
    _setLoading(true);
    try {
      User? user = await _authService.loginWithEmail(email, password);
      if (user != null) {
        _currentUser = await _authService.getUserData(user.uid);
        notifyListeners();
      }
    } catch (e) {
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // FONCTION DE DÉCONNEXION (Logout)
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
