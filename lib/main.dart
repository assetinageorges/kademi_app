import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:json_theme/json_theme.dart';
import 'package:kademi_app/views/authenfication/login_screen.dart';
import 'package:kademi_app/views/home/home_screen.dart';
import 'package:kademi_app/views/onboarding/welcome.dart';
import 'firebase_options.dart';
import 'package:provider/provider.dart';
import 'data/providers/auth_provider.dart';
import 'views/onboarding/ecran_de_bienvenu.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  final themeStr = await rootBundle.loadString('assets/appainter_theme.json');
  final themeJson = jsonDecode(themeStr);
  
  final decoder = ThemeDecoder(); 
  final theme = decoder.decodeThemeData(themeJson)!;

 runApp(
  MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => AuthProvider()),
      // On ajoutera plus tard le CampusProvider et le ChatProvider ici !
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
      initialRoute: "/",
      routes: {
        "/":(context)=> const EcranDeBienvenu(),
        "/welcome":(context)=> const WelcomeScreen(),
        "/login":(context)=> const LoginScreen(),
        "/home":(context)=> const HomeScreen(),
      },
      theme: theme,
      // home: const Scaffold(
      //   body: Center(child: Text("🚀 Kademi : Firebase & Design OK !")),
      // ),
    );
  }
}