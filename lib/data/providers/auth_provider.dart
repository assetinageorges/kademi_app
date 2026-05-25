// auth_provider.dart
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../modeles/user_model.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final SupabaseClient _supabase = Supabase.instance.client;

  UserModel? _currentUser;
  bool _isLoading = false;

  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _currentUser != null;

  // Infos académiques temporaires (onboarding multi-étapes)
  String? _selectedUniversity;
  String? _selectedDomain;
  String? _selectedDepartement;
  RoleUtilisateur _selectedRole = RoleUtilisateur.etudiant;

  String? get selectedUniversity => _selectedUniversity;
  String? get selectedDomain => _selectedDomain;
  String? get selectedDepartement => _selectedDepartement;
  RoleUtilisateur get selectedRole => _selectedRole;

  // Constructeur safe — pas d'async non awaité
  AuthProvider() {
    _initialiser();
  }

  Future<void> _initialiser() async {
    final sessionUser = _supabase.auth.currentUser;
    if (sessionUser != null) {
      _currentUser = await _authService.obtenirProfil(sessionUser.id);
      notifyListeners();
    }
  }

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

  // Setter pour le rôle (écran role_selection)
  void setRole(RoleUtilisateur role) {
    _selectedRole = role;
    notifyListeners();
  }

  // ── INSCRIPTION ────────────────────────────────────
  Future<void> registerComplete({
    required String name,
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    try {
      final UserModel donneesInitiales = UserModel(
        id: '',
        name: name,
        email: email,
        university: _selectedUniversity ?? '',
        domaine: _selectedDomain ?? '',
        departement: _selectedDepartement ?? 'Général',
        role: _selectedRole, // ✅ rôle transmis
      );

      final user = await _authService.inscrireAvecEmail(
        email,
        password,
        donneesInitiales,
      );

      if (user != null) {
        _currentUser = await _authService.obtenirProfil(user.id);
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

  // ── CONNEXION ──────────────────────────────────────
  Future<void> login(String email, String password) async {
    _setLoading(true);
    try {
      final user = await _authService.connecterAvecEmail(email, password);
      if (user != null) {
        _currentUser = await _authService.obtenirProfil(user.id);
        notifyListeners();
      }
    } catch (e) {
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // ── MISE À JOUR DU NIVEAU ──────────────────────────
  Future<void> selectNiveau(String niveauChoisi) async {
    if (_currentUser == null) return;
    _setLoading(true);
    try {
      await _authService.mettreAJourProfil(
        _currentUser!.id,
        niveau: niveauChoisi, 
        photoUrl: _currentUser!.photoUrl,
      );
      _currentUser = _currentUser!.copyWith(niveau: niveauChoisi);
      notifyListeners();
    } catch (e) {
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // ── PHOTO DE PROFIL ────────────────────────────────
  Future<void> updateProfilePhoto() async {
    if (kIsWeb) {
      debugPrint(
        "La mise à jour de la photo de profil n'est pas encore prise en charge sur le web.",
      );
      return;
    }
    final picker = ImagePicker();
    final XFile? fichier = await picker.pickImage(
      source: ImageSource.gallery, // l'OS Android gère déjà Caméra/Galerie
      imageQuality: 70,
      maxWidth: 800, // limite la taille pour Supabase
      maxHeight: 800,
    );

    if (fichier == null || _currentUser == null) return;

    _setLoading(true);
    try {
      final String nomFichier = '${_currentUser!.id}/profile_picture.jpg';

      await _supabase.storage
          .from('avatars')
          .upload(
            nomFichier,
            File(fichier.path),
            fileOptions: const FileOptions(
              upsert: true,
              contentType: 'image/jpeg',
            ),
          );

      final String nouvelleUrl = _supabase.storage
          .from('avatars')
          .getPublicUrl(nomFichier);

      await _authService.mettreAJourProfil(
        _currentUser!.id,
        niveau: _currentUser!.niveau,
        photoUrl: nouvelleUrl,
      );

      _currentUser = _currentUser!.copyWith(photoUrl: nouvelleUrl);
      notifyListeners();
    } catch (e) {
      debugPrint("Erreur upload photo : $e");
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // ── DÉCONNEXION ────────────────────────────────────
  Future<void> logout() async {
    await _authService.seDeconnecter();
    _currentUser = null;
    _selectedUniversity = null;
    _selectedDomain = null;
    _selectedDepartement = null;
    _selectedRole = RoleUtilisateur.etudiant;
    notifyListeners();
  }

  void _setLoading(bool valeur) {
    _isLoading = valeur;
    notifyListeners();
  }
}
