// lib/views/auth/login_screen.dart
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/providers/auth_provider.dart';
import 'package:kademi_app/data/services/notification_service.dart';
import 'package:kademi_app/views/home/home_screen.dart';
import 'package:kademi_app/views/authenfication/signIn_screen.dart';
import 'package:kademi_app/views/widgets-reutile/show_error.dart';
import 'package:provider/provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  bool _showPassword = false;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  // ── Bouton connexion ──────────────────────────────────────
  Future<void> _seConnecter(AuthProvider authProvider) async {
    if (emailController.text.isEmpty || passwordController.text.isEmpty) {
      SnackbarUtils.showError(context, 'Veuillez remplir tous les champs');
      return;
    }

    try {
      await authProvider.login(
        emailController.text.trim(),
        passwordController.text.trim(),
      );
      // 🎯Récupération et synchronisation du token après connexion réussie
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null) {
        await NotificationService.instance.synchroniserToken(user.id);
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const HomeScreen()),
          (route) => false, // supprime toutes les routes en dessous
        );
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur : ${e.toString()}'),
          backgroundColor: KademiColors.erreur,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final bool isLargeScreen = MediaQuery.of(context).size.width >= 768;

    Widget formulaire = Column(
      children: [
        Row(
          children: [
            IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(
                Icons.arrow_back,
                color: KademiColors.bleuProfond,
              ),
            ),
          ],
        ),
        const SizedBox(height: 70),
        const Icon(
          Icons.account_circle_outlined,
          size: 70,
          color: KademiColors.bleuCyan,
        ),
        const Text(
          'Connexion',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 35,
            fontWeight: FontWeight.bold,
            color: KademiColors.bleuProfond,
          ),
        ),
        const Text(
          'Connecte-toi pour continuer.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 18,
            fontWeight: FontWeight.w100,
            color: KademiColors.bleuMoyen,
          ),
        ),
        const SizedBox(height: 40),

        // Champ email
        _buildLoginTextField(
          controller: emailController,
          icon: Icons.email_outlined,
          hint: 'Saisis ton Email',
        ),
        const SizedBox(height: 20),

        // Champ mot de passe
        TextField(
          controller: passwordController,
          obscureText: !_showPassword,
          style: const TextStyle(fontSize: 16, color: KademiColors.bleuProfond),
          decoration: InputDecoration(
            prefixIcon: Icon(
              Icons.lock_outline_rounded,
              color: KademiColors.bleuProfond.withOpacity(0.5),
            ),
            suffixIcon: IconButton(
              icon: Icon(
                _showPassword ? Icons.visibility_off : Icons.visibility,
                color: KademiColors.bleuMoyen,
              ),
              onPressed: () => setState(() => _showPassword = !_showPassword),
            ),
            hintText: 'Mot de passe',
            hintStyle: TextStyle(
              color: KademiColors.bleuProfond.withOpacity(0.4),
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 25,
              vertical: 22,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(
                color: KademiColors.bleuProfond.withOpacity(0.1),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(
                color: KademiColors.bleuCyan,
                width: 2,
              ),
            ),
          ),
        ),

        TextButton(
          onPressed: () {},
          child: const Text(
            'Mot de passe oublié ?',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              color: KademiColors.bleuCyan,
              fontWeight: FontWeight.w100,
            ),
            textAlign: TextAlign.right,
          ),
        ),
        const SizedBox(height: 60),

        // ── Bouton connexion ────────────────────────────
        SizedBox(
          width: double.infinity,
          height: 55,
          child: ElevatedButton(
            // Désactivé pendant le chargement
            onPressed: authProvider.isLoading
                ? null
                : () => _seConnecter(authProvider),
            child: authProvider.isLoading
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      color: KademiColors.bleuMoyen,
                      strokeWidth: 2,
                    ),
                  )
                : const Text(
                    'Se connecter',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 10),

        // Lien inscription
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'Pas encore de compte ? ',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                fontWeight: FontWeight.w100,
                color: KademiColors.bleuMoyen,
              ),
            ),
            GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SigninScreen()),
              ),
              child: const Text(
                'S\'inscrire',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  color: KademiColors.bleuCyan,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ],
    );

    return Scaffold(
      backgroundColor: KademiColors.bleuClair,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (isLargeScreen) {
              return SingleChildScrollView(
                child: SizedBox(
                  width: 480,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 40),
                    child: formulaire,
                  ),
                ),
              );
            }
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 30),
                    child: formulaire,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

Widget _buildLoginTextField({
  required TextEditingController controller,
  required IconData icon,
  required String hint,
  bool isPassword = false,
}) {
  return TextField(
    controller: controller,
    obscureText: isPassword,
    style: const TextStyle(fontSize: 16, color: KademiColors.bleuProfond),
    decoration: InputDecoration(
      prefixIcon: Icon(icon, color: KademiColors.bleuProfond.withOpacity(0.5)),
      hintText: hint,
      hintStyle: TextStyle(color: KademiColors.bleuProfond.withOpacity(0.4)),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 25, vertical: 22),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(
          color: KademiColors.bleuProfond.withOpacity(0.1),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: KademiColors.bleuCyan, width: 2),
      ),
    ),
  );
}
