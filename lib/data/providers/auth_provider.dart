import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart'; // 
import '../modeles/user_model.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final SupabaseClient _supabase = Supabase.instance.client; // 

  UserModel? _currentUser;
  bool _isLoading = false;

  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _currentUser != null;

  String? _selectedUniversity;
  String? _selectedDomain;
  String? _selectedDepartement;

  String? get selectedUniversity => _selectedUniversity;
  String? get selectedDomain => _selectedDomain;
  String? get selectedDepartement => _selectedDepartement;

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

  // --- INSCRIPTION COMPLÈTE ---
  Future<void> registerComplete({
    required String name,
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    try {
      UserModel initialData = UserModel(
        id: "", // Sera défini par l'ID d'authentification dans AuthService
        name: name,
        email: email,
        university: _selectedUniversity ?? "",
        domaine: _selectedDomain ?? '',
        departement: _selectedDepartement ?? 'Général',
      );
      
      final user = await _authService.registerWithEmail(
        email,
        password,
        initialData,
      );
      
      if (user != null) {
        _currentUser = await _authService.getUserData(user.id);
        notifyListeners();
      } else {
        throw Exception("L'inscription a échoué.");
      }
    } catch (e) {
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // --- MISE À JOUR DU NIVEAU ---
  Future<void> selectNiveau(String niveauChoisi) async {
    if (_currentUser == null) return;
    try {
      _setLoading(true);
      await _authService.updateAdditionalInfo(
        _currentUser!.id, 
        niveauChoisi, 
        _currentUser!.photoUrl
      );
      _currentUser = _currentUser!.copyWith(niveau: niveauChoisi);
      notifyListeners();
    } catch (e) {
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // --- MISE À JOUR DE LA PHOTO (Supabase Storage) ---
  Future<void> updateProfilePhoto() async {
    final picker = ImagePicker();
    final XFile? pickedFile = await picker.pickImage(
      source: ImageSource.gallery, 
      imageQuality: 50
    );

    if (pickedFile != null && _currentUser != null) {
      try {
        _setLoading(true);
        File file = File(pickedFile.path);
        
        // Nom de fichier unique pour le bucket 'avatars'
        final String fileName = '${_currentUser!.id}/avatar_${DateTime.now().millisecondsSinceEpoch}.jpg';
        
        // 1. Upload dans le bucket 'avatars' 
        await _supabase.storage.from('avatars').upload(
          fileName, 
          file,
          fileOptions: const FileOptions(upsert: true),
        );

        // 2. Récupérer l'URL publique
        final String newPhotoUrl = _supabase.storage.from('avatars').getPublicUrl(fileName);

        // 3. Mettre à jour la base de données SQL
        await _authService.updateAdditionalInfo(
          _currentUser!.id, 
          _currentUser!.niveau ?? "", 
          newPhotoUrl
        );

        _currentUser = _currentUser!.copyWith(photoUrl: newPhotoUrl);
        notifyListeners();
      } catch (e) {
        rethrow;
      } finally {
        _setLoading(false);
      }
    }
  }

  // --- INITIALISATION (Vérification de session) ---
  AuthProvider() {
    _checkCurrentUser();
  }

  Future<void> _checkCurrentUser() async {
    final sessionUser = _supabase.auth.currentUser;
    if (sessionUser != null) {
      _currentUser = await _authService.getUserData(sessionUser.id);
      notifyListeners();
    }
  }

  // --- CONNEXION ---
  Future<void> login(String email, String password) async {
    _setLoading(true);
    try {
      final user = await _authService.loginWithEmail(email, password);
      if (user != null) {
        _currentUser = await _authService.getUserData(user.id);
        notifyListeners();
      }
    } catch (e) {
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // --- DÉCONNEXION ---
  Future<void> logout() async {
    await _authService.signOut();
    _currentUser = null;
    notifyListeners();
  }
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}