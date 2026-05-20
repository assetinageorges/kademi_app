// user_model.dart

enum RoleUtilisateur { etudiant, delegue, association, admin }

class UserModel {
  final String id;           // ID Supabase Auth
  final String name;
  final String email;
  final String? photoUrl;
  final String university;
  final String domaine;
  final String departement;
  final String? niveau;
  final RoleUtilisateur role;
  final List<String> groups;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.photoUrl,
    required this.university,
    required this.domaine,
    required this.departement,
    this.niveau,
    this.role = RoleUtilisateur.etudiant,
    this.groups = const [],
  });

  UserModel copyWith({
    String? id,
    String? name,
    String? email,
    String? niveau,
    String? photoUrl,
    String? university,
    String? domaine,
    String? departement,
    RoleUtilisateur? role,
    List<String>? groups,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      niveau: niveau ?? this.niveau,
      photoUrl: photoUrl ?? this.photoUrl,
      university: university ?? this.university,
      domaine: domaine ?? this.domaine,
      departement: departement ?? this.departement,
      role: role ?? this.role,
      groups: groups ?? this.groups,
    );
  }

  // Supabase (JSON) → Objet Dart
  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      photoUrl: map['photo_url'],              // ✅ snake_case
      university: map['university'] ?? '',
      domaine: map['domaine'] ?? '',
      departement: map['departement'] ?? '',
      niveau: map['niveau'],
      role: RoleUtilisateur.values.firstWhere(
        (e) => e.name == map['role'],
        orElse: () => RoleUtilisateur.etudiant,
      ),
      groups: List<String>.from(map['groups'] ?? []),
    );
  }

  // Objet Dart → Supabase (JSON)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'photo_url': photoUrl,                  // ✅ snake_case
      'university': university,
      'domaine': domaine,
      'departement': departement,
      'niveau': niveau,
      'role': role.name,
      'groups': groups,
    };
  }
}