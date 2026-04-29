import 'package:flutter/material.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/providers/auth_provider.dart';
import 'package:kademi_app/views/authenfication/login_screen.dart';
import 'package:provider/provider.dart';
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
  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    return Scaffold(
      backgroundColor: KademiColors.bleuClair,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 30.0),
          child: Column(
            children: [
              SizedBox(height: 40),
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.arrow_back_ios_new_outlined,
                      color: KademiColors.bleuProfond,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 15),
              _buildHeader(),
              const SizedBox(height: 20),
              _buildSignInTextField(
                controller: _nomController,
                hintText: "Nom et prenoms",
                icon: Icons.person,
              ),
              const SizedBox(height: 20),
              _buildSignInTextField(
                controller: _emailController,
                hintText: "Email ou numéro de téléphone",
                icon: Icons.email,
              ),
              const SizedBox(height: 20),
              _buildSignInTextField(
                controller: _passwordController,
                hintText: "Mot de passe",
                icon: Icons.lock,
                isPassword: true,
              ),
              const SizedBox(height: 20),
              _buildSignInTextField(
                controller: _passwordValController,
                hintText: "Confirmer le mot de passe",
                icon: Icons.lock,
                isPassword: true,
              ),

              SizedBox(height: 20),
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
                          final passConfirm = _passwordValController.text
                              .trim();
                          if (name.isEmpty ||
                              email.isEmpty ||
                              pass.isEmpty ||
                              passConfirm.isEmpty) {
                              SnackbarUtils.showError(context, "Veuillez remplir tous les champs");
                            return;
                          }
                          if (pass != passConfirm) {
                            SnackbarUtils.showError(context, "Les mots de passe ne correspondent pas");
                            return;
                          }
                          if (pass != passConfirm) {
                            SnackbarUtils.showError(context, "Le mot de passe de confirmation ne correspond pas");
                            return;
                          }
                          if (pass.length < 6) {
                            SnackbarUtils.showError(context, "Le mot de passe doit faire au moins 6 caractères");
                            return;
                          }
                          try {
                            await context.read<AuthProvider>().registerComplete(
                              name: name,
                              email: email,
                              password: pass,
                            );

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
                            if (mounted) {
                              SnackbarUtils.showError(context, e.toString());
                            }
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
                            color: KademiColors.bleuClair,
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
                      fontSize: 14,
                      color: KademiColors.bleuMoyen,
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const LoginScreen(),
                        ),
                      );
                    },
                    child: const Text(
                      "Connecte-toi",
                      style: TextStyle(
                        fontFamily: "Poppins",
                        fontSize: 14,
                        color: Color.fromARGB(255, 5, 146, 161),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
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
      const SizedBox(height: 5),
      Text(
        "Rejoins la communauté Kademi",
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: "Poppins",
          fontSize: 16,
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
  bool isPassword = false,
}) {
  return TextField(
    controller: controller,
    obscureText: isPassword,
    style: const TextStyle(fontSize: 16, color: KademiColors.bleuProfond),
    decoration: InputDecoration(
      prefixIcon: Icon(icon),
      hintText: hintText,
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
        borderSide: BorderSide(color: KademiColors.bleuCyan, width: 2.0),
      ),
    ),
  );
}
