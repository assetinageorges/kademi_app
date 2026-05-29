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
  final int telechargements;
  final DateTime createdAt;

  // Chemin local si le fichier a été téléchargé sur l'appareil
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
    required this.createdAt,
    this.cheminLocal,
  });

  factory DocumentModel.depuisMap(Map<String, dynamic> map) {
    return DocumentModel(
      id: map['id'] ?? '',
      auteurId: map['auteur_id'] ?? '',
      auteurNom: map['auteur_nom'] ?? '',
      titre: map['titre'] ?? '',
      fichierUrl: map['fichier_url'] ?? '',
      typeFichier: _parseType(map['type_fichier'] ?? ''),
      tailleOctets: map['taille_octets'],
      targetPath: map['target_path'],
      telechargements: map['telechargements'] ?? 0,
      createdAt: DateTime.parse(map['created_at']),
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
      'telechargements': telechargements,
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

  bool get estTelecherge => cheminLocal != null;
}