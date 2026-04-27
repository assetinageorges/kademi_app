import 'package:flutter/material.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/views/authenfication/register_screen.dart';
import 'package:kademi_app/views/home/home_screen.dart';

class RoleUtilisteurscreen extends StatefulWidget {
  const RoleUtilisteurscreen({super.key});

  @override
  State<RoleUtilisteurscreen> createState() => _RoleUtilisteurscreenState();
}

class _RoleUtilisteurscreenState extends State<RoleUtilisteurscreen> {
  String? _selectedRole;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KademiColors.bleuClair,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(30.0),
          child: Column(
            children: [
              // IconButton(
              //   onPressed: () => Navigator.pop(context),
              //   icon: const Icon(
              //     Icons.arrow_back_ios_new,
              //     color: KademiColors.bleuProfond,
              //   ),
              // ),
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
                  "Dis-nous qui tu est pour personnaliser ton interface",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 16,
                    color: KademiColors.bleuMoyen,
                  ),
                ),
              ),
              const SizedBox(height: 50),
              RoleSelectionCarte(
                title: "Etudiant",
                description: "description",
                isSelected: _selectedRole == "student",
                onTap: () {
                  setState(() {
                    _selectedRole = "student";
                  });
                },
              ),

              const SizedBox(height: 20),
              RoleSelectionCarte(
                title: "Institution",
                description:
                    "Les écoles, faculté, département, bibliothèque...",
                isSelected: _selectedRole == "institution",
                onTap: () {
                  setState(() {
                    _selectedRole = "institution";
                  });
                },
              ),

              const SizedBox(height: 20),
              RoleSelectionCarte(
                title: "Association",
                description: "Les associations d'étudiants, groupe de danse...",
                isSelected: _selectedRole == "association",
                onTap: () {
                  setState(() {
                    _selectedRole = "association";
                  });
                },
              ),

              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: _selectedRole == null
                      ? null
                      : () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const RegisterScreen(),
                            ),
                          );
                        },
                  child: const Text(
                    "Suivant",
                    style: TextStyle(fontFamily: 'Poppins', fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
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
            color: isSelected ? KademiColors.successColor : Colors.transparent,
            width: 2,
          ),
          // boxShadow: [
          //   BoxShadow(
          //     color: KademiColors.bleuProfond.withOpacity(0.5),
          //     blurRadius: 15,
          //     offset: const Offset(0, 5),
          //   ),
          // ],
        ),
        child: Row(
          children: [
            Container(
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
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: KademiColors.bleuProfond,
                    ),
                  ),
                  const SizedBox(height: 5),

                  Text(
                    description,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: KademiColors.bleuMoyen,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
