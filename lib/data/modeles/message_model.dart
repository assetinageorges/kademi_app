// lib/data/modeles/message_model.dart

class MessageModel {
  final String id;
  final String conversationId;
  final String? expediteurId;
  final String expediteurNom;
  final String? expediteurPhoto;
  final String? contenu;
  final String type;
  final String? imageUrl;
  final String? replyTo;
  final String? replyContenu;
  final DateTime createdAt;

  // Chargé séparément après requête JOIN ou RPC
  int lecturesCount;
  bool luParMoi; // true si auth.uid() a une entrée dans message_lectures

  MessageModel({
    required this.id,
    required this.conversationId,
    this.expediteurId,
    required this.expediteurNom,
    this.expediteurPhoto,
    this.contenu,
    this.type = 'texte',
    this.imageUrl,
    this.replyTo,
    this.replyContenu,
    required this.createdAt,
    this.lecturesCount = 0,
    this.luParMoi = false,
  });

  factory MessageModel.depuisMap(Map<String, dynamic> map) {
    return MessageModel(
      id: map['id'] ?? '',
      conversationId: map['conversation_id'] ?? '',
      expediteurId: map['expediteur_id'],
      expediteurNom: map['expediteur_nom'] ?? '',
      expediteurPhoto: map['expediteur_photo'],
      contenu: map['contenu'],
      type: map['type'] ?? 'texte',
      imageUrl: map['image_url'],
      replyTo: map['reply_to'],
      createdAt: DateTime.parse(map['created_at']),
      // Chargés via JOIN si disponibles
      lecturesCount: map['lectures_count'] ?? 0,
      luParMoi: map['lu_par_moi'] ?? false,
    );
  }

  Map<String, dynamic> versMap() {
    return {
      'conversation_id': conversationId,
      'expediteur_id': expediteurId,
      'expediteur_nom': expediteurNom,
      'expediteur_photo': expediteurPhoto,
      'contenu': contenu,
      'type': type,
      'image_url': imageUrl,
      'reply_to': replyTo,
      // lu_par supprimé — géré par message_lectures
    };
  }

  MessageModel copyWith({int? lecturesCount, bool? luParMoi}) {
    return MessageModel(
      id: id,
      conversationId: conversationId,
      expediteurId: expediteurId,
      expediteurNom: expediteurNom,
      expediteurPhoto: expediteurPhoto,
      contenu: contenu,
      type: type,
      imageUrl: imageUrl,
      replyTo: replyTo,
      replyContenu: replyContenu,
      createdAt: createdAt,
      lecturesCount: lecturesCount ?? this.lecturesCount,
      luParMoi: luParMoi ?? this.luParMoi,
    );
  }

  

  // ← Lu par au moins 1 autre personne
  bool get estLu => lecturesCount > 0;
  bool get estImage => type == 'image';
  bool get estTexte => type == 'texte';
  bool get aReply => replyTo != null;

  String get heureCourte {
    final h = createdAt.hour.toString().padLeft(2, '0');
    final m = createdAt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  bool memJourQue(MessageModel autre) {
    return createdAt.year == autre.createdAt.year &&
        createdAt.month == autre.createdAt.month &&
        createdAt.day == autre.createdAt.day;
  }
}
