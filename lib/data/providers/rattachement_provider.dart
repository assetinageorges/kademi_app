// lib/data/providers/rattachement_provider.dart
import 'package:flutter/foundation.dart';

import '../services/rattachement_service.dart';

enum NiveauHierarchie { universite, faculte, departement, promotion }

/// État de l'écran « Compléter mon profil » : quatre listes en cascade.
/// Choisir un niveau vide les niveaux inférieurs et charge le suivant.
class RattachementProvider extends ChangeNotifier {
  RattachementProvider({RattachementService? service})
    : _service = service ?? RattachementService();

  final RattachementService _service;

  final Map<NiveauHierarchie, List<OptionHierarchie>> _options = {
    for (final n in NiveauHierarchie.values) n: const [],
  };
  final Map<NiveauHierarchie, String?> _choix = {
    for (final n in NiveauHierarchie.values) n: null,
  };
  final Map<NiveauHierarchie, int> _jetons = {
    for (final n in NiveauHierarchie.values) n: 0,
  };
  final Set<NiveauHierarchie> _enChargement = {};

  bool _initialisation = true;
  bool _enregistrement = false;
  bool _disposed = false;
  String? _erreurInit;
  String? _erreurAction;

  List<OptionHierarchie> options(NiveauHierarchie n) => _options[n]!;
  String? choix(NiveauHierarchie n) => _choix[n];
  bool enChargement(NiveauHierarchie n) => _enChargement.contains(n);

  /// Un niveau est actif quand son parent est choisi.
  bool actif(NiveauHierarchie n) {
    final parent = _parent(n);
    return parent == null || _choix[parent] != null;
  }

  bool get initialisation => _initialisation;
  bool get enregistrement => _enregistrement;
  String? get erreurInit => _erreurInit;
  String? get erreurAction => _erreurAction;
  bool get complet => NiveauHierarchie.values.every((n) => _choix[n] != null);

  NiveauHierarchie? _parent(NiveauHierarchie n) =>
      n.index == 0 ? null : NiveauHierarchie.values[n.index - 1];

  NiveauHierarchie? _enfant(NiveauHierarchie n) =>
      n.index == NiveauHierarchie.values.length - 1
      ? null
      : NiveauHierarchie.values[n.index + 1];

  void _notifier() {
    if (!_disposed) notifyListeners();
  }

  Future<List<OptionHierarchie>> _charger(
    NiveauHierarchie niveau,
    String? parentId,
  ) {
    switch (niveau) {
      case NiveauHierarchie.universite:
        return _service.universites();
      case NiveauHierarchie.faculte:
        return _service.facultes(parentId!);
      case NiveauHierarchie.departement:
        return _service.departements(parentId!);
      case NiveauHierarchie.promotion:
        return _service.promotions(parentId!);
    }
  }

  /// Charge la liste des universités puis réhydrate la sélection existante,
  /// niveau par niveau, tant qu'elle reste cohérente avec les listes.
  Future<void> initialiser(String userId) async {
    _initialisation = true;
    _erreurInit = null;
    _notifier();

    try {
      final actuel = await _service.rattachementActuel(userId);
      final enregistre = {
        NiveauHierarchie.universite: actuel.universiteId,
        NiveauHierarchie.faculte: actuel.faculteId,
        NiveauHierarchie.departement: actuel.departementId,
        NiveauHierarchie.promotion: actuel.promotionId,
      };

      for (final n in NiveauHierarchie.values) {
        final parent = _parent(n);
        if (parent != null && _choix[parent] == null) break;
        _options[n] = await _charger(n, parent == null ? null : _choix[parent]);
        final id = enregistre[n];
        if (id != null && _options[n]!.any((o) => o.id == id)) {
          _choix[n] = id;
        } else {
          break;
        }
      }
    } on RattachementException catch (e) {
      _erreurInit = e.message;
    }
    _initialisation = false;
    _notifier();
  }

  Future<void> choisir(NiveauHierarchie niveau, String id) async {
    if (_choix[niveau] == id) return;
    _choix[niveau] = id;
    _erreurAction = null;

    // Les niveaux inférieurs sont invalidés, y compris leurs chargements en vol.
    for (var n = _enfant(niveau); n != null; n = _enfant(n)) {
      _choix[n] = null;
      _options[n] = const [];
      _jetons[n] = _jetons[n]! + 1;
      _enChargement.remove(n);
    }
    _notifier();

    final enfant = _enfant(niveau);
    if (enfant == null) return;

    final jeton = _jetons[enfant]! + 1;
    _jetons[enfant] = jeton;
    _enChargement.add(enfant);
    _notifier();
    try {
      final liste = await _charger(enfant, id);
      if (jeton != _jetons[enfant]) return; // réponse obsolète
      _options[enfant] = liste;
    } on RattachementException catch (e) {
      if (jeton != _jetons[enfant]) return;
      _erreurAction = e.message;
    } finally {
      if (jeton == _jetons[enfant]) _enChargement.remove(enfant);
      _notifier();
    }
  }

  Future<bool> enregistrer(String userId) async {
    if (!complet || _enregistrement) return false;
    _enregistrement = true;
    _erreurAction = null;
    _notifier();
    try {
      await _service.enregistrer(
        userId: userId,
        selection: SelectionRattachement(
          universiteId: _choix[NiveauHierarchie.universite],
          faculteId: _choix[NiveauHierarchie.faculte],
          departementId: _choix[NiveauHierarchie.departement],
          promotionId: _choix[NiveauHierarchie.promotion],
        ),
      );
      return true;
    } on RattachementException catch (e) {
      _erreurAction = e.message;
      return false;
    } finally {
      _enregistrement = false;
      _notifier();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}