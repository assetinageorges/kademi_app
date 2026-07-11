// lib/data/modeles/commentaire_post_model.dart

class CommentairePostModel {
  final String id;
  final String postId;
  final String auteurId;
  final String auteurNom;
  final String? auteurPhoto;
  final String contenu;
  final String? replyTo;
  final String? replyAuteurNom; // chargé côté client
  final String? replyContenu; // chargé côté client
  final int likesCount;
  final DateTime? modifieLe; // date de dernière modification
  final DateTime createdAt;

  const CommentairePostModel({
    required this.id,
    required this.postId,
    required this.auteurId,
    required this.auteurNom,
    this.auteurPhoto,
    required this.contenu,
    this.replyTo,
    this.replyAuteurNom,
    this.replyContenu,
    this.likesCount = 0,
    required this.modifieLe,
    required this.createdAt,
  });

  factory CommentairePostModel.depuisMap(Map<String, dynamic> map) {
    final profil = map['auteur'] as Map<String, dynamic>?;
    return CommentairePostModel(
      id: map['id'] as String,
      postId: map['post_id'] as String,
      auteurId: map['auteur_id'] as String,

      auteurNom: profil?['name'] as String,
      auteurPhoto: profil?['photo_url'] as String?,

      contenu: map['contenu'] as String,
      replyTo: map['reply_to'] as String?,
      likesCount: map['likes_count'] as int? ?? 0,
      modifieLe: map['modifie_le'] != null 
          ? DateTime.parse(map['modifie_le'] as String) 
          : null,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> versMap() => {
    'post_id': postId,
    'auteur_id': auteurId,
    'auteur_nom': auteurNom,
    'auteur_photo': auteurPhoto,
    'contenu': contenu,
    'reply_to': replyTo,
  };

  CommentairePostModel copyWith({
    String? replyAuteurNom,
    String? contenu,
    String? replyContenu,
    DateTime? modifieLe,
    int? likesCount,
  }) => CommentairePostModel(
    id: id,
    postId: postId,
    auteurId: auteurId,
    auteurNom: auteurNom,
    auteurPhoto: auteurPhoto,
    contenu: contenu ?? this.contenu,
    replyTo: replyTo,
    replyAuteurNom: replyAuteurNom ?? this.replyAuteurNom,
    replyContenu: replyContenu ?? this.replyContenu,
    likesCount: likesCount ?? this.likesCount,
    modifieLe: modifieLe ?? this.modifieLe,
    createdAt: createdAt,
  );

  // Heure courte : "14:32"
  String get heureCourte {
    final h = createdAt.hour.toString().padLeft(2, '0');
    final m = createdAt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  // Date relative
  String get dateRelative {
    final diff = DateTime.now().difference(createdAt);
    if (diff.inSeconds < 60) return 'À l\'instant';
    if (diff.inMinutes < 60) return 'Il y a ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'Il y a ${diff.inHours}h';
    if (diff.inDays < 7) return 'Il y a ${diff.inDays}j';
    return heureCourte;
  }

  bool get aReply => replyTo != null;
  bool get estModifie => modifieLe != null;
}
