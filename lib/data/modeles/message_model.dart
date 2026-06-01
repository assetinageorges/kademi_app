// lib/data/modeles/message_model.dart

class MessageModel {
  final String id;
  final String conversationId;
  final String? expediteurId;
  final String expediteurNom;
  final String? expediteurPhoto;
  final String? contenu;
  final String type; // 'texte' | 'image' | 'document'
  final String? imageUrl;
  final String? replyTo;     // id du message auquel on répond
  final String? replyContenu; // contenu du message cité (chargé côté client)
  final List<String> luPar;
  final DateTime createdAt;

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
    this.luPar = const [],
    required this.createdAt,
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
      luPar: map['lu_par'] != null
          ? List<String>.from(map['lu_par'])
          : [],
      createdAt: DateTime.parse(map['created_at']),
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
      'lu_par': luPar,
    };
  }

  bool estLuPar(String userId) => luPar.contains(userId);
  bool get estImage => type == 'image';
  bool get estTexte => type == 'texte';
  bool get aReply => replyTo != null;

  // Heure courte : "14:32"
  String get heureCourte {
    final h = createdAt.hour.toString().padLeft(2, '0');
    final m = createdAt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  // Même jour qu'un autre message
  bool memJourQue(MessageModel autre) {
    return createdAt.year == autre.createdAt.year &&
        createdAt.month == autre.createdAt.month &&
        createdAt.day == autre.createdAt.day;
  }
}