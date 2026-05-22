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
      'role_auteur': roleAuteur,
      'commentaires_count': commentairesCount,
    };
  }

  PostModel copyWith({int? likesCount}) {
    
    return PostModel(
      id: id,
      auteurId: auteurId,
      auteurNom: auteurNom,
      auteurPhotoUrl: auteurPhotoUrl,
      contenu: contenu,
      imageUrl: imageUrl,
      likesCount: likesCount ?? this.likesCount,
      commentairesCount: commentairesCount,
      roleAuteur: roleAuteur ?? this.roleAuteur,
      createdAt: createdAt,
    );
  }
}
