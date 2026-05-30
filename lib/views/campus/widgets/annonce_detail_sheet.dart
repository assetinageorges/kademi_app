// lib/views/campus/widgets/annonce_detail_sheet.dart
import 'package:flutter/material.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/modeles/annonce_model.dart';
import 'package:kademi_app/data/providers/campus_provider.dart';
import 'package:provider/provider.dart';

class AnnonceDetailSheet extends StatefulWidget {
  final AnnonceModel annonce;

  const AnnonceDetailSheet({super.key, required this.annonce});

  static void afficher(BuildContext context, AnnonceModel annonce) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AnnonceDetailSheet(annonce: annonce),
    );
    // Marquer comme vue
    context.read<CampusProvider>().marquerAnnonceVue(annonce.id);
  }

  @override
  State<AnnonceDetailSheet> createState() => _AnnonceDetailSheetState();
}

class _AnnonceDetailSheetState extends State<AnnonceDetailSheet> {
  late final Map<String, dynamic> _config;

  @override
  void initState() {
    super.initState();
    _config = _configType(widget.annonce.type);
  }

  @override
  Widget build(BuildContext context) {
    final annonce = widget.annonce;

    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (_, scrollController) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            // Poignée
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: KademiColors.separateur,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),

            // Badge type
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: _config['couleur'],
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _config['icone'],
                          size: 12,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          _config['label'],
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Text(
                    _formatTemps(annonce.createdAt),
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      color: KademiColors.texteSecondaire,
                    ),
                  ),
                ],
              ),
            ),

            // Contenu scrollable
            Expanded(
              child: SingleChildScrollView(
                controller: scrollController,
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Titre
                    Text(
                      annonce.titre,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: KademiColors.textePrincipal,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Auteur
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: KademiColors.bleuProfond,
                          child: Text(
                            annonce.delegueNom
                                .substring(0, 2)
                                .toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  annonce.delegueNom,
                                  style: const TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: KademiColors.textePrincipal,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(Icons.verified_rounded,
                                    size: 14,
                                    color: Colors.amber.shade600),
                              ],
                            ),
                            const Text(
                              'Délégué de classe',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 11,
                                color: KademiColors.texteSecondaire,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),
                    const Divider(
                        color: KademiColors.separateur, height: 1),
                    const SizedBox(height: 20),

                    // Contenu
                    Text(
                      annonce.contenu,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 14,
                        height: 1.7,
                        color: KademiColors.textePrincipal,
                      ),
                    ),

                    // Pièce jointe
                    if (annonce.pieceJointeUrl != null) ...[
                      const SizedBox(height: 20),
                      _PieceJointe(url: annonce.pieceJointeUrl!),
                    ],

                    const SizedBox(height: 20),

                    // Stats vus
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: KademiColors.fondChamp,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.remove_red_eye_outlined,
                            size: 16,
                            color: KademiColors.texteSecondaire,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Vu par ${annonce.vusCount ?? 0} étudiant${(annonce.vusCount ?? 0) > 1 ? 's' : ''}',
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 12,
                              color: KademiColors.texteSecondaire,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Map<String, dynamic> _configType(TypeAnnonce type) {
    switch (type) {
      case TypeAnnonce.urgent:
        return {
          'couleur': const Color(0xFFDC2626),
          'icone': Icons.warning_amber_rounded,
          'label': 'URGENT',
        };
      case TypeAnnonce.document:
        return {
          'couleur': const Color(0xFF2563EB),
          'icone': Icons.description_rounded,
          'label': 'DOCUMENT',
        };
      case TypeAnnonce.rappel:
        return {
          'couleur': const Color(0xFFD97706),
          'icone': Icons.notifications_rounded,
          'label': 'RAPPEL',
        };
    }
  }

  String _formatTemps(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 60) return 'il y a ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'il y a ${diff.inHours}h';
    if (diff.inDays == 1) return 'hier';
    return '${date.day}/${date.month}/${date.year}';
  }
}

class _PieceJointe extends StatelessWidget {
  final String url;
  const _PieceJointe({required this.url});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: KademiColors.bleuProfond.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: KademiColors.bleuProfond.withOpacity(0.2),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: KademiColors.bleuProfond.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.insert_drive_file_rounded,
              color: KademiColors.bleuProfond,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Pièce jointe disponible',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: KademiColors.bleuProfond,
              ),
            ),
          ),
          const Icon(
            Icons.download_rounded,
            color: KademiColors.bleuProfond,
            size: 20,
          ),
        ],
      ),
    );
  }
}