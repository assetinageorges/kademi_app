// data/modeles/evenement_model.dart

class EvenementModel {
  final String id;
  final String associationId;
  final String associationNom;
  final String titre;
  final String description;
  final String lieu;
  final DateTime dateEvenement;
  final String? afficheUrl;
  final int participantsCount;
  final DateTime createdAt;

  EvenementModel({
    required this.id,
    required this.associationId,
    required this.associationNom,
    required this.titre,
    required this.description,
    required this.lieu,
    required this.dateEvenement,
    this.afficheUrl,
    this.participantsCount = 0,
    required this.createdAt,
  });

  factory EvenementModel.depuisMap(Map<String, dynamic> map) {
    return EvenementModel(
      id: map['id'] ?? '',
      associationId: map['association_id'] ?? '',
      associationNom: map['association_nom'] ?? '',
      titre: map['titre'] ?? '',
      description: map['description'] ?? '',
      lieu: map['lieu'] ?? '',
      dateEvenement: DateTime.parse(map['date_evenement']),
      afficheUrl: map['affiche_url'],
      participantsCount: map['participants_count'] ?? 0,
      createdAt: DateTime.parse(map['created_at']),
    );
  }

  Map<String, dynamic> versMap() {
    return {
      'association_id': associationId,
      'association_nom': associationNom,
      'titre': titre,
      'description': description,
      'lieu': lieu,
      'date_evenement': dateEvenement.toIso8601String(),
      'affiche_url': afficheUrl,
      'participants_count': participantsCount,
    };
  }
}