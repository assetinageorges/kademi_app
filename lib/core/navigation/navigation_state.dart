// lib/core/navigation/navigation_state.dart

/// Singleton léger qui traque la conversation actuellement ouverte.
/// Mis à jour par ConversationScreen au montage/démontage.
class NavigationState {
  NavigationState._();
  static final NavigationState instance = NavigationState._();

  // ID de la conversation actuellement visible (null si aucune)
  String? _conversationOuverteId;

  String? get conversationOuverteId => _conversationOuverteId;

  void ouvrirConversation(String convId) {
    _conversationOuverteId = convId;
  }

  void fermerConversation() {
    _conversationOuverteId = null;
  }

  /// Vrai si l'utilisateur est dans cette conversation précise
  bool estDansConversation(String convId) {
    return _conversationOuverteId == convId;
  }
}