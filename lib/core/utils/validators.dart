class AppValidators {
  // 1. Validation de l'Email
  static String? validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return "L'email est obligatoire";
    }
    
    // Expression régulière pour un format email standard
    final emailRegExp = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    
    if (!emailRegExp.hasMatch(value)) {
      return "Veuillez entrer un email valide";
    }
    
    // OPTIONNEL : Si tu veux forcer un email académique (ex: .tg ou .edu)
    // if (!value.endsWith('.tg')) {
    //   return "Utilisez votre email étudiant (.tg)";
    // }

    return null; // Tout est OK
  }

  // 2. Validation du Mot de Passe
  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return "Le mot de passe est obligatoire";
    }
    if (value.length < 6) {
      return "Le mot de passe doit faire au moins 6 caractères";
    }
    return null;
  }

  // 3. Validation du Nom / Pseudo
  static String? validateName(String? value) {
    if (value == null || value.isEmpty) {
      return "Ce champ est obligatoire";
    }
    if (value.length < 3) {
      return "Le nom est trop court";
    }
    return null;
  }

  // 4. Spécial Kademi : Validation du Message (Chat Délégué)
  static String? validateChatMessage(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "Impossible d'envoyer un message vide";
    }
    return null;
  }
}