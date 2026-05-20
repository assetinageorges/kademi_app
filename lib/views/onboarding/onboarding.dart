// onboarding.dart
import 'package:flutter/material.dart';
import 'package:kademi_app/views/onboarding/welcome.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
class EcranDeBienvenu extends StatefulWidget {
  const EcranDeBienvenu({super.key});
  @override
  State<EcranDeBienvenu> createState() => _EcranDeBienvenuState();
}

class _EcranDeBienvenuState extends State<EcranDeBienvenu> {
  final PageController _pageController = PageController();
  bool _isLastPage = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KademiColors.bleuClair, // ✅ couleur palette
      body: SafeArea(
        child: Stack(
          children: [
            PageView(
              controller: _pageController,
              onPageChanged: (index) {
                setState(() => _isLastPage = index == 2);
              },
              children: const [
                OnboardingPage(
                  title: "Bienvenue",
                  subtitle:
                      "Connecte-toi avec tes camarades de ton campus et reste informé de tout ce qui se passe !",
                  imagePath:
                      'assets/illustrations/delegueinfo_illustration.png',
                ),
                OnboardingPage(
                  title: "Échange avec tes amis",
                  subtitle:
                      "Connecte-toi avec tes camarades et participe aux discussions",
                  imagePath: 'assets/illustrations/chat_illustration.png',
                ),
                OnboardingPage(
                  title: "Rejoins le mouvement",
                  subtitle:
                      "Consulte les annonces et événements de ton campus",
                  imagePath: 'assets/illustrations/campus life.png',
                ),
              ],
            ),

            // Logo
            Positioned(
              top: 40,
              left: 0,
              right: 0,
              child: Center(
                child: Text(
                  "Kademi",
                  style: TextStyle(
                    color: KademiColors.bleuProfond,
                    fontFamily: 'Poppins',
                    fontSize: 38,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),

            // Indicateur de page
            Positioned(
              bottom: 120,
              left: 0,
              right: 0,
              child: Center(
                child: SmoothPageIndicator(
                  controller: _pageController,
                  count: 3,
                  effect: WormEffect(
                    activeDotColor: KademiColors.bleuProfond,
                    dotColor: Colors.white,
                    dotHeight: 10,
                    dotWidth: 12,
                  ),
                ),
              ),
            ),

            // Bouton Suivant / Commencer
            Positioned(
              bottom: 30,
              left: 30,
              right: 30,
              child: SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: () {
                    if (_isLastPage) {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                            builder: (context) => const WelcomeScreen()),
                      );
                    } else {
                      _pageController.nextPage(
                        duration: const Duration(milliseconds: 300), // ✅ ms
                        curve: Curves.easeIn,
                      );
                    }
                  },
                  child: Text(
                    _isLastPage ? "Commencer" : "Suivant",
                    style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 16,
                        fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class OnboardingPage extends StatelessWidget {
  final String title;
  final String subtitle;
  final String imagePath;

  const OnboardingPage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.imagePath,
  });

  @override
  Widget build(BuildContext context) {
    // ✅ Responsive : image s'adapte à la taille d'écran
    final double imageSize = MediaQuery.of(context).size.width >= 768 ? 300 : 250;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 30.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 100),
          Image.asset(imagePath, width: imageSize, height: imageSize),
          const SizedBox(height: 40),
          Text(
            title,
            style: const TextStyle(
              color: KademiColors.bleuProfond,
              fontFamily: 'Poppins',
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 16,
              color: KademiColors.bleuMoyen,
            ),
          ),
          const Spacer(),
          const SizedBox(height: 80),
        ],
      ),
    );
  }
}