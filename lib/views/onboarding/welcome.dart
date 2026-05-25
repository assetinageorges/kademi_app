// welcome.dart
import 'package:flutter/material.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/views/authenfication/role_utilisteurScreen.dart';
import 'package:kademi_app/views/authenfication/login_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final bool isLargeScreen = MediaQuery.of(context).size.width >= 768;
    final double largeur = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: KademiColors.bleuClair,
      body: isLargeScreen
          ? _buildLargeLayout(context)
          : _buildMobileLayout(context, largeur),
    );
  }

  // ── Layout mobile ────────────────────────────────────
  Widget _buildMobileLayout(BuildContext context, double largeur) {
    return Column(
      children: [
        Stack(
          children: [
            CustomPaint(
              size: Size(largeur, 350),
              painter: WavePainter(),
            ),
            Positioned(
              top: 100,
              left: 0,
              right: 0,
              child: Column(
                children: [
                  // ✅ Chemin corrigé
                  Image.asset("assets/images/logo/LogoClair.png", width: 120),
                  const SizedBox(height: 10),
                  const Text(
                    "Kademi",
                    style: TextStyle(
                      color: KademiColors.bleuClair,
                      fontFamily: "Poppins",
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const Spacer(),
        const Text(
          "Bienvenue sur Kademi !",
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w100,
            fontFamily: "Poppins",
            color: KademiColors.bleuProfond,
          ),
        ),
        const Text(
          "La plateforme des étudiants togolais",
          style: TextStyle(
            fontSize: 14,
            fontFamily: "Poppins",
            fontWeight: FontWeight.w500,
            color: KademiColors.bleuMoyen,
          ),
        ),
        const SizedBox(height: 40),
        _buildBoutons(context),
        const Spacer(),
        const SizedBox(height: 30),
      ],
    );
  }

  // ── Layout large écran : centré avec max 480px ────────
  Widget _buildLargeLayout(BuildContext context) {
    return Center(
      child: SizedBox(
        width: 480,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(30),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [KademiColors.bleuProfond, KademiColors.bleuMoyen],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  Image.asset("assets/images/logo/LogoClair.png", width: 100),
                  const SizedBox(height: 10),
                  const Text(
                    "Kademi",
                    style: TextStyle(
                      color: Colors.white,
                      fontFamily: "Poppins",
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    "La plateforme des étudiants togolais",
                    style: TextStyle(
                        color: Colors.white70,
                        fontFamily: "Poppins",
                        fontSize: 14),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
            _buildBoutons(context),
          ],
        ),
      ),
    );
  }

  // ── Boutons partagés ─────────────────────────────────
  Widget _buildBoutons(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Column(
        children: [
          // Bouton Créer un compte (dégradé)
          Container(
            width: double.infinity,
            height: 55,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              gradient: const LinearGradient(
                colors: [KademiColors.bleuProfond, KademiColors.bleuMoyen],
              ),
            ),
            child: ElevatedButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (context) => const RoleUtilisteurscreen()),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30)),
              ),
              child: const Text(
                "Créer un compte",
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontFamily: "Poppins"),
              ),
            ),
          ),
          const SizedBox(height: 20),
          // Bouton Se connecter (bordure)
          SizedBox(
            width: double.infinity,
            height: 55,
            child: OutlinedButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const LoginScreen()),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: KademiColors.bleuProfond, width: 2),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30)),
              ),
              child: const Text(
                "Se connecter",
                style: TextStyle(
                    color: KademiColors.bleuProfond,
                    fontSize: 18,
                    fontFamily: "Poppins"),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class WavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = const LinearGradient(
        colors: [KademiColors.bleuProfond, KademiColors.bleuMoyen],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Offset.zero & size);

    final path = Path();
    path.lineTo(0, size.height * 0.7);
    path.quadraticBezierTo(
      size.width * 0.5,
      size.height,
      size.width,
      size.height * 0.7,
    );
    path.lineTo(size.width, 0);
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}