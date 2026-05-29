// lib/views/documents/widgets/document_card.dart
import 'package:flutter/material.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/modeles/document_model.dart';
import 'package:kademi_app/data/providers/document_provider.dart';
import 'package:open_file/open_file.dart';
import 'package:provider/provider.dart';

class DocumentCard extends StatelessWidget {
  final DocumentModel doc;

  const DocumentCard({super.key, required this.doc});

  @override
  Widget build(BuildContext context) {
    return Consumer<DocumentProvider>(
      builder: (context, provider, _) {
        final progression = provider.progressionPour(doc.id);
        final enCours = provider.estEnTelechargeement(doc.id);

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: doc.estTelecherge
                  ? KademiColors.bleuProfond.withOpacity(0.2)
                  : KademiColors.separateur,
              width: doc.estTelecherge ? 1.2 : 0.8,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x06012169),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              // ── Corps principal ──────────────────────
              Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    // Icône type fichier
                    _IconeType(type: doc.typeFichier),
                    const SizedBox(width: 12),

                    // Titre + auteur + taille
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            doc.titre,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: KademiColors.textePrincipal,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(
                                Icons.person_outline_rounded,
                                size: 12,
                                color: KademiColors.texteSecondaire,
                              ),
                              const SizedBox(width: 3),
                              Expanded(
                                child: Text(
                                  doc.auteurNom,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 11,
                                    color: KademiColors.texteSecondaire,
                                  ),
                                ),
                              ),
                              if (doc.tailleListable.isNotEmpty) ...[
                                const SizedBox(width: 8),
                                Text(
                                  doc.tailleListable,
                                  style: const TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 10,
                                    color: KademiColors.texteSecondaire,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _formatDate(doc.createdAt),
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 10,
                              color: KademiColors.texteSecondaire,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 10),

                    // Bouton action
                    _BoutonAction(
                      doc: doc,
                      enCours: enCours,
                      onTelecharger: () =>
                          provider.telecharger(doc),
                      onOuvrir: () => _ouvrir(doc.cheminLocal!),
                      onSupprimer: () =>
                          provider.supprimerLocal(doc),
                    ),
                  ],
                ),
              ),

              // ── Barre de progression ─────────────────
              if (enCours && progression != null)
                _BarreProgression(progression: progression),
            ],
          ),
        );
      },
    );
  }

  void _ouvrir(String chemin) {
    OpenFile.open(chemin);
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}

// ─── Icône selon le type de fichier ──────────────────────────
class _IconeType extends StatelessWidget {
  final TypeFichier type;

  const _IconeType({required this.type});

  @override
  Widget build(BuildContext context) {
    final config = _configType(type);

    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: config['couleur'].withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(config['icone'], color: config['couleur'], size: 20),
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
      case TypeFichier.autre:
        return {
          'icone': Icons.insert_drive_file_rounded,
          'couleur': KademiColors.bleuMoyen,
          'label': 'FILE',
        };
    }
  }
}

// ─── Bouton d'action : télécharger / ouvrir / supprimer ──────
class _BoutonAction extends StatelessWidget {
  final DocumentModel doc;
  final bool enCours;
  final VoidCallback onTelecharger;
  final VoidCallback onOuvrir;
  final VoidCallback onSupprimer;

  const _BoutonAction({
    required this.doc,
    required this.enCours,
    required this.onTelecharger,
    required this.onOuvrir,
    required this.onSupprimer,
  });

  @override
  Widget build(BuildContext context) {
    // En cours de téléchargement
    if (enCours) {
      return const SizedBox(
        width: 36,
        height: 36,
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          color: KademiColors.bleuProfond,
        ),
      );
    }

    // Déjà téléchargé → ouvrir ou supprimer
    if (doc.estTelecherge) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Ouvrir
          _IconBtn(
            icon: Icons.open_in_new_rounded,
            couleur: KademiColors.bleuProfond,
            onTap: onOuvrir,
          ),
          const SizedBox(width: 4),
          // Supprimer local
          _IconBtn(
            icon: Icons.delete_outline_rounded,
            couleur: KademiColors.erreur,
            onTap: () => _confirmerSuppression(context),
          ),
        ],
      );
    }

    // Pas téléchargé → bouton télécharger
    return GestureDetector(
      onTap: onTelecharger,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: KademiColors.bleuProfond.withOpacity(0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: KademiColors.bleuProfond.withOpacity(0.2),
          ),
        ),
        child: const Icon(
          Icons.download_rounded,
          size: 18,
          color: KademiColors.bleuProfond,
        ),
      ),
    );
  }

  void _confirmerSuppression(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Text(
          'Supprimer le fichier ?',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
        content: const Text(
          'Le fichier sera supprimé de ton appareil. Tu pourras le retélécharger.',
          style: TextStyle(fontFamily: 'Poppins', fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Annuler',
              style: TextStyle(fontFamily: 'Poppins'),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              onSupprimer();
            },
            child: const Text(
              'Supprimer',
              style: TextStyle(
                fontFamily: 'Poppins',
                color: KademiColors.erreur,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IconBtn extends StatelessWidget {
  final IconData icon;
  final Color couleur;
  final VoidCallback onTap;

  const _IconBtn({
    required this.icon,
    required this.couleur,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: couleur.withOpacity(0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 16, color: couleur),
      ),
    );
  }
}

// ─── Barre de progression inline ─────────────────────────────
class _BarreProgression extends StatelessWidget {
  final double progression;

  const _BarreProgression({required this.progression});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progression,
              backgroundColor: KademiColors.fondChamp,
              valueColor: const AlwaysStoppedAnimation<Color>(
                KademiColors.bleuProfond,
              ),
              minHeight: 4,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Téléchargement ${(progression * 100).toInt()} %',
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 10,
              color: KademiColors.texteSecondaire,
            ),
          ),
        ],
      ),
    );
  }
}