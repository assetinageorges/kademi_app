// login_screen.dart
import 'package:flutter/material.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/providers/auth_provider.dart';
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
  bool _showPassword = false; // ✅ toggle mot de passe

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final bool isLargeScreen = MediaQuery.of(context).size.width >= 768;

    // ── Contenu du formulaire ──────────────────────────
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
          color: KademiColors.bleuCyan, // bleuCyan → bleuAccent
        ),
        const Text(
          "Connexion",
          style: TextStyle(
            fontFamily: "Poppins",
            fontSize: 35,
            fontWeight: FontWeight.bold,
            color: KademiColors.bleuProfond,
          ),
        ),
        const Text(
          "Connecte-toi pour continuer.",
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: "Poppins",
            fontSize: 18,
            fontWeight: FontWeight.w100,
            color: KademiColors.bleuMoyen,
          ),
        ),
        const SizedBox(height: 40),
        _buildLoginTextField(
          controller: emailController,
          icon: Icons.email_outlined,
          hint: "Saisis ton Email",
        ),
        const SizedBox(height: 20),
        // Champ password avec toggle show/hide
        TextField(
          controller: passwordController,
          obscureText: !_showPassword,
          style: const TextStyle(fontSize: 16, color: KademiColors.bleuProfond),
          decoration: InputDecoration(
            prefixIcon: Icon(Icons.lock_outline_rounded,
                color: KademiColors.bleuProfond.withOpacity(0.5)),
            suffixIcon: IconButton(
              icon: Icon(
                _showPassword ? Icons.visibility_off : Icons.visibility,
                color: KademiColors.bleuMoyen,
              ),
              onPressed: () => setState(() => _showPassword = !_showPassword),
            ),
            hintText: "Mot de passe",
            hintStyle:
                TextStyle(color: KademiColors.bleuProfond.withOpacity(0.4)),
            filled: true,
            fillColor: Colors.white,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 25, vertical: 22),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(
                  color: KademiColors.bleuProfond.withOpacity(0.1)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide:
                  const BorderSide(color: KademiColors.bleuCyan, width: 2),
            ),
          ),
        ),
        SizedBox(
          child: TextButton(
            onPressed: () {
              // Action pour le bouton "Mot de passe oublié"
            },
            child: const Text(
              "Mot de passe oublié ?",
              style: TextStyle(
                fontFamily: "Poppins",
                fontSize: 12,
                color: KademiColors.bleuCyan,
                fontWeight: FontWeight.w100,
              ),
              textAlign: TextAlign.right,
            ),
          ),
        ),
        const SizedBox(height: 60),

        SizedBox(
          width: double.infinity,
          height: 55,
          child: ElevatedButton(
            onPressed: authProvider.isLoading
                ? null
                : () async {
                    if (emailController.text.isEmpty ||
                        passwordController.text.isEmpty) {
                      SnackbarUtils.showError(context, "Veuillez remplir tous les champs");
                      return;
                    }
                    try {
                      await authProvider.login(
                        emailController.text.trim(),
                        passwordController.text.trim(),
                      );
                      if (mounted) {
                        Navigator.pushNamedAndRemoveUntil(
                            context, "/home", (route) => false);
                      }
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text("Erreur : ${e.toString()}"),
                            backgroundColor: KademiColors.erreur,
                          ),
                        );
                      }
                    }
                  },
            child: authProvider.isLoading
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text(
                    "Se connecter",
                    style: TextStyle(
                      fontFamily: "Poppins",
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              "Pas encore de compte ? ",
              style: TextStyle(
                  fontFamily: "Poppins",
                  fontSize: 13,
                  fontWeight: FontWeight.w100,
                  color: KademiColors.bleuMoyen),
            ),
            GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SigninScreen()),
              ),
              child: const Text(
                "S'inscrire",
                style: TextStyle(
                  fontFamily: "Poppins",
                  fontSize: 12,
                  color: KademiColors.bleuCyan, // ✅ couleur depuis palette
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      
      ],
    );

    // ── Responsive ─────────────────────────────────────
    return Scaffold(
      backgroundColor: KademiColors.bleuClair,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (isLargeScreen) {
              // Centré + largeur max 480 sur grand écran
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
      prefixIcon:
          Icon(icon, color: KademiColors.bleuProfond.withOpacity(0.5)),
      hintText: hint,
      hintStyle:
          TextStyle(color: KademiColors.bleuProfond.withOpacity(0.4)),
      filled: true,
      fillColor: Colors.white,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 25, vertical: 22),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide:
            BorderSide(color: KademiColors.bleuProfond.withOpacity(0.1)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide:
            const BorderSide(color: KademiColors.bleuCyan, width: 2),
      ),
    ),
  );
}