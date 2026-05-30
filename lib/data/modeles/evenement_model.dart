// lib/data/modeles/evenement_model.dart

class EvenementModel {
  final String id;
  final String associationId;
  final String associationNom;
  final String? associationPhotoUrl;
  final String titre;
  final String description;
  final String lieu;
  final DateTime dateEvenement;
  final String? afficheUrl;
  final int participantsCount;
  final String? publicCible;
  final DateTime createdAt;

  EvenementModel({
    required this.id,
    required this.associationId,
    required this.associationNom,
    this.associationPhotoUrl,
    required this.titre,
    required this.description,
    required this.lieu,
    required this.dateEvenement,
    this.afficheUrl,
    this.participantsCount = 0,
    this.publicCible,
    required this.createdAt,
  });

  factory EvenementModel.depuisMap(Map<String, dynamic> map) {
    return EvenementModel(
      id: map['id'] ?? '',
      associationId: map['association_id'] ?? '',
      associationNom: map['association_nom'] ?? '',
      associationPhotoUrl: map['association_photo_url'],
      titre: map['titre'] ?? '',
      description: map['description'] ?? '',
      lieu: map['lieu'] ?? '',
      dateEvenement: DateTime.parse(map['date_evenement']),
      afficheUrl: map['affiche_url'],
      participantsCount: map['participants_count'] ?? 0,
      publicCible: map['public_cible'],
      createdAt: DateTime.parse(map['created_at']),
    );
  }

  Map<String, dynamic> versMap() {
    return {
      'association_id': associationId,
      'association_nom': associationNom,
      'association_photo_url': associationPhotoUrl,
      'titre': titre,
      'description': description,
      'lieu': lieu,
      'date_evenement': dateEvenement.toIso8601String(),
      'affiche_url': afficheUrl,
      'participants_count': participantsCount,
      'public_cible': publicCible,
    };
  }

  // Date lisible : "Samedi 24 mai 2026"
  String get dateLisible {
    const jours = [
      'Lundi',
      'Mardi',
      'Mercredi',
      'Jeudi',
      'Vendredi',
      'Samedi',
      'Dimanche',
    ];
    const mois = [
      'jan',
      'fév',
      'mar',
      'avr',
      'mai',
      'juin',
      'juil',
      'août',
      'sep',
      'oct',
      'nov',
      'déc',
    ];
    final jour = jours[dateEvenement.weekday - 1];
    final m = mois[dateEvenement.month - 1];
    return '$jour ${dateEvenement.day} $m ${dateEvenement.year}';
  }

  // Heure : "18h00"
  String get heureLisible {
    final h = dateEvenement.hour.toString().padLeft(2, '0');
    final min = dateEvenement.minute.toString().padLeft(2, '0');
    return '${h}h$min';
  }

  // Vrai si l'événement est à venir
  bool get estAVenir => dateEvenement.isAfter(DateTime.now());

  // Nombre de jours restants
  int get joursRestants => dateEvenement.difference(DateTime.now()).inDays;
}
