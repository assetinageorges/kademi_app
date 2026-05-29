// lib/views/widgets-reutile/creer_publication/image_picker_sheet.dart
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/services/publication_service.dart';

typedef ImagePickerCallback = void Function(String? url);

/// Bottom sheet galerie / caméra.
///
/// Responsabilité unique : choisir une image et l'uploader.
/// La progression et les erreurs sont gérées par le widget appelant
/// via les callbacks [onImage] et [onProgress].
class ImagePickerSheet extends StatelessWidget {
  final String bucket;
  final String uid;
  final String dossier;
  final ImagePickerCallback onImage;
  final void Function(double progress)? onProgress;

  const ImagePickerSheet({
    super.key,
    required this.bucket,
    required this.uid,
    required this.dossier,
    required this.onImage,
    this.onProgress,
  });

  /// Ouvre le sheet.
  /// Pattern .then() : on laisse le sheet se fermer complètement,
  /// puis on lance l'upload — zéro risque de context mort.
  static void afficher(
    BuildContext context, {
    required String bucket,
    required String uid,
    required String dossier,
    required ImagePickerCallback onImage,
    void Function(double progress)? onProgress,
  }) {
    showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => ImagePickerSheet(
        bucket: bucket,
        uid: uid,
        dossier: dossier,
        onImage: onImage,
        onProgress: onProgress,
      ),
    ).then((ImageSource? source) async {
      // Le sheet est fermé — on peut utiliser context librement
      if (source == null || !context.mounted) return;

      try {
        final url = await PublicationService().uploaderImage(
          bucket: bucket,
          uid: uid,
          dossier: dossier,
          source: source,
          onProgress: onProgress,
        );
        onImage(url);
      } catch (e) {
        onImage(null);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.error_outline_rounded,
                      color: Colors.white, size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _messageErreur(e),
                      style: const TextStyle(fontFamily: 'Poppins'),
                    ),
                  ),
                ],
              ),
              backgroundColor: KademiColors.erreur,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
          );
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: KademiColors.separateur,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Ajouter une image',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: KademiColors.textePrincipal,
              ),
            ),
          ),
          const SizedBox(height: 16),

          // ── Galerie ──────────────────────────────────
          _SourceItem(
            icon: Icons.photo_library_rounded,
            couleur: KademiColors.bleuCyan,
            titre: 'Galerie photo',
            sousTitre: 'Choisir depuis tes photos',
            // ✅ Retourne la source — pas besoin d'autre context
            onTap: () => Navigator.of(context).pop(ImageSource.gallery),
          ),
          const SizedBox(height: 10),

          // ── Caméra ───────────────────────────────────
          _SourceItem(
            icon: Icons.camera_alt_rounded,
            couleur: const Color(0xFF7C3AED),
            titre: 'Prendre une photo',
            sousTitre: 'Ouvrir la caméra',
            onTap: () => Navigator.of(context).pop(ImageSource.camera),
          ),
        ],
      ),
    );
  }

  static String _messageErreur(dynamic e) {
    final msg = e.toString().toLowerCase();
    if (msg.contains('permission')) return 'Accès refusé. Vérifie les permissions.';
    if (msg.contains('network') || msg.contains('connexion')) {
      return 'Pas de connexion. Réessaie.';
    }
    if (msg.contains('size') || msg.contains('taille')) {
      return 'Image trop lourde (max 5 Mo).';
    }
    return 'Erreur lors de l\'upload. Réessaie.';
  }
}

// ─── Item source ──────────────────────────────────────────────
class _SourceItem extends StatelessWidget {
  final IconData icon;
  final Color couleur;
  final String titre;
  final String sousTitre;
  final VoidCallback onTap;

  const _SourceItem({
    required this.icon,
    required this.couleur,
    required this.titre,
    required this.sousTitre,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: couleur.withOpacity(0.05),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: couleur.withOpacity(0.2)),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: couleur.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: couleur, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titre,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: KademiColors.textePrincipal,
                    ),
                  ),
                  Text(
                    sousTitre,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      color: KademiColors.texteSecondaire,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 14,
              color: couleur.withOpacity(0.6),
            ),
          ],
        ),
      ),
    );
  }
}