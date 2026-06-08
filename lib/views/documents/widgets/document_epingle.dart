// lib/views/documents/widgets/document_epingle.dart
import 'package:flutter/material.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/modeles/document_model.dart';
import 'package:kademi_app/views/documents/document_viewer_screen.dart';

/// Section horizontale des documents épinglés par le délégué.
/// Affiché en haut de la liste des documents.
class SectionDocumentsEpingles extends StatelessWidget {
  final List<DocumentModel> documents;

  const SectionDocumentsEpingles({
    super.key,
    required this.documents,
  });

  @override
  Widget build(BuildContext context) {
    if (documents.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── En-tête ──────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: KademiColors.orDelegue.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.push_pin_rounded,
                  size: 15,
                  color: KademiColors.orDelegue,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'Épinglés',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: KademiColors.textePrincipal,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: KademiColors.orDelegue.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${documents.length}',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: KademiColors.orDelegue,
                  ),
                ),
              ),
            ],
          ),
        ),

        // ── Carrousel horizontal ──────────────────────
        SizedBox(
          height: 130,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: documents.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, i) => _CarteEpinglee(
              doc: documents[i],
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      DocumentViewerScreen(doc: documents[i]),
                ),
              ),
            ),
          ),
        ),

        const SizedBox(height: 8),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Divider(color: KademiColors.separateur),
        ),
      ],
    );
  }
}

// ─── Carte document épinglé ───────────────────────────────────
class _CarteEpinglee extends StatelessWidget {
  final DocumentModel doc;
  final VoidCallback onTap;

  const _CarteEpinglee({required this.doc, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final config = _configType(doc.typeFichier);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 120,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: KademiColors.orDelegue.withOpacity(0.3),
            width: 1.2,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x08000000),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Icône type
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: config['couleur'].withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(config['icone'],
                      color: config['couleur'], size: 20),
                  Text(
                    config['label'],
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 8,
                      fontWeight: FontWeight.w700,
                      color: config['couleur'],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // Titre
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                doc.titre,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: KademiColors.textePrincipal,
                ),
              ),
            ),
            const SizedBox(height: 4),

            // Épingle
            const Icon(
              Icons.push_pin_rounded,
              size: 12,
              color: KademiColors.orDelegue,
            ),
          ],
        ),
      ),
    );
  }

  Map<String, dynamic> _configType(TypeFichier type) {
    switch (type) {
      case TypeFichier.pdf:
        return {
          'icone': Icons.picture_as_pdf_rounded,
          'couleur': const Color(0xFFDC2626),
          'label': 'PDF',
        };
      case TypeFichier.image:
        return {
          'icone': Icons.image_rounded,
          'couleur': const Color(0xFF059669),
          'label': 'IMG',
        };
      case TypeFichier.docx:
        return {
          'icone': Icons.description_rounded,
          'couleur': const Color(0xFF2563EB),
          'label': 'DOC',
        };
      default:
        return {
          'icone': Icons.insert_drive_file_rounded,
          'couleur': KademiColors.bleuMoyen,
          'label': 'FILE',
        };
    }
  }
}