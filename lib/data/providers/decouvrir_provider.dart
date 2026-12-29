// lib/data/providers/decouvrir_provider.dart
import 'package:flutter/foundation.dart';

import '../modeles/conversation_model.dart';
import '../services/adhesion_service.dart';

enum EtatDecouverte { chargement, pret, erreur, profilIncomplet }

enum TypeResultat { rejoint, demandeEnvoyee, dejaEnvoyee, echec, ignore }

class ResultatAdhesion {
  final TypeResultat type;
  final String? message;

  const ResultatAdhesion(this.type, {this.message});
}

/// État de l'onglet Découvrir. Aucune dépendance à BuildContext.
class DecouvrirProvider extends ChangeNotifier {
  DecouvrirProvider({AdhesionService? service})
    : _service = service ?? AdhesionService();

  final AdhesionService _service;

  EtatDecouverte _etat = EtatDecouverte.chargement;
  List<ConversationModel> _communautes = [];
  final Set<String> _enCours = {};
  final Set<String> _demandesEnvoyees = {};
  String? _erreur;

  // Ignore les réponses obsolètes si deux chargements se chevauchent.
  int _requete = 0;
  bool _disposed = false;

  EtatDecouverte get etat => _etat;
  List<ConversationModel> get communautes => List.unmodifiable(_communautes);
  String? get erreur => _erreur;

  bool estEnCours(String convId) => _enCours.contains(convId);
  bool aDemandeEnvoyee(String convId) => _demandesEnvoyees.contains(convId);

  void _notifier() {
    if (!_disposed) notifyListeners();
  }

  Future<void> charger(String userId, {bool silencieux = false}) async {
    final id = ++_requete;
    if (!silencieux) {
      _etat = EtatDecouverte.chargement;
      _erreur = null;
      _notifier();
    }

    try {
      final rattache = await _service.profilEstRattache(userId);
      if (id != _requete) return;

      if (!rattache) {
        _communautes = [];
        _etat = EtatDecouverte.profilIncomplet;
        _notifier();
        return;
      }

      final resultats = await Future.wait<Object>([
        _service.decouvrirCommunautes(userId),
        _service.chargerMesDemandesEnAttente(userId),
      ]);
      if (id != _requete) return;

      _communautes = resultats[0] as List<ConversationModel>;
      _demandesEnvoyees
        ..clear()
        ..addAll(resultats[1] as Set<String>);
      _erreur = null;
      _etat = EtatDecouverte.pret;
    } on AdhesionException catch (e) {
      if (id != _requete) return;
      _erreur = e.message;
      _etat = EtatDecouverte.erreur;
    } catch (_) {
      if (id != _requete) return;
      _erreur = 'Une erreur est survenue. Réessaie dans un instant.';
      _etat = EtatDecouverte.erreur;
    }
    _notifier();
  }

  /// Rejoint (mode libre) ou demande l'accès (mode sur_demande).
  Future<ResultatAdhesion> agir(
    ConversationModel conv, {
    required String userId,
    required String userNom,
  }) async {
    if (_enCours.contains(conv.id)) {
      return const ResultatAdhesion(TypeResultat.ignore);
    }
    _enCours.add(conv.id);
    _notifier();

    try {
      if (conv.estAdhesionLibre) {
        await _service.rejoindreCanal(
          conversationId: conv.id,
          userId: userId,
          userNom: userNom,
        );
        _communautes.removeWhere((c) => c.id == conv.id);
        return const ResultatAdhesion(TypeResultat.rejoint);
      }

      await _service.demanderAdhesion(
        conversationId: conv.id,
        demandeurId: userId,
      );
      _demandesEnvoyees.add(conv.id);
      return const ResultatAdhesion(TypeResultat.demandeEnvoyee);
    } on DemandeDejaEnvoyeeException catch (e) {
      _demandesEnvoyees.add(conv.id);
      return ResultatAdhesion(TypeResultat.dejaEnvoyee, message: e.message);
    } on AdhesionException catch (e) {
      return ResultatAdhesion(TypeResultat.echec, message: e.message);
    } catch (_) {
      return const ResultatAdhesion(
        TypeResultat.echec,
        message: 'Une erreur est survenue. Réessaie dans un instant.',
      );
    } finally {
      _enCours.remove(conv.id);
      _notifier();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}