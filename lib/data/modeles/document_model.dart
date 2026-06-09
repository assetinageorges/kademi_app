// lib/data/modeles/document_model.dart

enum TypeFichier { pdf, image, docx, autre }

class DocumentModel {
  final String id;
  final String auteurId;
  final String auteurNom;
  final String titre;
  final String fichierUrl;
  final TypeFichier typeFichier;
  final int? tailleOctets;
  final String? targetPath;
  final bool epingle;
  final int telechargements;
  final int commentairesCount;
  final DateTime createdAt;

  // Chemin local si le fichier a été téléchargé sur l'appareil (laissé modifiable pour le cache)
  String? cheminLocal;

  DocumentModel({
    required this.id,
    required this.auteurId,
    required this.auteurNom,
    required this.titre,
    required this.fichierUrl,
    required this.typeFichier,
    this.tailleOctets,
    this.targetPath,
    this.telechargements = 0,
    this.commentairesCount = 0,
    required this.createdAt,
    this.cheminLocal,
    this.epingle = false,
  });

  // 🚀 AJOUT DE COPYWITH : Idéal pour mettre à jour le titre (final) depuis le Provider
  DocumentModel copyWith({
    String? id,
    String? auteurId,
    String? auteurNom,
    String? titre,
    String? fichierUrl,
    TypeFichier? typeFichier,
    int? tailleOctets,
    String? targetPath,
    int? telechargements,
    int? commentairesCount,
    DateTime? createdAt,
    String? cheminLocal,
    bool? epingle,
  }) {
    return DocumentModel(
      id: id ?? this.id,
      auteurId: auteurId ?? this.auteurId,
      auteurNom: auteurNom ?? this.auteurNom,
      titre: titre ?? this.titre,
      fichierUrl: fichierUrl ?? this.fichierUrl,
      typeFichier: typeFichier ?? this.typeFichier,
      tailleOctets: tailleOctets ?? this.tailleOctets,
      targetPath: targetPath ?? this.targetPath,
      telechargements: telechargements ?? this.telechargements,
      commentairesCount: commentairesCount ?? this.commentairesCount,
      createdAt: createdAt ?? this.createdAt,
      cheminLocal: cheminLocal ?? this.cheminLocal,
      epingle: epingle ?? this.epingle,
    );
  }

  factory DocumentModel.depuisMap(Map<String, dynamic> map) {
    return DocumentModel(
      id: map['id']?.toString() ?? '',
      auteurId: map['auteur_id'] ?? '',
      auteurNom: map['auteur_nom'] ?? '',
      titre: map['titre'] ?? '',
      fichierUrl: map['fichier_url'] ?? '',
      typeFichier: _parseType(map['type_fichier'] ?? ''),
      tailleOctets: map['taille_octets'],
      targetPath: map['target_path'],
      epingle: map['epingle'] ?? false,
      telechargements: map['telechargements'] ?? 0,
      commentairesCount: map['commentaires_count'] ?? 0,
      createdAt: map['created_at'] != null 
          ? DateTime.parse(map['created_at']) 
          : DateTime.now(),
    );
  }

  Map<String, dynamic> versMap() {
    return {
      'auteur_id': auteurId,
      'auteur_nom': auteurNom,
      'titre': titre,
      'fichier_url': fichierUrl,
      'type_fichier': typeFichier.name,
      'taille_octets': tailleOctets,
      'target_path': targetPath,
      'epingle': epingle,
      'telechargements': telechargements,
      'commentaires_count': commentairesCount,
      'created_at': createdAt.toIso8601String(),
    };
  }

  static TypeFichier _parseType(String type) {
    switch (type.toLowerCase()) {
      case 'pdf':
        return TypeFichier.pdf;
      case 'jpg':
      case 'jpeg':
      case 'png':
      case 'image':
        return TypeFichier.image;
      case 'doc':
      case 'docx':
        return TypeFichier.docx;
      default:
        return TypeFichier.autre;
    }
  }

  // Taille lisible : "1.2 Mo", "450 Ko"
  String get tailleListable {
    if (tailleOctets == null) return '';
    if (tailleOctets! >= 1024 * 1024) {
      return '${(tailleOctets! / (1024 * 1024)).toStringAsFixed(1)} Mo';
    }
    return '${(tailleOctets! / 1024).toStringAsFixed(0)} Ko';
  }

  bool get estTelecharge => cheminLocal != null;
}