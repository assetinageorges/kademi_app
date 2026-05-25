// register_screen.dart
import 'package:flutter/material.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/views/authenfication/signIn_screen.dart';
import 'package:kademi_app/data/providers/auth_provider.dart';
import 'package:provider/provider.dart';

import 'package:kademi_app/views/widgets-reutile/show_error.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  String? _selectedUniversity;
  String? _selectedDomain;
  String? _selectedDepartement;

  //  Vraies listes de sélection
  final List<String> _universites = [
    "Université de Lomé",
    "Université de Kara",
    "Université de Sokodé",
    "Université de Dapaong",
  ];

  final List<String> _domaines = [
    "Sciences et Technologie",
    "Droit et Sciences Politiques",
    "Lettres et Sciences Humaines",
    "Sciences Économiques et Gestion",
    "Sciences de la Santé",
  ];

  final List<String> _departements = [
    "Informatique",
    "Biologie",
    "Droit Privé",
    "Économie",
    "Physique",
    "Mathématiques",
    "Général",
  ];

  // Vrai bottom sheet de sélection
  void _ouvrirSelecteur({
    required String titre,
    required List<String> options,
    required void Function(String) onSelect,
  }) {
    showModalBottomSheet(
      backgroundColor: KademiColors.bleuClair,
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                titre,
                style: const TextStyle(
                  fontFamily: "Poppins",
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: KademiColors.bleuProfond,
                ),
              ),
            ),
            const Divider(height: 1),
            ListView.builder(
              shrinkWrap: true,
              itemCount: options.length,
              itemBuilder: (context, index) {
                return ListTile(
                  title: Text(
                    options[index],
                    style: const TextStyle(
                      fontFamily: "Poppins",
                      fontWeight: FontWeight.w100,
                      color: KademiColors.bleuMoyen,
                    ),
                  ),
                  onTap: () {
                    onSelect(options[index]);
                    Navigator.pop(context);
                  },
                );
              },
            ),
            const SizedBox(height: 20),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final bool isLargeScreen = MediaQuery.of(context).size.width >= 768;

    Widget contenu = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(
            Icons.arrow_back_ios_new_outlined,
            color: KademiColors.bleuProfond,
          ),
        ),
        const SizedBox(height: 20),
        _buildHeader(),
        const SizedBox(height: 40),
        _buildSelectField(
          label: 'Université',
          hint: _selectedUniversity ?? 'Choisis ton université',
          icon: Icons.school_outlined,
          onTap: () => _ouvrirSelecteur(
            titre: "Université",
            options: _universites,
            onSelect: (val) => setState(() => _selectedUniversity = val),
          ),
        ),
        const SizedBox(height: 20),
        _buildSelectField(
          label: "Domaine d'étude",
          hint: _selectedDomain ?? "Choisis ton domaine",
          icon: Icons.category_outlined,
          onTap: () => _ouvrirSelecteur(
            titre: "Domaine d'étude",
            options: _domaines,
            onSelect: (val) => setState(() => _selectedDomain = val),
          ),
        ),
        const SizedBox(height: 20),
        _buildSelectField(
          label: "Département",
          hint: _selectedDepartement ?? "Choisis ton département",
          icon: Icons.account_tree_outlined,
          onTap: () => _ouvrirSelecteur(
            titre: "Département",
            options: _departements,
            onSelect: (val) => setState(() => _selectedDepartement = val),
          ),
        ),
        const SizedBox(height: 40),
        SizedBox(
          width: double.infinity,
          height: 55,
          child: ElevatedButton(
            onPressed: () {
              if (_selectedUniversity != null && _selectedDomain != null) {
                // Sauvegarde dans le provider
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
                SnackbarUtils.showError(context, "Choisis au moins ton université et ton domaine !");
              }
            },
            child: const Text(
              "Valider",
              style: TextStyle(
                fontFamily: "Poppins",
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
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
                    padding: const EdgeInsets.all(30),
                    child: contenu,
                  ),
                ),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(30),
                child: contenu,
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
        SizedBox(height: 2),
        Text(
          "Choisis ton université de provenance",
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 16,
            fontWeight: FontWeight.w100,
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
        style: const TextStyle(
          fontFamily: "Poppins",
          fontWeight: FontWeight.w200,
          color: KademiColors.bleuProfond,
        ),
      ),
      const SizedBox(height: 8),
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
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
              const Icon(
                Icons.keyboard_arrow_down,
                color: KademiColors.bleuProfond,
              ),
            ],
          ),
        ),
      ),
    ],
  );
}
