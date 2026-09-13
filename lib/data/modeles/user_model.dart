enum RoleUtilisateur { etudiant, delegue, association, admin }

enum StatutEtudiant { simple, annonceur }

class UserModel {
  final String id;
  final String name;
  final String email;
  final String? photoUrl;
  final String? couvertureUrl;
  final String university;
  final String domaine;
  final String departement;
  final String? niveau;
  final RoleUtilisateur role;
  final List<String> groups;

  final StatutEtudiant statutEtudiant;
  final bool estPremium;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.photoUrl,
    this.couvertureUrl,
    required this.university,
    required this.domaine,
    required this.departement,
    this.niveau,
    this.role = RoleUtilisateur.etudiant,
    this.groups = const [],
    this.statutEtudiant = StatutEtudiant.simple,
    this.estPremium = false,
  });

  UserModel copyWith({
    String? id,
    String? name,
    String? email,
    String? niveau,
    String? photoUrl,
    String? couvertureUrl,
    String? university,
    String? domaine,
    String? departement,
    RoleUtilisateur? role,
    List<String>? groups,
    StatutEtudiant? statutEtudiant,
    bool? estPremium,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      niveau: niveau ?? this.niveau,
      photoUrl: photoUrl ?? this.photoUrl,
      couvertureUrl: couvertureUrl ?? this.couvertureUrl,
      university: university ?? this.university,
      domaine: domaine ?? this.domaine,
      departement: departement ?? this.departement,
      role: role ?? this.role,
      groups: groups ?? this.groups,
      statutEtudiant: statutEtudiant ?? this.statutEtudiant,
      estPremium: estPremium ?? this.estPremium,
    );
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      photoUrl: map['photo_url'],
      couvertureUrl: map['couverture_url'],
      university: map['university'] ?? '',
      domaine: map['domaine'] ?? '',
      departement: map['departement'] ?? '',
      niveau: map['niveau'],
      role: RoleUtilisateur.values.firstWhere(
        (e) => e.name == map['role'],
        orElse: () => RoleUtilisateur.etudiant,
      ),
      groups: List<String>.from(map['groups'] ?? []),
      statutEtudiant: StatutEtudiant.values.firstWhere(
        (e) => e.name == map['statut_etudiant'],
        orElse: () => StatutEtudiant.simple,
      ),
      estPremium: map['est_premium'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'photo_url': photoUrl,
      'couverture_url': couvertureUrl,
      'university': university,
      'domaine': domaine,
      'departement': departement,
      'niveau': niveau,
      'role': role.name,
      'groups': groups,
      'statut_etudiant': statutEtudiant.name,
      'est_premium': estPremium,
    };
  }

  // ── Getters pratiques ────────────────────────────
  bool get estAnnonceur => statutEtudiant == StatutEtudiant.annonceur;
}