// lib/data/services/notification_service.dart
import 'dart:io';
import 'dart:ui';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// ─── Handler background (doit être une fonction top-level) ────
@pragma('vm:entry-point')
Future<void> _handlerBackground(RemoteMessage message) async {
  // Supabase n'est pas disponible ici — on se limite au log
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

  // Canal Android pour les notifications Kademi
  static const AndroidNotificationChannel _canal = AndroidNotificationChannel(
    'kademi_channel',
    'Kademi Notifications',
    description: 'Notifications de l\'application Kademi',
    importance: Importance.high,
    playSound: true,
  );

  // ── INITIALISATION PRINCIPALE ────────────────────────────
  /// À appeler dans main.dart après Firebase.initializeApp()
  Future<void> initialiser() async {
    // 1. Handler background (obligatoirement avant runApp)
    FirebaseMessaging.onBackgroundMessage(_handlerBackground);

    // 2. Initialiser les notifications locales (foreground)
    await _initialiserNotificationsLocales();

    // 3. Demander les permissions
    await _demanderPermissions();

    // 4. Écouter les 3 états
    _ecouterForeground();
    _ecouterBackground();
    _ecouterTerminated();
  }

  // ── PERMISSIONS ──────────────────────────────────────────
  Future<void> _demanderPermissions() async {
    final settings = await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );

    debugPrint(
      '🔔 Permission notifications : ${settings.authorizationStatus}',
    );
  }

  // ── NOTIFICATIONS LOCALES (Foreground) ──────────────────
  Future<void> _initialiserNotificationsLocales() async {
    // Créer le canal Android
    await _localNotif
        .resolvePlatformSpecificImplementation
            <AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_canal);

    // Initialisation Android + iOS
    const initAndroid = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initIos = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    await _localNotif.initialize(
      settings:  const InitializationSettings (android: initAndroid, iOS: initIos),
      onDidReceiveNotificationResponse: (details) {
        // Navigation à implémenter selon le payload
        _traiterPayload(details.payload);
      },
    );

    // iOS : afficher les notifications en foreground
    await _fcm.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );
  }

  // ── FOREGROUND ───────────────────────────────────────────
  void _ecouterForeground() {
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      debugPrint('📬 [Foreground] ${message.notification?.title}');
      _afficherNotificationLocale(message);
    });
  }

  // ── BACKGROUND (app ouverte en arrière-plan) ─────────────
  void _ecouterBackground() {
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      debugPrint('📬 [Background ouvert] ${message.notification?.title}');
      _traiterPayload(message.data['route']);
    });
  }

  // ── TERMINATED (app fermée) ──────────────────────────────
  Future<void> _ecouterTerminated() async {
    final message = await _fcm.getInitialMessage();
    if (message != null) {
      debugPrint('📬 [Terminated ouvert] ${message.notification?.title}');
      _traiterPayload(message.data['route']);
    }
  }

  // ── AFFICHER UNE NOTIFICATION LOCALE ────────────────────
  Future<void> _afficherNotificationLocale(RemoteMessage message) async {
    final notif = message.notification;
    if (notif == null) return;

    await _localNotif.show(
      id: message.hashCode,
      title: notif.title,
      body: notif.body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _canal.id,
          _canal.name,
          channelDescription: _canal.description,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
          // Couleur accent Kademi
          color: const Color(0xFF012169),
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
  /// À appeler après la connexion de l'utilisateur
  Future<void> synchroniserToken(String userId) async {
    try {
      final token = await _fcm.getToken();
      if (token == null) {
        debugPrint('⚠️ FCM Token non disponible');
        return;
      }

      final appareilId = await _obtenirAppareilId();
      final plateforme = _obtenirPlateforme();

      debugPrint('🔑 FCM Token : $token');

      // Upsert — insert ou update si l'appareil existe déjà
      await _supabase.from('user_tokens').upsert(
        {
          'user_id': userId,
          'fcm_token': token,
          'plateforme': plateforme,
          'appareil_id': appareilId,
          'actif': true,
          'updated_at': DateTime.now().toIso8601String(),
        },
        onConflict: 'appareil_id', // clé unique sur l'appareil
      );

      debugPrint('✅ Token synchronisé pour $userId');

      // Écouter le rafraîchissement automatique du token
      _fcm.onTokenRefresh.listen((nouveauToken) {
        synchroniserToken(userId);
      });
    } catch (e) {
      debugPrint('Erreur synchronisation token : $e');
    }
  }

  // ── DÉSACTIVER LE TOKEN (déconnexion) ────────────────────
  /// À appeler lors du logout pour ne plus recevoir de notifs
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
    if (Platform.isAndroid) {
      final android = await info.androidInfo;
      return android.id;
    } else if (Platform.isIOS) {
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
    // TODO : brancher sur le router de l'app
    // GoRouter.of(context).push(route);
  }
}