// lib/data/services/notification_service.dart
import 'dart:io';
import 'dart:ui';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:kademi_app/core/navigation/navigation_state.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// ─── Handler background — fonction top-level obligatoire ─────
@pragma('vm:entry-point')
Future<void> _handlerBackground(RemoteMessage message) async {
  debugPrint('📬 [Background] ${message.notification?.title}');
}

// ═══════════════════════════════════════════════════════════════
// NotificationService — Singleton
// ═══════════════════════════════════════════════════════════════
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotif =
      FlutterLocalNotificationsPlugin();
  final SupabaseClient _supabase = Supabase.instance.client;

  // ── Canaux Android ───────────────────────────────────────
  // Canal messages — son + vibration forte
  static const AndroidNotificationChannel _canalMessages =
      AndroidNotificationChannel(
        'kademi_messages',
        'Messages Kademi',
        description: 'Notifications de nouveaux messages',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
      );

  // Canal documents/annonces — discret
  static const AndroidNotificationChannel _canalDocuments =
      AndroidNotificationChannel(
        'kademi_documents',
        'Documents & Annonces Kademi',
        description: 'Notifications de nouveaux documents et annonces',
        importance: Importance.defaultImportance,
        playSound: true,
        enableVibration: false,
      );

  // ── INITIALISATION PRINCIPALE ────────────────────────────
  Future<void> initialiser() async {
    // ← Sur Web : FCM limité, local notifications non supporté
    if (kIsWeb) {
      debugPrint('📱 Web — notifications limitées');
      await _demanderPermissions();
      await _synchroniserTokenWeb();
      return;
    }

    FirebaseMessaging.onBackgroundMessage(_handlerBackground);

    await _initialiserCanauxAndroid();
    await _initialiserNotificationsLocales();
    await _demanderPermissions();

    _ecouterForeground();
    _ecouterBackground();
    await _ecouterTerminated();
  }

  // Token Web (différent du token mobile)
  Future<void> _synchroniserTokenWeb() async {
    try {
      // Sur Web, FCM utilise VAPID key
      final token = await _fcm.getToken(
        vapidKey: 'VOTRE_VAPID_KEY', // ← depuis Firebase Console
      );
      debugPrint('🌐 Web FCM Token : $token');
    } catch (e) {
      debugPrint('Token Web non disponible : $e');
    }
  }

  // ── CANAUX ANDROID ───────────────────────────────────────
  Future<void> _initialiserCanauxAndroid() async {
    final plugin = _localNotif
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    await plugin?.createNotificationChannel(_canalMessages);
    await plugin?.createNotificationChannel(_canalDocuments);
  }

  // ── NOTIFICATIONS LOCALES ────────────────────────────────────
  Future<void> _initialiserNotificationsLocales() async {
    const initAndroid = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initIos = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    await _localNotif.initialize(
      settings: const InitializationSettings(
        android: initAndroid,
        iOS: initIos,
      ),
      onDidReceiveNotificationResponse: (details) {
        _traiterPayload(details.payload);
      },
    );

    await _fcm.setForegroundNotificationPresentationOptions(
      alert: false,
      badge: true,
      sound: false,
    );
  }

  // ── PERMISSIONS ──────────────────────────────────────────
  Future<void> _demanderPermissions() async {
    final settings = await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );
    debugPrint('🔔 Permission notifications : ${settings.authorizationStatus}');

    // Si l'utilisateur est déjà connecté au démarrage (session persistante)
    final user = _supabase.auth.currentUser;
    if (user != null &&
        settings.authorizationStatus == AuthorizationStatus.authorized) {
      // On appelle ta méthode propre !
      await synchroniserToken(user.id);
    }
  }

  // ════════════════════════════════════════════════════════
  // FOREGROUND — logique intelligente chat
  // ════════════════════════════════════════════════════════
  void _ecouterForeground() {
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      debugPrint('📬 [Foreground] ${message.notification?.title}');

      final type = message.data['type'] as String? ?? '';
      final convId = message.data['conversation_id'] as String?;

      if (type == 'message' && convId != null) {
        // ← Logique spécifique au chat
        _gererNotificationMessage(message, convId);
      } else {
        // Document, annonce, follow → toujours afficher
        _afficherNotificationLocale(message, canal: _canalDocuments);
      }
    });
  }

  /// Décide d'afficher ou non selon la conversation ouverte
  void _gererNotificationMessage(RemoteMessage message, String convId) {
    // Cas B — utilisateur déjà dans cette conversation
    // → PAS de notification, le Realtime affiche le message
    if (NavigationState.instance.estDansConversation(convId)) {
      debugPrint('🔕 Conversation ouverte — notification supprimée');
      return;
    }

    // Cas A — utilisateur ailleurs dans l'app
    // → Notification locale discrète
    debugPrint('🔔 Autre écran — notification affichée');
    _afficherNotificationLocale(message, canal: _canalMessages);
  }

  // ── BACKGROUND ───────────────────────────────────────────
  void _ecouterBackground() {
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      debugPrint('📬 [Background tapé] ${message.notification?.title}');
      _traiterPayload(message.data['route']);
    });
  }

  // ── TERMINATED ───────────────────────────────────────────
  Future<void> _ecouterTerminated() async {
    final message = await _fcm.getInitialMessage();
    if (message != null) {
      debugPrint('📬 [Terminated tapé] ${message.notification?.title}');
      await Future.delayed(const Duration(milliseconds: 500));
      _traiterPayload(message.data['route']);
    }
  }

  // ── AFFICHER UNE NOTIFICATION LOCALE ────────────────────────
  Future<void> _afficherNotificationLocale(
    RemoteMessage message, {
    required AndroidNotificationChannel canal,
  }) async {
    final notif = message.notification;
    if (notif == null) return;

    final convId = message.data['conversation_id'] as String?;
    final expediteurNom = message.data['expediteur_nom'] as String? ?? '';

    await _localNotif.show(
      id: convId?.hashCode ?? message.hashCode,
      title: notif.title,
      body: notif.body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          canal.id,
          canal.name,
          channelDescription: canal.description,
          importance: canal.importance,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
          color: const Color(0xFF012169),
          groupKey: convId != null ? 'conv_$convId' : null,
          styleInformation: BigTextStyleInformation(
            notif.body ?? '',
            contentTitle: notif.title,
            summaryText: expediteurNom,
          ),
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: message.data['route'],
    );
  }

  // ── SYNCHRONISER LE TOKEN FCM ────────────────────────────
  Future<void> synchroniserToken(String userId) async {
    try {
      final token = await _fcm.getToken();
      if (token == null) {
        debugPrint('⚠️ FCM Token non disponible');
        return;
      }

      final appareilId = await _obtenirAppareilId();
      final plateforme = _obtenirPlateforme();

      await _supabase.from('user_tokens').upsert({
        'user_id': userId,
        'fcm_token': token,
        'plateforme': plateforme,
        'appareil_id': appareilId,
        'actif': true,
        'updated_at': DateTime.now().toIso8601String(),
      }, onConflict: 'appareil_id');

      debugPrint('✅ Token synchronisé pour $userId');

      _fcm.onTokenRefresh.listen((nouveauToken) async {
        final appareilId = await _obtenirAppareilId();
        await _supabase.from('user_tokens').upsert({
          'user_id': userId,
          'fcm_token': nouveauToken,
          'plateforme': _obtenirPlateforme(),
          'appareil_id': appareilId,
          'actif': true,
          'updated_at': DateTime.now().toIso8601String(),
        }, onConflict: 'appareil_id');
      });
    } catch (e) {
      debugPrint('Erreur synchronisation token : $e');
    }
  }

  // ── DÉSACTIVER (logout) ──────────────────────────────────
  Future<void> desactiverToken() async {
    try {
      final appareilId = await _obtenirAppareilId();
      await _supabase
          .from('user_tokens')
          .update({'actif': false})
          .eq('appareil_id', appareilId);
      debugPrint('🔕 Token désactivé');
    } catch (e) {
      debugPrint('Erreur désactivation token : $e');
    }
  }

  // ── HELPERS ──────────────────────────────────────────────
  Future<String> _obtenirAppareilId() async {
    final info = DeviceInfoPlugin();
    if (!kIsWeb && Platform.isAndroid) {
      final android = await info.androidInfo;
      return android.id;
    } else if (!kIsWeb && Platform.isIOS) {
      final ios = await info.iosInfo;
      return ios.identifierForVendor ?? 'ios_inconnu';
    }
    return 'web_${DateTime.now().millisecondsSinceEpoch}';
  }

  String _obtenirPlateforme() {
    if (kIsWeb) return 'web';
    if (Platform.isAndroid) return 'android';
    if (Platform.isIOS) return 'ios';
    return 'android';
  }

  void _traiterPayload(String? route) {
    if (route == null) return;
    debugPrint('🧭 Navigation vers : $route');
    // TODO : brancher GoRouter
  }
}
