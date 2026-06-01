// lib/data/modeles/conversation_model.dart

class ConversationModel {
  final String id;
  final String? nom;
  final String type; // 'direct' | 'groupe' | 'classe'
  final String? photoUrl;
  final String? creePar;
  final String? dernierMessage;
  final DateTime derniereActivite;
  final DateTime createdAt;

  // Chargés séparément
  List<MembreModel> membres;
  int nonLus;

  ConversationModel({
    required this.id,
    this.nom,
    required this.type,
    this.photoUrl,
    this.creePar,
    this.dernierMessage,
    required this.derniereActivite,
    required this.createdAt,
    this.membres = const [],
    this.nonLus = 0,
  });

  factory ConversationModel.depuisMap(Map<String, dynamic> map) {
    return ConversationModel(
      id: map['id'] ?? '',
      nom: map['nom'],
      type: map['type'] ?? 'direct',
      photoUrl: map['photo_url'],
      creePar: map['cree_par'],
      dernierMessage: map['dernier_message'],
      derniereActivite: map['derniere_activite'] != null
          ? DateTime.parse(map['derniere_activite'])
          : DateTime.now(),
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'])
          : DateTime.now(),
    );
  }

  // Nom affiché selon le type et les membres
  String nomAffiche(String monId) {
    if (type == 'groupe' || type == 'classe') return nom ?? 'Groupe';
    // Pour 'direct' : nom de l'autre membre
    final autre = membres.firstWhere(
      (m) => m.userId != monId,
      orElse: () => membres.isNotEmpty
          ? membres.first
          : MembreModel(
              conversationId: id,
              userId: '',
              userNom: 'Inconnu',
            ),
    );
    return autre.userNom;
  }

  // Initiales pour l'avatar
  String initiales(String monId) {
    final n = nomAffiche(monId);
    if (n.isEmpty) return '?';
    final parts = n.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return n.substring(0, n.length >= 2 ? 2 : 1).toUpperCase();
  }

  bool get estDirect => type == 'direct';
  bool get estGroupe => type == 'groupe' || type == 'classe';
  bool get estClasse => type == 'classe';
}

class MembreModel {
  final String conversationId;
  final String userId;
  final String userNom;
  final String? userPhoto;
  final String role;
  final DateTime? joinedAt;

  MembreModel({
    required this.conversationId,
    required this.userId,
    required this.userNom,
    this.userPhoto,
    this.role = 'membre',
    this.joinedAt,
  });

  factory MembreModel.depuisMap(Map<String, dynamic> map) {
    return MembreModel(
      conversationId: map['conversation_id'] ?? '',
      userId: map['user_id'] ?? '',
      userNom: map['user_nom'] ?? '',
      userPhoto: map['user_photo'],
      role: map['role'] ?? 'membre',
      joinedAt: map['joined_at'] != null
          ? DateTime.parse(map['joined_at'])
          : null,
    );
  }

  bool get estAdmin => role == 'admin';
}