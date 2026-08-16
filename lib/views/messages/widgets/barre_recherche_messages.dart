// lib/views/messages/widgets/barre_recherche_messages.dart
import 'package:flutter/material.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';

class BarreRechercheMessages extends StatelessWidget {
  final TextEditingController ctrl;
  final void Function(String) onChanged;
  final VoidCallback onFermer;

  const BarreRechercheMessages({
    super.key,
    required this.ctrl,
    required this.onChanged,
    required this.onFermer,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 40,
            decoration: BoxDecoration(
              color: KademiColors.fondChamp,
              borderRadius: BorderRadius.circular(12),
            ),
            child: TextField(
              controller: ctrl,
              autofocus: true,
              onChanged: onChanged,
              style: const TextStyle(fontFamily: 'Poppins', fontSize: 14),
              decoration: const InputDecoration(
                hintText: 'Rechercher...',
                hintStyle: TextStyle(
                  fontFamily: 'Poppins',
                  color: KademiColors.texteSecondaire,
                ),
                prefixIcon: Icon(Icons.search_rounded,
                    color: KademiColors.bleuMoyen, size: 18),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        TextButton(
          onPressed: onFermer,
          child: const Text('Annuler',
              style: TextStyle(
                  fontFamily: 'Poppins', color: KademiColors.bleuProfond)),
        ),
      ],
    );
  }
}