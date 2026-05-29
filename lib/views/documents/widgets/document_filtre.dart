// lib/views/documents/widgets/document_filtre.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/modeles/document_model.dart';

class DocumentFiltre extends StatelessWidget {
  final TypeFichier? filtreActif;
  final void Function(TypeFichier? type) onFiltrer;

  const DocumentFiltre({
    super.key,
    required this.filtreActif,
    required this.onFiltrer,
  });

  @override
  Widget build(BuildContext context) {
    final filtres = [
      (null, 'Tous', Icons.apps_rounded, KademiColors.bleuProfond),
      (TypeFichier.pdf, 'PDF', Icons.picture_as_pdf_rounded,
          const Color(0xFFDC2626)),
      (TypeFichier.image, 'Images', Icons.image_rounded,
          const Color(0xFF059669)),
      (TypeFichier.docx, 'Word', Icons.description_rounded,
          const Color(0xFF2563EB)),
    ];

    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: filtres.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final (type, label, icon, couleur) = filtres[i];
          final actif = filtreActif == type;

          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              onFiltrer(type);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: actif ? couleur : Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: actif
                    ? [
                        BoxShadow(
                          color: couleur.withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : [
                        const BoxShadow(
                          color: Color(0x0A000000),
                          blurRadius: 4,
                          offset: Offset(0, 1),
                        ),
                      ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 13,
                    color: actif ? Colors.white : KademiColors.texteSecondaire,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    label,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      fontWeight:
                          actif ? FontWeight.w600 : FontWeight.w400,
                      color: actif
                          ? Colors.white
                          : KademiColors.texteSecondaire,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}