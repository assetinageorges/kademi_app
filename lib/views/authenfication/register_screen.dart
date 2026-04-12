import 'package:flutter/material.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/views/authenfication/login_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KademiColors.bleuClair,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(30.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(
                  Icons.arrow_back_ios_new_outlined,
                  color: KademiColors.bleuProfond,
                ),
              ),
              SizedBox(height: 20),
              _buildHeader(),
              const SizedBox(height: 40),
              _buildSelectField(
                label: 'Université',
                hint: 'Choisis ton université',
                icon: Icons.scanner_outlined,
                onTap: () {
                  print("Ouvrir la liste des universités");
                  // Fonction à exécuter au clic
                },
              ),
              SizedBox(height: 20),
              _buildSelectField(
                label: "Domaine d'étude",
                hint: "Choisis ton domaine",
                icon: Icons.accessibility_rounded,
                onTap: () {
                  print("Ouvrir la liste des domaines");
                  // Fonction à exécuter au clic
                },
              ),
              SizedBox(height: 20),
              _buildSelectField(
                label: "Département",
                hint: "Choisis ton département",
                icon: Icons.agriculture_rounded,
                onTap: () {
                  print("Ouvrir la liste des départements");
                  // Fonction à exécuter au clic
                },
              ),
              SizedBox(height: 40),
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const LoginScreen()),
                    );
                  },
                  child: Text(
                    "Valider",
                    style: TextStyle(
                      fontFamily: "Poppins",
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _buildHeader() {
  return const Center(
    child: Column(
      children: [
        Text(
          "Parles nous de toi",
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: KademiColors.bleuProfond,
          ),
        ),
        SizedBox(height: 10),
        Text(
          "Choisis ton université de provenance",
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 16,
            color: KademiColors.bleuMoyen,
          ),
        ),
      ],
    ),
  );
}
Widget _buildSelectField({
  required String label,
  required String hint,
  required IconData icon,
  required VoidCallback onTap, 
}) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(fontFamily: "Poppins", fontWeight: FontWeight.w600, color: KademiColors.bleuProfond),
      ),
      const SizedBox(height: 8),
      
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: KademiColors.bleuProfond.withOpacity(0.1),
            ),
          ),
          child: Row(
            children: [
              Icon(icon, color: KademiColors.bleuProfond.withOpacity(0.5)),
              const SizedBox(width: 15),
              Expanded(
                child: Text(
                  hint,
                  style: TextStyle(
                    fontFamily: "Poppins",
                    color: KademiColors.bleuProfond.withOpacity(0.5),
                    fontSize: 16,
                  ),
                ),
              ),

              const Icon(Icons.keyboard_arrow_down, color: KademiColors.bleuProfond),
            ],
          ),
        ),
      ),
    ],
  );
}
