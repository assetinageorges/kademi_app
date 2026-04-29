import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/providers/auth_provider.dart';
import 'package:kademi_app/views/authenfication/signIn_screen.dart';
import 'package:provider/provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    return Scaffold(
      backgroundColor: KademiColors.bleuClair,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, Constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: Constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 30.0),
                    child: Column(
                      children: [
                        Container(
                          child: Column(
                            children: [
                              const SizedBox(height: 20),
                              Row(
                                children: [
                                  IconButton(
                                    onPressed: () => Navigator.pop(context),
                                    icon: const Icon(
                                      Icons.arrow_back_ios_new_outlined,
                                      color: KademiColors.bleuProfond,
                                    ),
                                  ),
                                  const SizedBox(height: 40),
                                ],
                              ),
                              SizedBox(height: 40),
                              Column(
                                children: [
                                  Icon(
                                    Icons.account_circle_outlined,
                                    size: 70,
                                    color: KademiColors.bleuCyan,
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
                                ],
                              ),
                              const Text(
                                "Connecte-toi pour continuer.",
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: "Poppins",
                                  fontSize: 18,
                                  color: KademiColors.bleuMoyen,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 40),

                        _buildLoginextField(
                          controller: emailController,
                          icon: Icons.email_outlined,
                          hint: "Saisis ton Email",
                        ),

                        const SizedBox(height: 20),

                        _buildLoginextField(
                          controller: passwordController,
                          icon: Icons.lock_outline_rounded,
                          hint: "Mot de passe",
                          isPassword: true,
                        ),
                        const SizedBox(height: 40),

                        SizedBox(
                          width: double.infinity,
                          height: 55,
                          child: ElevatedButton(
                            onPressed: () async {
                              final authProvider = Provider.of<AuthProvider>(
                                context,
                                listen: false,
                              );
                              if (emailController.text.isEmpty ||
                                  passwordController.text.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      "Veuillez remplir tous les champs, champion!",
                                    ),
                                  ),
                                );
                                return;
                              }
                              try {
                                await authProvider.login(
                                  emailController.text.trim(),
                                  passwordController.text.trim(),
                                );
                                if (mounted) {
                                  Navigator.pushNamedAndRemoveUntil(
                                    context,
                                    "/home",
                                    (route) => false,
                                  );
                                }
                              } catch (e) {
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text("Erreur : ${e.toString()}"),
                                      backgroundColor: KademiColors.errorColor,
                                    ),
                                  );
                                }
                              }
                            },
                            child: authProvider.isLoading
                                ? const CircularProgressIndicator(
                                    backgroundColor: KademiColors.bleuProfond,
                                    color: Colors.white,
                                  )
                                : const Text(
                                    "Se connecter",
                                    style: TextStyle(
                                      fontFamily: "Poppins",
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                        ),
                        SizedBox(height: 40),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              "Pas encore de compte ? ",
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
                                    builder: (context) => const SigninScreen(),
                                  ),
                                );
                              },
                              child: const Text(
                                "S'inscrire",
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
              ),
            );
          },
        ),
      ),
    );
  }
}

Widget _buildLoginextField({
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
