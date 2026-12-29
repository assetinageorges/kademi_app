// main.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart'; // ← kIsWeb
import 'package:flutter/services.dart';
import 'package:json_theme/json_theme.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'data/providers/auth_provider.dart';
import 'data/providers/feed_provider.dart';
import 'data/providers/document_provider.dart';
import 'data/providers/campus_provider.dart';
import 'data/providers/message_provider.dart';
import 'data/providers/suivi_provider.dart';
import 'data/providers/commentaire_post_provider.dart';

import 'package:kademi_app/views/authenfication/login_screen.dart';
import 'package:kademi_app/views/authenfication/role_utilisteurScreen.dart';
import 'package:kademi_app/views/home/home_screen.dart';
import 'package:kademi_app/views/onboarding/welcome.dart';
import 'package:kademi_app/data/services/notification_service.dart';
import 'views/onboarding/onboarding.dart';

// Configuration fournie au lancement : jamais en dur dans le code.
// Lancement : flutter run --dart-define-from-file=dart_defines.json
const String _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const String _supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

void _verifierConfiguration() {
  if (_supabaseUrl.isEmpty || _supabaseAnonKey.isEmpty) {
    throw StateError(
      'Configuration manquante : lancez l\'app avec '
      '--dart-define-from-file=dart_defines.json',
    );
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _verifierConfiguration();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await Supabase.initialize(
    url: _supabaseUrl,
    anonKey: _supabaseAnonKey,
  );

  if (!kIsWeb) {
    await NotificationService.instance.initialiser();
  }

  final authProvider = AuthProvider();
  final suiviProvider = SuiviProvider();

  final themeStr = await rootBundle.loadString('assets/appainter_theme.json');
  final themeJson = jsonDecode(themeStr);
  final theme = ThemeDecoder().decodeThemeData(themeJson)!;

  authProvider.injecterSuiviProvider(suiviProvider);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => authProvider),
        ChangeNotifierProvider(create: (_) => FeedProvider()),
        ChangeNotifierProvider(create: (_) => DocumentProvider()),
        ChangeNotifierProvider(create: (_) => CampusProvider()),
        ChangeNotifierProvider(create: (_) => MessageProvider()),
        ChangeNotifierProvider(create: (_) => suiviProvider),
        ChangeNotifierProvider(create: (_) => CommentairePostProvider()),
      ],
      child: KademiApp(theme: theme),
    ),
  );
}

class KademiApp extends StatelessWidget {
  final ThemeData theme;
  const KademiApp({super.key, required this.theme});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kademi',
      debugShowCheckedModeBanner: false,
      theme: theme,
      // Redirection selon l'état de session
      home: const _AuthGate(),
      routes: {
        "/onboarding": (context) => const EcranDeBienvenu(),
        "/welcome": (context) => const WelcomeScreen(),
        "/role": (context) => const RoleUtilisteurscreen(),
        "/login": (context) => const LoginScreen(),
        "/home": (context) => const HomeScreen(),
      },
    );
  }
}

// Redirige selon la session Supabase
class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    final session = Supabase.instance.client.auth.currentSession;

    if (session != null) {
      // Utilisateur déjà connecté → accueil direct
      return const HomeScreen();
    }
    // Pas de session → onboarding
    return const EcranDeBienvenu();
  }
}