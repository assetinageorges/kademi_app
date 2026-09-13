// lib/data/providers/auth_provider.dart
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../modeles/user_model.dart';
import '../modeles/mandat_model.dart';

import 'package:kademi_app/data/providers/suivi_provider.dart';

import '../services/auth_service.dart';
import '../services/notification_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final SupabaseClient _supabase = Supabase.instance.client;

  SuiviProvider? _suiviProvider;

  // déclenche le cache si l'utilisateur est déjà présent
  void injecterSuiviProvider(SuiviProvider suiviProvider) {
    _suiviProvider = suiviProvider;
    if (_currentUser != null) {
      _suiviProvider?.initialiserCache();
    }
  }

  UserModel? _currentUser;
  bool _isLoading = false;
  bool _estHorsLigne = false; // ← nouveau : état réseau
  String? _erreurReseau; // ← nouveau : message à afficher dans l'UI

  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _currentUser != null;
  bool get estHorsLigne => _estHorsLigne;
  String? get erreurReseau => _erreurReseau;

  // Infos académiques temporaires (onboarding multi-étapes)
  String? _selectedUniversity;
  String? _selectedDomain;
  String? _selectedDepartement;
  RoleUtilisateur _selectedRole = RoleUtilisateur.etudiant;

  String? get selectedUniversity => _selectedUniversity;
  String? get selectedDomain => _selectedDomain;
  String? get selectedDepartement => _selectedDepartement;
  RoleUtilisateur get selectedRole => _selectedRole;

  // ── Mandat délégué actif (portée la plus large, s'il y en a plusieurs) ──
  MandatModel? _mandatActif;
  MandatModel? get mandatActif => _mandatActif;
  bool get estDelegueActif => _mandatActif != null && !_mandatActif!.estExpire;

  AuthProvider() {
    _initialiser();
  }

  // ── INITIALISATION AU DÉMARRAGE ──────────────────────────
  Future<void> _initialiser() async {
    final sessionUser = _supabase.auth.currentUser;
    if (sessionUser == null) return;

    final profil = await _authService.obtenirProfil(sessionUser.id);

    // ✅ addPostFrameCallback : notifyListeners() ne sera appelé
    // qu'après que le premier frame soit entièrement construit.
    // Évite le crash "dirty widget in wrong build scope" au démarrage.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _currentUser = profil ?? _userDepuisSession(sessionUser);
      _estHorsLigne = profil == null;
      _erreurReseau = profil == null
          ? 'Mode hors ligne — certaines données peuvent être incomplètes.'
          : null;
      notifyListeners();

      //Initialiser le cache ici si le SuiviProvider est déjà injecté
      if (_currentUser != null && !_estHorsLigne) {
        await _suiviProvider?.initialiserCache();
        await _chargerMandatActif(_currentUser!.id);
        notifyListeners();
      }
    });
  }

  // ── CONNEXION ────────────────────────────────────────────
  Future<void> login(String email, String password) async {
    _setLoading(true);
    try {
      final user = await _authService.connecterAvecEmail(email, password);
      if (user != null) {
        final profil = await _authService.obtenirProfil(user.id);
        _currentUser = profil ?? _userDepuisSession(user);
        _estHorsLigne = profil == null;
        _erreurReseau = profil == null
            ? 'Connecté, mais profil non chargé (hors ligne).'
            : null;
        await NotificationService.instance.synchroniserToken(user.id);
        await _suiviProvider?.initialiserCache();
        if (!_estHorsLigne) await _chargerMandatActif(user.id);
        notifyListeners();
      }
    } catch (e) {
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // ── INSCRIPTION ──────────────────────────────────────────
  Future<void> registerComplete({
    required String name,
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    try {
      final donneesInitiales = UserModel(
        id: '',
        name: name,
        email: email,
        university: _selectedUniversity ?? '',
        domaine: _selectedDomain ?? '',
        departement: _selectedDepartement ?? 'Général',
        role: _selectedRole,
      );

      final user = await _authService.inscrireAvecEmail(
        email,
        password,
        donneesInitiales,
      );

      if (user != null) {
        _currentUser = await _authService.obtenirProfil(user.id);
        await NotificationService.instance.synchroniserToken(user.id);
        await _suiviProvider?.initialiserCache();
        if (!_estHorsLigne) await _chargerMandatActif(user.id);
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

  // ── CHARGER LE MANDAT DÉLÉGUÉ ACTIF ──────────────────────
  // Priorité : general > faculte > parcours > promotion
  // Un utilisateur peut avoir plusieurs mandats actifs simultanés
  // (ex: délégué de promo ET délégué général) — on affiche le plus large.
  Future<void> _chargerMandatActif(String userId) async {
    try {
      final data = await _supabase
          .from('mandats')
          .select()
          .eq('utilisateur_id', userId)
          .eq('statut', 'actif')
          .order(
            'portee',
            ascending: true,
          ); // trié alphabétiquement, réordonné ci-dessous

      if (data == null || (data as List).isEmpty) {
        _mandatActif = null;
        return;
      }

      // Ordre de priorité explicite (l'ordre alphabétique de 'portee' ne correspond pas à la hiérarchie voulue)
      const prioriteOrdre = ['general', 'faculte', 'parcours', 'promotion'];

      final mandats = data
          .map((m) => MandatModel.depuisMap(m as Map<String, dynamic>))
          .toList();

      mandats.sort(
        (a, b) => prioriteOrdre
            .indexOf(a.portee.name)
            .compareTo(prioriteOrdre.indexOf(b.portee.name)),
      );

      _mandatActif = mandats.first;
    } catch (e) {
      debugPrint('Erreur chargement mandat actif : $e');
      _mandatActif = null;
    }
  }

  // ── MISE À JOUR DU NIVEAU ────────────────────────────────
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

  // ── PHOTO DE COUVERTURE ──────────────────────────────────
  Future<void> updateCoverPhoto() async {
    if (kIsWeb) {
      debugPrint('Upload photo non supporté sur web pour le moment.');
      return;
    }

    final picker = ImagePicker();
    final XFile? fichier = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
      maxWidth: 1200, // couverture = plus large que l'avatar
      maxHeight: 675, // ratio 16:9 approximatif
    );

    if (fichier == null || _currentUser == null) return;

    _setLoading(true);
    try {
      final String nomFichier = '${_currentUser!.id}/cover_picture.jpg';

      final bytes = await fichier.readAsBytes();
      await _supabase.storage
          .from('covers') // ⚠️ nouveau bucket à créer
          .uploadBinary(
            nomFichier,
            bytes,
            fileOptions: const FileOptions(
              upsert: true,
              contentType: 'image/jpeg',
            ),
          );

      final String nouvelleUrl = _supabase.storage
          .from('covers')
          .getPublicUrl(nomFichier);

      await _authService.mettreAJourProfil(
        _currentUser!.id,
        couvertureUrl: nouvelleUrl,
      );

      _currentUser = _currentUser!.copyWith(couvertureUrl: nouvelleUrl);
      notifyListeners();
    } on AuthRetryableFetchException {
      throw Exception('Pas de connexion. Couverture non sauvegardée.');
    } catch (e) {
      debugPrint('Erreur upload couverture : $e');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // ── PHOTO DE PROFIL ──────────────────────────────────────
  Future<void> updateProfilePhoto() async {
    if (kIsWeb) {
      debugPrint('Upload photo non supporté sur web pour le moment.');
      return;
    }

    final picker = ImagePicker();
    final XFile? fichier = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
      maxWidth: 800,
      maxHeight: 800,
    );

    if (fichier == null || _currentUser == null) return;

    _setLoading(true);
    try {
      final String nomFichier = '${_currentUser!.id}/profile_picture.jpg';

      // Upload binaire — compatible Web + Mobile
      final bytes = await fichier.readAsBytes();
      await _supabase.storage
          .from('avatars')
          .uploadBinary(
            nomFichier,
            bytes,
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
        photoUrl: nouvelleUrl,
      );

      _currentUser = _currentUser!.copyWith(photoUrl: nouvelleUrl);
      notifyListeners();
    } on AuthRetryableFetchException {
      throw Exception('Pas de connexion. Photo non sauvegardée.');
    } catch (e) {
      debugPrint('Erreur upload photo : $e');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // ── RÉESSAYER LA CONNEXION RÉSEAU ────────────────────────
  // Appelé depuis l'UI quand l'utilisateur appuie sur "Réessayer"
  Future<void> reessayerConnexion() async {
    if (_currentUser == null) return;
    _setLoading(true);
    try {
      final profil = await _authService.obtenirProfil(_currentUser!.id);
      if (profil != null) {
        _currentUser = profil;
        _estHorsLigne = false;
        _erreurReseau = null;
        await _suiviProvider?.initialiserCache();
        notifyListeners();
      }
    } catch (_) {
      // Toujours hors ligne — on ne fait rien
    } finally {
      _setLoading(false);
    }
  }

  // ── DÉCONNEXION ──────────────────────────────────────────
  Future<void> logout() async {
    _suiviProvider?.reinitialiser();
    await NotificationService.instance.desactiverToken();
    await _authService.seDeconnecter();
    _currentUser = null;
    _mandatActif = null;
    _selectedUniversity = null;
    _selectedDomain = null;
    _selectedDepartement = null;
    _selectedRole = RoleUtilisateur.etudiant;
    _estHorsLigne = false;
    _erreurReseau = null;
    await _suiviProvider?.initialiserCache();
    notifyListeners();
  }

  // ── SETTERS ONBOARDING ───────────────────────────────────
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

  void setRole(RoleUtilisateur role) {
    _selectedRole = role;
    notifyListeners();
  }

  // ── HELPERS PRIVÉS ───────────────────────────────────────
  void _setLoading(bool valeur) {
    _isLoading = valeur;
    notifyListeners();
  }

  // Construit un UserModel minimal depuis la session Supabase
  // quand le profil Supabase n'est pas accessible (hors ligne).
  UserModel _userDepuisSession(User sessionUser) {
    final meta = sessionUser.userMetadata ?? {};
    final nom =
        meta['name'] as String? ??
        meta['full_name'] as String? ??
        meta['username'] as String? ??
        (sessionUser.email?.split('@').first ?? 'Utilisateur');

    return UserModel(
      id: sessionUser.id,
      name: nom,
      email: sessionUser.email ?? '',
      university: '',
      domaine: '',
      departement: '',
      role: RoleUtilisateur.etudiant,
    );
  }
}
