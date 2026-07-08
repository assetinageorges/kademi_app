// lib/data/modeles/suivi_model.dart

//  Un sous-modèle dédié uniquement au profil utilisateur
class ProfilSuiviModel {
  final String id;
  final String nom;
  final String? photoUrl;
  final String? niveau; 
  final String? university;

  const ProfilSuiviModel({
    required this.id,
    required this.nom,
    this.photoUrl,
    this.niveau,
    this.university,
  });

  factory ProfilSuiviModel.depuisMap(Map<String, dynamic> map) {
    return ProfilSuiviModel(
      id: map['id'] as String,
      nom: map['name'] as String,
      photoUrl: map['photo_url'] as String?,
      niveau: map['niveau'] as String?,
      university: map['university'] as String?,
    );
  }
}

// modèle de suivi qui utilise UNE composition
class SuiviModel {
  final String id;
  final String abonneId;
  final String cibleId;
  final String? nomUtilisateur; // Nom de l'utilisateur suivi (optionnel)
  final String? photoUrl; // Photo de l'utilisateur suivi (optionnel)
  final DateTime createdAt;

  // Données du profil joinées selon le contexte
  final ProfilSuiviModel? profilAssocie;

  const SuiviModel({
    required this.id,
    required this.abonneId,
    required this.cibleId,
    required this.nomUtilisateur,
    required this.photoUrl,
    required this.createdAt,
    this.profilAssocie,
  });

  factory SuiviModel.depuisMap(Map<String, dynamic> map) {
    // Extraction du dictionnaire joint (abonne ou cible)
    final profilMap = map['profil_abonne'] as Map<String, dynamic>?
        ?? map['profil_cible'] as Map<String, dynamic>?;

    return SuiviModel(
      id: map['id'] as String,
      abonneId: map['abonne_id'] as String,
      cibleId: map['cible_id'] as String,
      nomUtilisateur: map['nom_utilisateur'] as String?,
      photoUrl: map['photo_url'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      // Si un profil est présent dans la réponse, on le délègue à son propre constructeur
      profilAssocie: profilMap != null ? ProfilSuiviModel.depuisMap(profilMap) : null,
    );
  }
}