// lib/views/documents/widgets/document_card.dart
import 'package:flutter/material.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/modeles/document_model.dart';
import 'package:kademi_app/data/providers/document_provider.dart';
import 'package:kademi_app/views/documents/document_viewer_screen.dart';
import 'package:kademi_app/views/documents/widgets/document_commentaires.dart';
import 'package:open_file/open_file.dart';
import 'package:provider/provider.dart';

class DocumentCard extends StatelessWidget {
  final DocumentModel doc;
  final bool
  peutEpingler; // Permet de désactiver l'épinglage dans certains contextes (ex: épinglés)

  const DocumentCard({super.key, required this.doc, this.peutEpingler = false});

  @override
  Widget build(BuildContext context) {
    return Consumer<DocumentProvider>(
      builder: (context, provider, _) {
        final progression = provider.progressionPour(doc.id);
        final enCours = provider.estEnTelechargement(doc.id);

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: doc.epingle
                  ? KademiColors.orDelegue.withOpacity(0.4)
                  : doc.estTelecharge
                  ? KademiColors.bleuProfond.withOpacity(0.2)
                  : KademiColors.separateur,
              width: doc.estTelecharge ? 1.2 : 0.8,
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
              // ── Bandeau épinglé ────────────────────
              if (doc.epingle) const _BandeauEpingle(),

              // ── Corps principal ──────────────────────
              Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    // Icône cliquable → ouvre le viewer
                    GestureDetector(
                      onTap: () => _ouvrirViewer(context),
                      child: _IconeType(type: doc.typeFichier),
                    ),
                    const SizedBox(width: 12),

                    // Titre + auteur + taille — cliquable aussi
                    Expanded(
                      child: GestureDetector(
                        onTap: () => _ouvrirViewer(context),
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
                    ),

                    const SizedBox(width: 10),

                    // Bouton téléchargement / local
                    _BoutonAction(
                      doc: doc,
                      enCours: enCours,
                      onTelecharger: () => provider.telecharger(doc),
                      onOuvrir: () => _ouvrir(doc.cheminLocal!),
                      onSupprimer: () => provider.supprimerLocal(doc),
                    ),
                  ],
                ),
              ),

              // ── Barre de progression ─────────────────
              if (enCours && progression != null)
                _BarreProgression(progression: progression),

              // ── Barre actions secondaires ────────────
              _BarreActions(
                doc: doc,
                peutEpingler: peutEpingler,
                onLire: () => _ouvrirViewer(context),
                onCommenter: () => _ouvrirCommentaires(context),
                onEpingler: () => provider.basculerEpingle(doc),
              ),
            ],
          ),
        );
      },
    );
  }

  void _ouvrirViewer(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => DocumentViewerScreen(doc: doc)),
    );
  }

  void _ouvrirCommentaires(BuildContext context) {
    DocumentCommentairesSheet.afficher(context, doc);
  }

  void _ouvrir(String chemin) => OpenFile.open(chemin);

  String _formatDate(DateTime date) => '${date.day}/${date.month}/${date.year}';
}

// ═══════════════════════════════════════════════════════════════
// BARRE D'ACTIONS SECONDAIRES
// ═══════════════════════════════════════════════════════════════
class _BarreActions extends StatelessWidget {
  final DocumentModel doc;
  final VoidCallback onLire;
  final VoidCallback onCommenter;
  final bool peutEpingler;
  final VoidCallback onEpingler;
  const _BarreActions({
    required this.doc,
    required this.onLire,
    required this.onCommenter,
    required this.peutEpingler,
    required this.onEpingler,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: KademiColors.separateur, width: 0.8),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: _BoutonSecondaire(
              icone: Icons.menu_book_rounded,
              label: 'Lire',
              couleur: KademiColors.bleuProfond,
              onTap: onLire,
              bordureDroite: true,
            ),
          ),
          Expanded(
            child: _BoutonSecondaire(
              icone: Icons.chat_bubble_outline_rounded,
              label: doc.commentairesCount > 0
                  ? 'Commenter (${doc.commentairesCount})'
                  : 'Commenter',
              couleur: KademiColors.bleuMoyen,
              onTap: onCommenter,
              bordureDroite: false,
            ),
          ),
          // Épingler — délégué seulement
          if (peutEpingler)
            Expanded(
              child: _BoutonSecondaire(
                icone: doc.epingle
                    ? Icons.push_pin_rounded
                    : Icons.push_pin_outlined,
                label: doc.epingle ? 'Désépingler' : 'Épingler',
                couleur: doc.epingle
                    ? KademiColors.orDelegue
                    : KademiColors.texteSecondaire,
                onTap: onEpingler,
                bordureDroite: false,
              ),
            ),
        ],
      ),
    );
  }
}

// ── Bandeau doré en haut de la card si épinglé ───────────────
class _BandeauEpingle extends StatelessWidget {
  const _BandeauEpingle();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: KademiColors.orDelegue.withOpacity(0.1),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Row(
        children: const [
          Icon(Icons.push_pin_rounded, size: 12, color: KademiColors.orDelegue),
          SizedBox(width: 5),
          Text(
            'Épinglé par le délégué',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: KademiColors.orDelegue,
            ),
          ),
        ],
      ),
    );
  }
}

class _BoutonSecondaire extends StatelessWidget {
  final IconData icone;
  final String label;
  final Color couleur;
  final VoidCallback onTap;
  final bool bordureDroite;

  const _BoutonSecondaire({
    required this.icone,
    required this.label,
    required this.couleur,
    required this.onTap,
    required this.bordureDroite,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          border: bordureDroite
              ? const Border(
                  right: BorderSide(color: KademiColors.separateur, width: 0.8),
                )
              : null,
        ),
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icone, size: 15, color: couleur),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: couleur,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// WIDGETS INCHANGÉS
// ═══════════════════════════════════════════════════════════════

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
        color: (config['couleur'] as Color).withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            config['icone'] as IconData,
            color: config['couleur'] as Color,
            size: 20,
          ),
          Text(
            config['label'] as String,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 8,
              fontWeight: FontWeight.w700,
              color: config['couleur'] as Color,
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

    if (doc.estTelecharge) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _IconBtn(
            icon: Icons.open_in_new_rounded,
            couleur: KademiColors.bleuProfond,
            onTap: onOuvrir,
          ),
          const SizedBox(width: 4),
          _IconBtn(
            icon: Icons.delete_outline_rounded,
            couleur: KademiColors.erreur,
            onTap: () => _confirmerSuppression(context),
          ),
        ],
      );
    }

    return GestureDetector(
      onTap: onTelecharger,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: KademiColors.bleuProfond.withOpacity(0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: KademiColors.bleuProfond.withOpacity(0.2)),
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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

class _BarreProgression extends StatelessWidget {
  final double progression;
  const _BarreProgression({required this.progression});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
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
