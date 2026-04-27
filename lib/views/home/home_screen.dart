import 'package:flutter/material.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:provider/provider.dart';
import '../../data/providers/auth_provider.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? _selectedNiveau; // Variable pour stocker le niveau sélectionné

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkOnboarding();
    });
  }

  void _checkOnboarding() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final user = authProvider.currentUser;

    if (user != null && (user.niveau == null || user.niveau!.isEmpty)) {
      // Afficher le modal pour choisir le niveau
      _showOnboardingDialog(user.name);
    }
  }

  void _showOnboardingDialog(String name) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),

              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    "Complétez votre profil",
                    style: TextStyle(
                      fontFamily: "Poppins",
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 20),

                  Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      CircleAvatar(
                        radius: 45,
                        backgroundColor: Colors.grey[200],
                        child: const Icon(
                          Icons.person,
                          size: 50,
                          color: Colors.grey,
                        ),
                      ),
                      const CircleAvatar(
                        radius: 14,
                        backgroundColor: Color(0xFF1A237E),
                        child: Icon(Icons.edit, size: 16, color: Colors.white),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    name,
                    style: const TextStyle(
                      fontFamily: "Poppins",
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 20),
                  DropdownButtonFormField<String>(
                    value: _selectedNiveau,
                    decoration: InputDecoration(
                      hintText: "Sélectionnez votre niveau",
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                    items:
                        [
                          "Licence 1",
                          "Licence 2",
                          "Licence 3",
                          "Master 1",
                          "Master 2",
                        ].map((String niveau) {
                          return DropdownMenuItem(
                            value: niveau,
                            child: Text(
                              niveau,
                              style: const TextStyle(fontFamily: "Poppins"),
                            ),
                          );
                        }).toList(),
                    onChanged: (value) {
                      setModalState(() {
                        _selectedNiveau = value;
                      });
                    },
                  ),
                  const SizedBox(height: 30),
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: KademiColors.bleuProfond,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                      onPressed: () async{
                        try{
                          await context.read<AuthProvider>().selectNiveau(_selectedNiveau!);
                          if (Navigator.canPop(context)) {
                            Navigator.pop(context);
                          }
                        } catch (e) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text("Erreur : ${e.toString()}"),
                              backgroundColor: KademiColors.errorColor,
                            ),
                          );
                        }
                      },
                      child: const Text(
                        "Confirmer",
                        style: TextStyle(
                          color: KademiColors.bleuClair,
                          fontFamily: "Poppins",
                        ),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {},
                    child: const Text(
                      "Plus tard",
                      style: TextStyle(
                        color: KademiColors.bleuProfond,
                        fontFamily: "Poppins",
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KademiColors.bleuClair,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        title: const Text(
          "Kademi",
          style: TextStyle(
            fontFamily: "Poppins",
            fontWeight: FontWeight.w500,
            color: KademiColors.bleuProfond,
          ),
        ),
        actions: [
          Icon(
            Icons.description_outlined,
            color: const Color.fromARGB(255, 11, 35, 70),
          ),
          SizedBox(width: 15),
          Icon(
            Icons.notifications_none,
            color: const Color.fromARGB(255, 16, 55, 112),
          ),
          SizedBox(width: 15),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              decoration: InputDecoration(
                hintText: "Rechercher...",
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 15,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide(
                    color: const Color.fromARGB(255, 1, 32, 105),
                    width: 1.0,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              height: 150,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(15),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              height: 250,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(15),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: Colors.white,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: KademiColors.bleuProfond,
        unselectedItemColor: KademiColors.bleuMoyen,
        items: [
          BottomNavigationBarItem(
            icon: const Icon(Icons.home),
            label: "Accueil",
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.chat_sharp),
            label: "Messagerie",
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.celebration),
            label: "Events",
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.person),
            label: "Profil",
          ),
        ],
      ),
    );
  }
}
