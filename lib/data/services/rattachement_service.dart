// lib/data/services/rattachement_service.dart
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class RattachementException implements Exception {
  final String message;
  const RattachementException(this.message);

  @override
  String toString() => message;
}

class OptionHierarchie {
  final String id;
  final String libelle;
  const OptionHierarchie(this.id, this.libelle);
}

class SelectionRattachement {
  final String? universiteId;
  final String? faculteId;
  final String? departementId;
  final String? promotionId;

  const SelectionRattachement({
    this.universiteId,
    this.faculteId,
    this.departementId,
    this.promotionId,
  });

  bool get complet =>
      universiteId != null &&
      faculteId != null &&
      departementId != null &&
      promotionId != null;
}

/// Lecture de la hiérarchie universités → facultés → filières → promotions
/// et enregistrement du rattachement d'un profil.
class RattachementService {
  RattachementService({SupabaseClient? client})
    : _supabase = client ?? Supabase.instance.client;

  final SupabaseClient _supabase;

  static const _erreurChargement = RattachementException(
    'Impossible de charger la liste. Vérifie ta connexion puis réessaie.',
  );

  Future<List<Map<String, dynamic>>> _lister(
    String table,
    String colonnes, {
    String? colonneFiltre,
    String? valeurFiltre,
    required String tri,
    bool decroissant = false,
  }) async {
    try {
      final base = _supabase.from(table).select(colonnes);
      final filtre = (colonneFiltre != null && valeurFiltre != null)
          ? base.eq(colonneFiltre, valeurFiltre)
          : base;
      final data = await filtre.order(tri, ascending: !decroissant);
      return (data as List)
          .map((m) => Map<String, dynamic>.from(m as Map))
          .toList();
    } catch (e) {
      debugPrint('Erreur chargement $table : $e');
      throw _erreurChargement;
    }
  }

  Future<List<OptionHierarchie>> universites() async {
    final l = await _lister('universites', 'id, nom, sigle', tri: 'nom');
    return l.map((m) {
      final nom = m['nom'].toString();
      final sigle = m['sigle']?.toString() ?? '';
      return OptionHierarchie(
        m['id'].toString(),
        sigle.isEmpty ? nom : '$nom ($sigle)',
      );
    }).toList();
  }

  Future<List<OptionHierarchie>> facultes(String universiteId) async {
    final l = await _lister(
      'facultes',
      'id, nom',
      colonneFiltre: 'universite_id',
      valeurFiltre: universiteId,
      tri: 'nom',
    );
    return l
        .map((m) => OptionHierarchie(m['id'].toString(), m['nom'].toString()))
        .toList();
  }

  Future<List<OptionHierarchie>> departements(String faculteId) async {
    final l = await _lister(
      'departements',
      'id, nom',
      colonneFiltre: 'faculte_id',
      valeurFiltre: faculteId,
      tri: 'nom',
    );
    return l
        .map((m) => OptionHierarchie(m['id'].toString(), m['nom'].toString()))
        .toList();
  }

  Future<List<OptionHierarchie>> promotions(String departementId) async {
    final l = await _lister(
      'promotions',
      'id, niveau, annee_academique',
      colonneFiltre: 'departement_id',
      valeurFiltre: departementId,
      tri: 'annee_academique',
      decroissant: true,
    );
    // Année la plus récente d'abord, puis niveau croissant.
    l.sort((a, b) {
      final annees = b['annee_academique'].toString().compareTo(
        a['annee_academique'].toString(),
      );
      return annees != 0
          ? annees
          : a['niveau'].toString().compareTo(b['niveau'].toString());
    });
    return l
        .map(
          (m) => OptionHierarchie(
            m['id'].toString(),
            '${m['niveau']} · ${m['annee_academique']}',
          ),
        )
        .toList();
  }

  Future<SelectionRattachement> rattachementActuel(String userId) async {
    try {
      final p = await _supabase
          .from('profiles')
          .select('universite_id, faculte_id, departement_id, promotion_id')
          .eq('id', userId)
          .single();
      return SelectionRattachement(
        universiteId: p['universite_id']?.toString(),
        faculteId: p['faculte_id']?.toString(),
        departementId: p['departement_id']?.toString(),
        promotionId: p['promotion_id']?.toString(),
      );
    } catch (e) {
      debugPrint('Erreur rattachementActuel : $e');
      throw _erreurChargement;
    }
  }

  /// N'écrit que les identifiants hiérarchiques, le statut et la date.
  /// Les colonnes texte historiques (university, domaine, departement,
  /// niveau) ne sont volontairement PAS modifiées.
  Future<void> enregistrer({
    required String userId,
    required SelectionRattachement selection,
  }) async {
    if (!selection.complet) {
      throw const RattachementException(
        'Choisis ton université, ta faculté, ta filière et ta promotion.',
      );
    }
    try {
      final lignes = await _supabase
          .from('profiles')
          .update({
            'universite_id': selection.universiteId,
            'faculte_id': selection.faculteId,
            'departement_id': selection.departementId,
            'promotion_id': selection.promotionId,
            'rattachement_statut': 'complet',
            'rattachement_maj_le': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', userId)
          .select('id');
      if ((lignes as List).isEmpty) {
        throw const RattachementException(
          'Enregistrement impossible : ton profil est introuvable.',
        );
      }
    } on RattachementException {
      rethrow;
    } on PostgrestException catch (e) {
      debugPrint('Erreur enregistrer rattachement : ${e.message}');
      throw const RattachementException(
        'Enregistrement impossible. Réessaie dans un instant.',
      );
    } catch (e) {
      debugPrint('Erreur enregistrer rattachement : $e');
      throw const RattachementException(
        'Enregistrement impossible. Vérifie ta connexion puis réessaie.',
      );
    }
  }
}