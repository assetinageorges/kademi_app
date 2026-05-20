// core/utils/validators.dart

class AppValidators {
  AppValidators._(); // Empêche l'instanciation

  // ─────────────────────────────────────────
  // 1. Email
  // ─────────────────────────────────────────
  static String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "L'email est obligatoire";
    }

    // Regex plus robuste : supporte les TLDs longs (.gouv.tg, .edu.tg...)
    final emailRegExp = RegExp(
      r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,}$',
    );

    if (!emailRegExp.hasMatch(value.trim())) {
      return "Veuillez entrer un email valide";
    }

    return null;
  }

  // ─────────────────────────────────────────
  // 2. Mot de passe
  // ─────────────────────────────────────────
  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return "Le mot de passe est obligatoire";
    }
    if (value.length < 8) {
      return "Au moins 8 caractères requis";
    }
    if (!value.contains(RegExp(r'[A-Z]'))) {
      return "Au moins une majuscule requise";
    }
    if (!value.contains(RegExp(r'[0-9]'))) {
      return "Au moins un chiffre requis";
    }
    return null;
  }

  // ─────────────────────────────────────────
  // 3. Confirmation mot de passe
  // ─────────────────────────────────────────
  static String? validateConfirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) {
      return "Veuillez confirmer votre mot de passe";
    }
    if (value != password) {
      return "Les mots de passe ne correspondent pas";
    }
    return null;
  }

  // ─────────────────────────────────────────
  // 4. Nom / Pseudo
  // ─────────────────────────────────────────
  static String? validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "Ce champ est obligatoire";
    }
    if (value.trim().length < 3) {
      return "Le nom est trop court (3 caractères min.)";
    }
    if (value.trim().length > 50) {
      return "Le nom est trop long (50 caractères max.)";
    }
    return null;
  }

  // ─────────────────────────────────────────
  // 5. Message chat (avec limite)
  // ─────────────────────────────────────────
  static String? validateChatMessage(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "Impossible d'envoyer un message vide";
    }
    if (value.trim().length > 500) {
      return "Message trop long (500 caractères max.)";
    }
    return null;
  }

  // ─────────────────────────────────────────
  // 6. Titre d'annonce (délégué)
  // ─────────────────────────────────────────
  static String? validateAnnouncementTitle(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "Le titre est obligatoire";
    }
    if (value.trim().length < 5) {
      return "Titre trop court (5 caractères min.)";
    }
    if (value.trim().length > 100) {
      return "Titre trop long (100 caractères max.)";
    }
    return null;
  }

  // ─────────────────────────────────────────
  // 7. Contenu d'annonce
  // ─────────────────────────────────────────
  static String? validateAnnouncementContent(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "Le contenu est obligatoire";
    }
    if (value.trim().length > 2000) {
      return "Contenu trop long (2000 caractères max.)";
    }
    return null;
  }

  // ─────────────────────────────────────────
  // 8. Titre d'événement (association)
  // ─────────────────────────────────────────
  static String? validateEventTitle(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "Le nom de l'événement est obligatoire";
    }
    if (value.trim().length < 3) {
      return "Nom trop court";
    }
    if (value.trim().length > 80) {
      return "Nom trop long (80 caractères max.)";
    }
    return null;
  }

  // ─────────────────────────────────────────
  // 9. URL réseaux sociaux (asso)
  // ─────────────────────────────────────────
  static String? validateUrl(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null; // Champ optionnel
    }
    final urlRegExp = RegExp(
      r'^https?:\/\/(www\.)?[-a-zA-Z0-9@:%._\+~#=]{1,256}\.[a-zA-Z0-9()]{1,6}\b',
    );
    if (!urlRegExp.hasMatch(value.trim())) {
      return "Lien invalide (ex: https://instagram.com/monasso)";
    }
    return null;
  }
}