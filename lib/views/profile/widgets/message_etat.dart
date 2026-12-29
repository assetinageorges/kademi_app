// lib/views/profile/widgets/message_etat.dart
import 'package:flutter/material.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';

/// Message centré (erreur de chargement, session expirée) avec action optionnelle.
class MessageEtat extends StatelessWidget {
  const MessageEtat(this.texte, {this.libelleAction, this.onAction});

  final String texte;
  final String? libelleAction;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              texte,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13.5,
                height: 1.55,
                color: KademiColors.texteSecondaire,
              ),
            ),
            if (libelleAction != null && onAction != null) ...[
              const SizedBox(height: 16),
              FilledButton(
                onPressed: onAction,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(160, 48),
                  backgroundColor: KademiColors.bleuProfond,
                ),
                child: Text(
                  libelleAction!,
                  style: const TextStyle(fontFamily: 'Poppins'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}