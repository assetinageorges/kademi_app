enum UserRole { student, delegate, admin }

class UserModel {
  final String id; // l'ID unique de Firebase Auth
  final String name;
  final String email;
  final String? photoUrl;
  final String university; // ex: "Lomé", "Kara"
  final String domaine; // ex: "Génie Civil", "Médecine"
  final String departement;
  final String? niveau; // ex: "Licence 1", "Master 2"
  final UserRole role; // Le fameux rôle !
  final List<String>
  groups; // Les IDs des groupes de chat auxquels il appartient

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.photoUrl,
    required this.university,
    required this.domaine,
    required this.departement,
    this.niveau,
    this.role = UserRole.student, // Par défaut, tout le monde est étudiant
    this.groups = const [],
  });

  UserModel copyWith({
    String? id,
    String? name,
    String? email,
    String? niveau,
    String? photoUrl,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      niveau: niveau ?? this.niveau,
      photoUrl: photoUrl ?? this.photoUrl,
      university: this.university,
      domaine: this.domaine,
      departement: this.departement,
    );
  }

  // --- TRANSFORMATION : Firebase (JSON) -> Objet Dart ---
  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      photoUrl: map['photoUrl'],
      university: map['campus'] ?? '',
      domaine: map['domaine'] ?? '',
      departement: map['departement'] ?? '',
      niveau: map['niveau'] ?? '',
      role: _parseRole(map['role']),
      groups: List<String>.from(map['groups'] ?? []),
    );
  }

  // --- TRANSFORMATION : Objet Dart -> Firebase (JSON) ---
  Map<String, dynamic> toMap() {
    return {
      'uid': id,
      'name': name,
      'email': email,
      'photoUrl': photoUrl,
      'campus': university,
      'domaine': domaine,
      'departement': departement,
      'niveau': niveau,
      'role': role.name, // On stocke "student", "delegate", etc.
      'groups': groups,
    };
  }

  // Aide pour convertir le String de la DB en Enum Dart
  static UserRole _parseRole(String? roleStr) {
    return UserRole.values.firstWhere(
      (e) => e.name == roleStr,
      orElse: () => UserRole.student,
    );
  }
}
