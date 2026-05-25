// data/modeles/post_model.dart

class PostModel {
  final String id;
  final String auteurId;
  final String auteurNom;
  final String? auteurPhotoUrl;
  final String contenu;
  final String? imageUrl;
  final int likesCount;
  final int commentairesCount;
  final String roleAuteur;
  final String? publicCible; // "Ma promo" | "Tout le campus" | nom du groupe
  final DateTime createdAt;

  PostModel({
    required this.id,
    required this.auteurId,
    required this.auteurNom,
    this.auteurPhotoUrl,
    required this.contenu,
    this.imageUrl,
    this.likesCount = 0,
    this.commentairesCount = 0,
    required this.roleAuteur,
    this.publicCible,
    required this.createdAt,
  });

  factory PostModel.depuisMap(Map<String, dynamic> map) {
    return PostModel(
      id: map['id'] ?? '',
      auteurId: map['auteur_id'] ?? '',
      auteurNom: map['auteur_nom'] ?? '',
      auteurPhotoUrl: map['auteur_photo_url'],
      contenu: map['contenu'] ?? '',
      imageUrl: map['image_url'],
      likesCount: map['likes_count'] ?? 0,
      commentairesCount: map['commentaires_count'] ?? 0,
      roleAuteur: map['role_auteur'] ?? 'etudiant',
      publicCible: map['public_cible'],
      createdAt: DateTime.parse(map['created_at']),
    );
  }

  Map<String, dynamic> versMap() {
    return {
      'auteur_id': auteurId,
      'auteur_nom': auteurNom,
      'auteur_photo_url': auteurPhotoUrl,
      'contenu': contenu,
      'image_url': imageUrl,
      'likes_count': likesCount,
      'commentaires_count': commentairesCount,
      'role_auteur': roleAuteur,
      'public_cible': publicCible,
    };
  }

  PostModel copyWith({
    int? likesCount,
    int? commentairesCount,
    String? publicCible,
  }) {
    return PostModel(
      id: id,
      auteurId: auteurId,
      auteurNom: auteurNom,
      auteurPhotoUrl: auteurPhotoUrl,
      contenu: contenu,
      imageUrl: imageUrl,
      likesCount: likesCount ?? this.likesCount,
      commentairesCount: commentairesCount ?? this.commentairesCount,
      roleAuteur: roleAuteur,
      publicCible: publicCible ?? this.publicCible,
      createdAt: createdAt,
    );
  }
}