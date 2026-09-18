// lib/data/modeles/conversation_model.dart

class ConversationModel {
  final String id;
  final String? nom;
  final String type;
  final String? photoUrl;
  final String? creePar;
  final String? dernierMessage;
  final String? dernierExpediteurId;
  final DateTime derniereActivite;
  final DateTime createdAt;

  final String? description;
  final int membresCount;
  final int? limiteMembres;                    // ← nouveau
  final String statutValidation;                // ← nouveau, défaut 'auto'
  List<String?> membresApercu;
  String? autreUtilisateurRole;

  List<MembreModel> membres;
  int nonLus;
  bool dernierMessageLu;

  ConversationModel({
    required this.id,
    this.nom,
    required this.type,
    this.photoUrl,
    this.creePar,
    this.dernierMessage,
    this.dernierExpediteurId,
    required this.derniereActivite,
    required this.createdAt,
    this.description,
    this.membresCount = 0,
    this.limiteMembres,                          // ← nouveau
    this.statutValidation = 'auto',               // ← nouveau
    this.membresApercu = const [],
    this.autreUtilisateurRole,
    this.membres = const [],
    this.nonLus = 0,
    this.dernierMessageLu = false,
  });

  factory ConversationModel.depuisMap(Map<String, dynamic> map) {
    return ConversationModel(
      id: map['id'] ?? '',
      nom: map['nom'],
      type: map['type'] ?? 'direct',
      photoUrl: map['photo_url'],
      creePar: map['cree_par'],
      dernierMessage: map['dernier_message'],
      dernierExpediteurId: map['dernier_expediteur_id'],
      derniereActivite: map['derniere_activite'] != null
          ? DateTime.parse(map['derniere_activite'])
          : DateTime.now(),
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'])
          : DateTime.now(),
      description: map['description'],
      membresCount: map['membres_count'] ?? 0,
      limiteMembres: map['limite_membres'],        // ← nouveau
      statutValidation: map['statut_validation'] ?? 'auto', // ← nouveau
      membresApercu: map['membres_apercu'] is List
          ? (map['membres_apercu'] as List).cast<String?>()
          : const [],
      autreUtilisateurRole: map['autre_role'],      // ⚠️ corrigé — voir note ci-dessous
    );
  }

  String nomAffiche(String monId) {
    // ⚠️ 'classe' retiré — les canaux de classe officielle n'existent plus dans Messages
    if (estGroupe || estAssociation || estCommunautaire || estPartenaire) {
      return nom ?? 'Groupe';
    }
    final autre = membres.firstWhere(
      (m) => m.userId != monId,
      orElse: () => membres.isNotEmpty
          ? membres.first
          : MembreModel(conversationId: id, userId: '', userNom: 'Inconnu'),
    );
    return autre.userNom;
  }

  String initiales(String monId) {
    final n = nomAffiche(monId);
    if (n.isEmpty) return '?';
    final parts = n.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return n.substring(0, n.length >= 2 ? 2 : 1).toUpperCase();
  }

  // ── Types de canaux (alignés sur la contrainte SQL) ──────
  bool get estDirect => type == 'direct';
  bool get estGroupe => type == 'groupe';           // groupe libre, sans badge
  bool get estAssociation => type == 'association';
  bool get estCommunautaire => type == 'communautaire';
  bool get estPartenaire => type == 'partenaire';

  bool get estCommunaute => estAssociation || estCommunautaire || estPartenaire;

  // Un partenaire n'est affichable que si son badge a été validé par un admin
  bool get estVisible => type != 'partenaire' || statutValidation == 'valide';

  // ⚠️ estClasse retiré — plus de type 'classe' dans conversations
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