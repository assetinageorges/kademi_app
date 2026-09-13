enum PorteeMandat { promotion, parcours, faculte, general }

class MandatModel {
  final String id;
  final String utilisateurId;
  final PorteeMandat portee;
  final String? cibleId;
  final String?
  cibleNom; // ex: "L2 Info" — rempli via JOIN, pas stocké tel quel
  final bool estTitulaire;
  final String anneeAcademique;
  final DateTime expireLe;

  const MandatModel({
    required this.id,
    required this.utilisateurId,
    required this.portee,
    this.cibleId,
    this.cibleNom,
    required this.estTitulaire,
    required this.anneeAcademique,
    required this.expireLe,
  });

  /// Factory sécurisé pour instancier le modèle depuis un JSON / résultat Supabase
  factory MandatModel.depuisMap(Map<String, dynamic> map) {
    // Parsing sécurisé de la date d'expiration
    DateTime dateExpiration;
    if (map['expire_le'] is DateTime) {
      dateExpiration = map['expire_le'];
    } else if (map['expire_le'] is String) {
      dateExpiration =
          DateTime.tryParse(map['expire_le']) ??
          (throw FormatException(
            'expire_le invalide dans MandatModel: ${map['expire_le']}',
          ));
    } else {
      throw FormatException('expire_le manquant dans MandatModel');
    }

    return MandatModel(
      id: map['id']?.toString() ?? '',
      utilisateurId: map['utilisateur_id']?.toString() ?? '',
      portee: PorteeMandat.values.firstWhere(
        (e) => e.name == map['portee'],
        orElse: () => PorteeMandat.promotion,
      ),
      cibleId: map['cible_id']?.toString(),
      cibleNom: map['cible_nom']?.toString(),
      estTitulaire: map['est_titulaire'] ?? true,
      anneeAcademique: map['annee_academique']?.toString() ?? '',
      expireLe: dateExpiration,
    );
  }

  /// Convertit le modèle en Map pour les insertions/updates dans Supabase
  Map<String, dynamic> toMap() {
    return {
      if (id.isNotEmpty) 'id': id,
      'utilisateur_id': utilisateurId,
      'portee': portee.name, // Convertit l'enum en String ('promotion', etc.)
      'cible_id': cibleId,
      'est_titulaire': estTitulaire,
      'annee_academique': anneeAcademique,
      'expire_le': expireLe.toIso8601String(),
    };
  }

  /// Permet de créer une copie modifiée de l'objet sans altérer l'original
  MandatModel copyWith({
    String? id,
    String? utilisateurId,
    PorteeMandat? portee,
    String? cibleId,
    String? cibleNom,
    bool? estTitulaire,
    String? anneeAcademique,
    DateTime? expireLe,
  }) {
    return MandatModel(
      id: id ?? this.id,
      utilisateurId: utilisateurId ?? this.utilisateurId,
      portee: portee ?? this.portee,
      cibleId: cibleId ?? this.cibleId,
      cibleNom: cibleNom ?? this.cibleNom,
      estTitulaire: estTitulaire ?? this.estTitulaire,
      anneeAcademique: anneeAcademique ?? this.anneeAcademique,
      expireLe: expireLe ?? this.expireLe,
    );
  }

  /// Libellé d'affichage pour l'interface utilisateur (UI)
  String get libelle {
    final base = estTitulaire ? 'Délégué' : 'Délégué adjoint';
    switch (portee) {
      case PorteeMandat.general:
        return '$base Général';
      case PorteeMandat.faculte:
        return '$base · ${cibleNom ?? 'Faculté'}';
      case PorteeMandat.parcours:
        return '$base · ${cibleNom ?? 'Parcours'}';
      case PorteeMandat.promotion:
        return '$base · ${cibleNom ?? 'Promotion'}';
    }
  }

  /// Vérifie côté client si le mandat a dépassé sa date d'expiration,
  /// utile en filet de sécurité tant que le cron d'expiration
  /// (expirer_mandats_perimes) n'a pas encore tourné côté base.
  bool get estExpire => DateTime.now().isAfter(expireLe);
}
