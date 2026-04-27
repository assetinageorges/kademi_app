import 'package:flutter/material.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/views/authenfication/role_utilisteurScreen.dart';
import 'package:kademi_app/views/authenfication/login_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KademiColors.bleuClair,
      body: Column(
        children: [
          // Partie haute avec le dégradé et le logo
          Stack(
            children: [
              CustomPaint(
                size: Size(MediaQuery.of(context).size.width, 350),
                painter: WavePainter(),
              ),
              Positioned(
                top: 100,
                left: 0,
                right: 0,
                child: Column(
                  children: [
                    // Remplace par ton image de logo
                    Image.asset("assets/logo/LogoClair.png", width: 120),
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
            "Bienvenue bro !",
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w500,
              color: KademiColors.bleuProfond,
            ),
          ),

          const SizedBox(height: 40),

          // Bouton Create Account (Dégradé)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Container(
              width: double.infinity,
              height: 55,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(30),
                gradient: const LinearGradient(
                  colors: [KademiColors.bleuProfond, KademiColors.bleuMoyen],
                ),
              ),
              child: ElevatedButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const RoleUtilisteurscreen())),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                child: const Text(
                  "Créer un compte",
                  style: TextStyle(color: Colors.white, fontSize: 18),
                ),
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Bouton Login (Bordure)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: SizedBox(
              width: double.infinity,
              height: 55,
              child: OutlinedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const LoginScreen(),
                    ),
                  );
                },
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(
                    color: KademiColors.bleuProfond,
                    width: 2,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                child: const Text(
                  "Se connecter",
                  style: TextStyle(
                    color: KademiColors.bleuProfond,
                    fontSize: 18,
                  ),
                ),
              ),
            ),
          ),

          const Spacer(),

          // Social Icons
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _socialIcon(Icons.alternate_email, Colors.blue),
              _socialIcon(Icons.facebook, Colors.blue[900]!),
              _socialIcon(Icons.apple, Colors.black),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            "Sign in with another account",
            style: TextStyle(color: Colors.grey, fontSize: 12),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _socialIcon(IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: CircleAvatar(
        radius: 18,
        backgroundColor: color,
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }
}

class WavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    var paint = Paint()
      ..shader = const LinearGradient(
        colors: [KademiColors.bleuProfond, KademiColors.bleuMoyen],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Offset.zero & size);

    var path = Path();
    path.lineTo(0, size.height * 0.7);

    // Création de la courbe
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
