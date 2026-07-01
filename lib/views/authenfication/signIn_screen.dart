// signin_screen.dart
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/providers/auth_provider.dart';
import 'package:kademi_app/views/authenfication/login_screen.dart';
import 'package:provider/provider.dart';
import 'package:kademi_app/data/services/notification_service.dart';
import '../../views/home/home_screen.dart';
import '../widgets-reutile/show_error.dart';

class SigninScreen extends StatefulWidget {
  const SigninScreen({super.key});
  @override
  State<SigninScreen> createState() => _SigninScreenState();
}

class _SigninScreenState extends State<SigninScreen> {
  final TextEditingController _nomController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _passwordValController = TextEditingController();

  bool _showPassword = false; // ✅ toggle password
  bool _showPasswordVal = false; // ✅ toggle confirm password

  @override
  void dispose() {
    _nomController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _passwordValController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final bool isLargeScreen = MediaQuery.of(context).size.width >= 768;

    Widget formulaire = Column(
      children: [
        const SizedBox(height: 20),
        Row(
          children: [
            IconButton(
              iconSize: 25,
              onPressed: () => Navigator.pop(context),
              icon: const Icon(
                Icons.arrow_back,
                color: KademiColors.bleuProfond,
              ),
            ),
          ],
        ),
        const SizedBox(height: 35),
        _buildHeader(),
        const SizedBox(height: 40),
        _buildSignInTextField(
          controller: _nomController,
          hintText: "Nom et prénoms",
          icon: Icons.person,
        ),
        const SizedBox(height: 15),
        _buildSignInTextField(
          controller: _emailController,
          hintText: "Email",
          icon: Icons.email,
        ),
        const SizedBox(height: 15),

        // ✅ Password avec toggle
        _buildPasswordField(
          controller: _passwordController,
          hintText: "Mot de passe",
          showPassword: _showPassword,
          onToggle: () => setState(() => _showPassword = !_showPassword),
        ),
        const SizedBox(height: 15),

        // ✅ Confirm password avec toggle
        _buildPasswordField(
          controller: _passwordValController,
          hintText: "Confirmer le mot de passe",
          showPassword: _showPasswordVal,
          onToggle: () => setState(() => _showPasswordVal = !_showPasswordVal),
        ),

        const SizedBox(height: 60),
        SizedBox(
          width: double.infinity,
          height: 55,
          child: ElevatedButton(
            onPressed: authProvider.isLoading
                ? null
                : () async {
                    final name = _nomController.text.trim();
                    final email = _emailController.text.trim();
                    final pass = _passwordController.text.trim();
                    final passConfirm = _passwordValController.text.trim();

                    if (name.isEmpty ||
                        email.isEmpty ||
                        pass.isEmpty ||
                        passConfirm.isEmpty) {
                      SnackbarUtils.showError(
                        context,
                        "Veuillez remplir tous les champs",
                      );
                      return;
                    }
                    if (pass != passConfirm) {
                      //  Une seule vérification (doublon supprimé)
                      SnackbarUtils.showError(
                        context,
                        "Les mots de passe ne correspondent pas",
                      );
                      return;
                    }
                    if (pass.length < 8) {
                      //  8 caractères minimum (cohérent avec validators.dart)
                      SnackbarUtils.showError(
                        context,
                        "Le mot de passe doit faire au moins 8 caractères",
                      );
                      return;
                    }

                    try {
                      // 1. Inscription et connexion de l'utilisateur
                      await context.read<AuthProvider>().registerComplete(
                        name: name,
                        email: email,
                        password: pass,
                      );
                      // 🎯Synchronisation immédiate du token !
                      // Maintenant que registerComplete a réussi, l'utilisateur est connecté.
                      final user = Supabase.instance.client.auth.currentUser;
                      if (user != null) {
                        await NotificationService.instance.synchroniserToken(
                          user.id,
                        );
                      }
                      if (mounted) {
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const HomeScreen(),
                          ),
                          (route) => false,
                        );
                      }
                    } catch (e) {
                      if (mounted)
                        SnackbarUtils.showError(context, e.toString());
                    }
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: KademiColors.bleuProfond,
              padding: const EdgeInsets.symmetric(
                horizontal: 100,
                vertical: 15,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
            ),
            child: authProvider.isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: KademiColors.bleuCyan,
                      strokeWidth: 2,
                    ),
                  )
                : const Text(
                    "S'inscrire",
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              "Tu as déjà un compte ? ",
              style: TextStyle(
                fontFamily: "Poppins",
                fontSize: 13,
                fontWeight: FontWeight.w100,
                color: KademiColors.bleuMoyen,
              ),
            ),
            GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const LoginScreen()),
              ),
              child: const Text(
                "Connecte-toi",
                style: TextStyle(
                  fontFamily: "Poppins",
                  fontSize: 13,
                  color: KademiColors.bleuCyan,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 30),
      ],
    );

    return Scaffold(
      backgroundColor: KademiColors.bleuClair,
      body: SafeArea(
        child: isLargeScreen
            ? Center(
                child: SizedBox(
                  width: 480,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 30),
                    child: formulaire,
                  ),
                ),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 30),
                child: formulaire,
              ),
      ),
    );
  }
}

Widget _buildHeader() {
  return Column(
    children: [
      const Center(
        child: Text(
          "Créer un compte",
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 30,
            fontWeight: FontWeight.bold,
            color: KademiColors.bleuProfond,
          ),
        ),
      ),
      // const SizedBox(height: 5),
      Text(
        "Rejoins la communauté Kademi",
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: "Poppins",
          fontSize: 16,
          fontWeight: FontWeight.w100,
          color: KademiColors.bleuMoyen,
        ),
      ),
    ],
  );
}

Widget _buildSignInTextField({
  required TextEditingController controller,
  required String hintText,
  required IconData icon,
}) {
  return TextField(
    controller: controller,
    style: const TextStyle(fontSize: 16, color: KademiColors.bleuProfond),
    decoration: InputDecoration(
      prefixIcon: Icon(icon, color: KademiColors.bleuProfond.withOpacity(0.5)),
      hintText: hintText,
      hintStyle: TextStyle(color: KademiColors.bleuProfond.withOpacity(0.4)),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 25, vertical: 22),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(
          color: KademiColors.bleuProfond.withOpacity(0.1),
          width: 2.0,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(
          color: KademiColors.bleuCyan,
          width: 2,
        ), // ✅
      ),
    ),
  );
}

// Champ password dédié avec toggle show/hide
Widget _buildPasswordField({
  required TextEditingController controller,
  required String hintText,
  required bool showPassword,
  required VoidCallback onToggle,
}) {
  return TextField(
    controller: controller,
    obscureText: !showPassword,
    style: const TextStyle(fontSize: 16, color: KademiColors.bleuProfond),
    decoration: InputDecoration(
      prefixIcon: Icon(
        Icons.lock,
        color: KademiColors.bleuProfond.withOpacity(0.5),
      ),
      suffixIcon: IconButton(
        icon: Icon(
          showPassword ? Icons.visibility_off : Icons.visibility,
          color: KademiColors.bleuMoyen,
        ),
        onPressed: onToggle,
      ),
      hintText: hintText,
      hintStyle: TextStyle(color: KademiColors.bleuProfond.withOpacity(0.4)),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 25, vertical: 22),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(
          color: KademiColors.bleuProfond.withOpacity(0.1),
          width: 2.0,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: KademiColors.bleuCyan, width: 2),
      ),
    ),
  );
}
