enum UserRole { student, delegate, admin }

class UserModel {
  final String uid;           // l'ID unique de Firebase Auth
  final String name;
  final String email;
  final String? photoUrl;
  final String campus;        // ex: "Lomé", "Kara"
  final String filiere;       // ex: "Génie Civil", "Médecine"
  final String niveau;        // ex: "Licence 1", "Master 2"
  final UserRole role;        // Le fameux rôle !
  final List<String> groups;  // Les IDs des groupes de chat auxquels il appartient

  UserModel({
    required this.uid,
    required this.name,
    required this.email,
    this.photoUrl,
    required this.campus,
    required this.filiere,
    required this.niveau,
    this.role = UserRole.student, // Par défaut, tout le monde est étudiant
    this.groups = const [],
  });

  // --- TRANSFORMATION : Firebase (JSON) -> Objet Dart ---
  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: map['uid'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      photoUrl: map['photoUrl'],
      campus: map['campus'] ?? '',
      filiere: map['filiere'] ?? '',
      niveau: map['niveau'] ?? '',
      role: _parseRole(map['role']),
      groups: List<String>.from(map['groups'] ?? []),
    );
  }

  // --- TRANSFORMATION : Objet Dart -> Firebase (JSON) ---
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'photoUrl': photoUrl,
      'campus': campus,
      'filiere': filiere,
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