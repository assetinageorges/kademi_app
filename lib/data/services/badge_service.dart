// lib/data/services/badge_service.dart
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../modeles/user_model.dart';

/// Erreur lisible par l'utilisateur (le message peut être affiché tel quel).
class BadgeException implements Exception {
  final String message;
  const BadgeException(this.message);

  @override
  String toString() => message;
}

class DemandeBadge {
  final String id;
  final String statut;
  final String? motifRejet;
  final String? porteeDemandee;
  final DateTime createdAt;

  const DemandeBadge({
    required this.id,
    required this.statut,
    required this.createdAt,
    this.motifRejet,
    this.porteeDemandee,
  });

  static const _statutsEnCours = {
    'soumise',
    'paiement_requis',
    'payee',
    'en_attente_validation',
  };

  bool get enCours => _statutsEnCours.contains(statut);
  bool get rejetee => statut == 'rejete';

  factory DemandeBadge.depuisMap(Map<String, dynamic> map) {
    final infos = map['infos_soumises'];
    return DemandeBadge(
      id: map['id']?.toString() ?? '',
      statut: map['statut']?.toString() ?? 'soumise',
      motifRejet: map['motif_rejet']?.toString(),
      porteeDemandee: infos is Map ? infos['portee_demandee']?.toString() : null,
      createdAt:
          DateTime.tryParse(map['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

class EtatAnnonceur {
  final bool estAnnonceur;
  final DemandeBadge? derniereDemande;

  const EtatAnnonceur({required this.estAnnonceur, this.derniereDemande});
}

/// Demandes de badge (Annonceur). Séparé de MessageService volontairement :
/// une seule responsabilité, injectable et testable.
class BadgeService {
  BadgeService({SupabaseClient? client})
    : _supabase = client ?? Supabase.instance.client;

  final SupabaseClient _supabase;

  static const int motivationMin = 30;
  static const int motivationMax = 400;

  /// Statut réel (relu en base, pas depuis le cache de session) + dernière demande.
  Future<EtatAnnonceur> chargerEtatAnnonceur(String userId) async {
    try {
      final profil = await _supabase
          .from('profiles')
          .select('statut_etudiant')
          .eq('id', userId)
          .single();

      final derniere = await _supabase
          .from('demandes_badge')
          .select('id, statut, motif_rejet, infos_soumises, created_at')
          .eq('demandeur_id', userId)
          .eq('type_demande', 'communautaire')
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();

      return EtatAnnonceur(
        estAnnonceur: profil['statut_etudiant'] == 'annonceur',
        derniereDemande: derniere == null
            ? null
            : DemandeBadge.depuisMap(Map<String, dynamic>.from(derniere)),
      );
    } catch (e) {
      debugPrint('Erreur chargerEtatAnnonceur : $e');
      throw const BadgeException(
        'Impossible de vérifier ta demande pour le moment. '
        'Vérifie ta connexion puis réessaie.',
      );
    }
  }

  /// Envoie une demande Annonceur (type_demande = 'communautaire').
  /// L'attribution de la portée reste soumise à validation : on ne fait ici
  /// que *demander* (portee_demandee).
  Future<void> soumettreDemandeAnnonceur({
    required String userId,
    required PorteeDiffusion portee,
    required String motivation,
  }) async {
    final texte = motivation.trim();
    if (texte.length < motivationMin || texte.length > motivationMax) {
      throw const BadgeException(
        'Ta description doit contenir entre $motivationMin et '
        '$motivationMax caractères.',
      );
    }
    if (portee == PorteeDiffusion.interUniversitaire) {
      throw const BadgeException(
        'Cette portée n\'est pas disponible pour une demande Annonceur.',
      );
    }

    try {
      await _supabase.from('demandes_badge').insert({
        'demandeur_id': userId,
        'type_demande': 'communautaire',
        'statut': 'soumise',
        'infos_soumises': {
          'portee_demandee': portee.valeurBdd,
          'motivation': texte,
          'charte_acceptee': true,
        },
      });
    } on PostgrestException catch (e) {
      // 23505 : index unique « une demande en cours par personne et par type »
      if (e.code == '23505') {
        throw const BadgeException(
          'Tu as déjà une demande en cours d\'examen. '
          'Nous te prévenons dès qu\'elle est traitée.',
        );
      }
      if (e.code == '42501' || e.message.contains('row-level security')) {
        throw const BadgeException(
          'Tu ne peux pas envoyer cette demande pour le moment.',
        );
      }
      debugPrint('Erreur soumettreDemandeAnnonceur : ${e.message}');
      throw const BadgeException('L\'envoi a échoué. Réessaie dans un instant.');
    } catch (e) {
      debugPrint('Erreur soumettreDemandeAnnonceur : $e');
      throw const BadgeException(
        'L\'envoi a échoué. Vérifie ta connexion puis réessaie.',
      );
    }
  }
}