// lib/data/services/mandat_service.dart
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../modeles/user_model.dart';

class MandatException implements Exception {
  final String message;
  const MandatException(this.message);

  @override
  String toString() => message;
}

/// Mandat délégué encore valide, utilisable pour publier.
class MandatActif {
  final String id;
  final String portee; // general | faculte | parcours | promotion
  final String? cibleId;
  final DateTime expireLe;

  const MandatActif({
    required this.id,
    required this.portee,
    required this.expireLe,
    this.cibleId,
  });

  factory MandatActif.depuisMap(Map<String, dynamic> map) {
    return MandatActif(
      id: map['id'].toString(),
      portee: map['portee']?.toString() ?? '',
      cibleId: map['cible_id']?.toString(),
      expireLe: DateTime.parse(map['expire_le'].toString()),
    );
  }

  /// Libellé affiché dans le sélecteur de publication.
  String get libelle {
    switch (portee) {
      case 'promotion':
        return 'Ma promotion';
      case 'parcours':
        return 'Ma filière';
      case 'faculte':
        return 'Ma faculté';
      case 'general':
        return 'Toute l\'université';
      default:
        return portee;
    }
  }
}

class MandatService {
  MandatService({SupabaseClient? client})
    : _supabase = client ?? Supabase.instance.client;

  final SupabaseClient _supabase;

  // Du plus large au plus étroit
  static const _ordre = ['general', 'faculte', 'parcours', 'promotion'];

  /// Mandats actifs et non expirés de l'utilisateur, du plus large au plus étroit.
  Future<List<MandatActif>> mandatsActifs(String userId) async {
    try {
      final data = await _supabase
          .from('mandats')
          .select('id, portee, cible_id, expire_le')
          .eq('utilisateur_id', userId)
          .eq('statut', 'actif')
          .gt('expire_le', DateTime.now().toUtc().toIso8601String());

      final mandats = (data as List)
          .map(
            (m) => MandatActif.depuisMap(Map<String, dynamic>.from(m as Map)),
          )
          .toList();

      mandats.sort(
        (a, b) => _ordre.indexOf(a.portee).compareTo(_ordre.indexOf(b.portee)),
      );
      return mandats;
    } catch (e) {
      debugPrint('Erreur mandatsActifs : $e');
      throw const MandatException(
        'Impossible de charger tes mandats. Vérifie ta connexion.',
      );
    }
  }
}

/// Chemin de la promotion, au même format que target_path existant.
String cheminPromotion(UserModel u) =>
    '${u.niveau}_${u.domaine}_${u.university}'.toUpperCase().replaceAll(
      ' ',
      '_',
    );

/// target_path à enregistrer pour un mandat donné.
/// Mêmes conventions que les documents : CAMPUS et FILIERE.
String cheminCiblePourMandat(MandatActif m, String cheminPromotion) {
  switch (m.portee) {
    case 'promotion':
      return cheminPromotion;
    case 'parcours':
      return 'FILIERE';
    case 'general':
      return 'CAMPUS';
    default:
      return 'FACULTE';
  }
}
