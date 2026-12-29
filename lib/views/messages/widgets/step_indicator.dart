// lib/views/messages/widgets/step_indicator.dart
import 'package:flutter/material.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';

class StepIndicator extends StatelessWidget {
  final int etapeActuelle; // 0-based
  final List<String> labels;

  const StepIndicator({
    super.key,
    required this.etapeActuelle,
    required this.labels,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(labels.length * 2 - 1, (i) {
        if (i.isOdd) {
          final indexGauche = i ~/ 2;
          final franchi = indexGauche < etapeActuelle;
          return Expanded(
            child: Container(
              height: 2,
              color: franchi ? KademiColors.bleuProfond : KademiColors.separateur,
            ),
          );
        }
        final index = i ~/ 2;
        final estFait = index < etapeActuelle;
        final estActif = index == etapeActuelle;

        return Column(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: estFait || estActif ? KademiColors.bleuProfond : Colors.white,
                border: Border.all(
                  color: estFait || estActif
                      ? KademiColors.bleuProfond
                      : KademiColors.separateur,
                  width: 1.5,
                ),
              ),
              child: Center(
                child: estFait
                    ? const Icon(Icons.check_rounded, size: 15, color: Colors.white)
                    : Text(
                        '${index + 1}',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: estActif ? Colors.white : KademiColors.texteSecondaire,
                        ),
                      ),
              ),
            ),
          ],
        );
      }),
    );
  }
}