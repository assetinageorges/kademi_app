// role_screen.dart
import 'package:flutter/material.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/providers/auth_provider.dart';
import 'package:kademi_app/data/modeles/user_model.dart';
import 'package:kademi_app/views/authenfication/register_screen.dart';
import 'package:provider/provider.dart';

class RoleUtilisteurscreen extends StatefulWidget {
  const RoleUtilisteurscreen({super.key});
  @override
  State<RoleUtilisteurscreen> createState() => _RoleUtilisteurscreenState();
}

class _RoleUtilisteurscreenState extends State<RoleUtilisteurscreen> {
  RoleUtilisateur? _selectedRole; 

  @override
  Widget build(BuildContext context) {
    final bool isLargeScreen = MediaQuery.of(context).size.width >= 768;

    Widget contenu = SingleChildScrollView( 
    child: Column(
      children: [
        const SizedBox(height: 20),
        const Center(
          child: Text(
            "Quel est votre profil ?",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: KademiColors.bleuProfond,
            ),
          ),
        ),
        const SizedBox(height: 5),
        const Center(
          child: Text(
            "Dis-nous qui tu es pour personnaliser ton interface",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 16,
              fontWeight: FontWeight.w100,
              color: KademiColors.bleuMoyen,
            ),
          ),
        ),
        const SizedBox(height: 20),
        RoleSelectionCarte(
          title: "Étudiant",
          description: "Accède aux annonces, au chat de ta classe et aux événements du campus.",
          isSelected: _selectedRole == RoleUtilisateur.etudiant,
          onTap: () => setState(() => _selectedRole = RoleUtilisateur.etudiant),
        ),
        const SizedBox(height: 20),
        RoleSelectionCarte(
          title: "Délégué",
          description: "Publie des annonces officielles pour ta promotion.",
          isSelected: _selectedRole == RoleUtilisateur.delegue,
          onTap: () => setState(() => _selectedRole = RoleUtilisateur.delegue),
        ),
        const SizedBox(height: 20),
        RoleSelectionCarte(
          title: "Association",
          description: "Les associations d'étudiants, groupes de danse...",
          isSelected: _selectedRole == RoleUtilisateur.association,
          onTap: () => setState(() => _selectedRole = RoleUtilisateur.association),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          height: 55,
          child: ElevatedButton(
            onPressed: _selectedRole == null
                ? null
                : () {
                    // Sauvegarde du rôle dans le provider
                    context.read<AuthProvider>().setRole(_selectedRole!);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (context) => const RegisterScreen()),
                    );
                  },
            child: const Text(
              "Suivant",
              style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 16,
                  fontWeight: FontWeight.bold),
            ),
          ),
        ),
        const SizedBox(height: 20),
      ],
    ),
    );

    return Scaffold(
      backgroundColor: KademiColors.bleuClair,
      body: SafeArea(
        child: isLargeScreen
            ? Center(
                child: SizedBox(
                  width: 520,
                  child: Padding(
                    padding: const EdgeInsets.all(30),
                    child: contenu,
                  ),
                ),
              )
            : Padding(
                padding: const EdgeInsets.all(30),
                child: contenu,
              ),
      ),
    );
  }
}

class RoleSelectionCarte extends StatelessWidget {
  final String title;
  final String description;
  final bool isSelected;
  final VoidCallback onTap;

  const RoleSelectionCarte({
    super.key,
    required this.title,
    required this.description,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isSelected
              ? KademiColors.bleuProfond.withOpacity(0.05)
              : Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: isSelected ? KademiColors.succes : Colors.transparent,
            width: 2,
          ),
        ),
        child: Row(
          children: [
            // width ET height définis pour le cercle
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: isSelected
                    ? KademiColors.bleuProfond
                    : KademiColors.bleuMoyen,
                shape: BoxShape.circle,
              ),
              child: isSelected
                  ? const Icon(Icons.check, color: Colors.white)
                  : null,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: KademiColors.bleuProfond,
                      )),
                  const SizedBox(height: 5),
                  Text(description,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 14,
                        fontWeight: FontWeight.w100,
                        color: KademiColors.bleuMoyen,
                      )),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}