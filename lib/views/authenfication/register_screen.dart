import 'package:flutter/material.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/views/authenfication/login_screen.dart';
import 'package:kademi_app/views/authenfication/signIn_screen.dart';
import 'package:kademi_app/data/providers/auth_provider.dart';
import 'package:provider/provider.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  String? _selectedUniversity;
  String? _selectedDomain;
  String? _selectedDepartement;
  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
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
                hint: _selectedUniversity ?? 'Choisis ton université',
                icon: Icons.school_outlined,
                onTap: () {
                  setState(() {
                    _selectedUniversity= "Université de lomé";
                  });
                  // Fonction à exécuter au clic
                },
              ),
              SizedBox(height: 20),
              _buildSelectField(
                label: "Domaine d'étude",
                hint: _selectedDomain ?? "Choisis ton domaine",
                icon: Icons.category_outlined,
                onTap: () {
                  setState(() {
                    _selectedDomain="Science et technologie";
                  });
                  // Fonction à exécuter au clic
                },
              ),
              SizedBox(height: 20),
              _buildSelectField(
                label: "Département",
                hint: _selectedDepartement ?? "Choisis ton département",
                icon: Icons.account_tree_outlined,
                onTap: () {
                  setState(() {
                    _selectedDepartement="Biologie";
                  });
                  // Fonction à exécuter au clic
                },
              ),
              SizedBox(height: 40),
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: () {
                    if (_selectedUniversity!=null && _selectedDomain!=null){
                      context.read<AuthProvider>().setAcademicInfo(
                        university: _selectedUniversity!,
                        domaine: _selectedDomain!,
                        departement: _selectedDepartement ?? "Général",
                      );
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const SigninScreen()),
                    );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Choisis au moins ton université et ton domaine !")),
                        );
                    }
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
