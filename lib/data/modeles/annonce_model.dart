// data/modeles/annonce_model.dart

enum TypeAnnonce { urgent, document, rappel }

class AnnonceModel {
  final String id;
  final String delegueId;
  final String delegueNom;
  final String titre;
  final String contenu;
  final TypeAnnonce type;
  final String? pieceJointeUrl;
  final int? vusCount;
  final String? targetPath; // ex: "L2_DROIT_LOME"
  final DateTime createdAt;

  AnnonceModel({
    required this.id,
    required this.delegueId,
    required this.delegueNom,
    required this.titre,
    required this.contenu,
    required this.type,
    this.pieceJointeUrl,
    this.vusCount,
    this.targetPath,
    required this.createdAt,
  });

  factory AnnonceModel.depuisMap(Map<String, dynamic> map) {
    return AnnonceModel(
      id: map['id'] ?? '',
      delegueId: map['delegue_id'] ?? '',
      delegueNom: map['delegue_nom'] ?? '',
      titre: map['titre'] ?? '',
      contenu: map['contenu'] ?? '',
      type: TypeAnnonce.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => TypeAnnonce.rappel,
      ),
      pieceJointeUrl: map['piece_jointe_url'],
      vusCount: map['vus_count'],
      targetPath: map['target_path'],
      createdAt: DateTime.parse(map['created_at']),
    );
  }

  Map<String, dynamic> versMap() {
    return {
      'delegue_id': delegueId,
      'delegue_nom': delegueNom,
      'titre': titre,
      'contenu': contenu,
      'type': type.name,
      'piece_jointe_url': pieceJointeUrl,
      'vus_count': vusCount ?? 0,
      'target_path': targetPath,
    };
  }
}
