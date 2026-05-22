// views/widgets-reutile/annonce_card.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/modeles/annonce_model.dart';

class AnnonceCard extends StatelessWidget {
  final AnnonceModel annonce;

  const AnnonceCard({super.key, required this.annonce});

  @override
  Widget build(BuildContext context) {
    final config = _configType(annonce.type);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: KademiColors.separateur, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Barre de couleur en haut ─────────────────
          Container(
            height: 3,
            decoration: BoxDecoration(
              color: config['couleur'],
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(16)),
            ),
          ),

          // ── Header coloré avec badge ─────────────────
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: config['bgHeader'],
              border: Border(
                  bottom: BorderSide(
                      color: config['borderHeader'], width: 0.5)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: config['couleur'],
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    config['label'],
                    style: const TextStyle(
                      fontFamily: "Poppins",
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  config['sousTitre'],
                  style: TextStyle(
                    fontFamily: "Poppins",
                    fontSize: 11,
                    color: config['texteHeader'],
                  ),
                ),
              ],
            ),
          ),

          // ── Corps ────────────────────────────────────
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Auteur
                Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: KademiColors.bleuProfond,
                      child: Text(
                        annonce.delegueNom.substring(0, 2).toUpperCase(),
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(annonce.delegueNom,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: KademiColors.bleuProfond,
                        )),
                    const SizedBox(width: 4),
                    Icon(Icons.verified,
                        size: 14, color: Colors.amber.shade600),
                    const Spacer(),
                    Text(
                      _formatTemps(annonce.createdAt),
                      style: const TextStyle(
                          fontFamily: "Poppins",
                          fontSize: 11,
                          color: KademiColors.bleuMoyen),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                // Titre
                Text(
                  annonce.titre,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: KademiColors.bleuProfond,
                  ),
                ),

                const SizedBox(height: 4),

                // Contenu
                Text(
                  annonce.contenu,
                  style: const TextStyle(
                    fontFamily: "Poppins",
                    fontSize: 12,
                    height: 1.55,
                    color: KademiColors.bleuMoyen,
                  ),
                ),

                // Pièce jointe
                if (annonce.pieceJointeUrl != null) ...[
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: () {},
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: KademiColors.fondGeneral,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: KademiColors.separateur, width: 0.5),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.insert_drive_file_outlined,
                              size: 16,
                              color: KademiColors.bleuCyan),
                          const SizedBox(width: 6),
                          const Text("Télécharger le fichier",
                              style: TextStyle(
                                  fontFamily: "Poppins",
                                  fontSize: 11,
                                  color: KademiColors.bleuCyan)),
                          const SizedBox(width: 6),
                          const Icon(Icons.download_outlined,
                              size: 14,
                              color: KademiColors.bleuCyan),
                        ],
                      ),
                    ),
                  ),
                ],

                // Vus par
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(Icons.remove_red_eye_outlined,
                        size: 14, color: KademiColors.bleuMoyen),
                    const SizedBox(width: 4),
                    Text(
                      "Vu par ${annonce.vusCount ?? 0} étudiants",
                      style: const TextStyle(
                          fontFamily: "Poppins",
                          fontSize: 11,
                          color: KademiColors.bleuMoyen),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Map<String, dynamic> _configType(TypeAnnonce type) {
    switch (type) {
      case TypeAnnonce.urgent:
        return {
          'couleur': const Color(0xFFE24B4A),
          'bgHeader': const Color(0xFFFEF2F2),
          'borderHeader': const Color(0xFFFECACA),
          'texteHeader': const Color(0xFF991B1B),
          'label': 'URGENT',
          'sousTitre': 'Concerne ta promotion',
        };
      case TypeAnnonce.document:
        return {
          'couleur': const Color(0xFF185FA5),
          'bgHeader': const Color(0xFFEFF6FF),
          'borderHeader': const Color(0xFFBFDBFE),
          'texteHeader': const Color(0xFF1E40AF),
          'label': 'DOCUMENT',
          'sousTitre': 'Fichier joint disponible',
        };
      case TypeAnnonce.rappel:
        return {
          'couleur': const Color(0xFFBA7517),
          'bgHeader': const Color(0xFFFFFBEB),
          'borderHeader': const Color(0xFFFDE68A),
          'texteHeader': const Color(0xFF92400E),
          'label': 'RAPPEL',
          'sousTitre': 'À ne pas oublier',
        };
    }
  }

  String _formatTemps(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 60) return "il y a ${diff.inMinutes} min";
    if (diff.inHours < 24) return "il y a ${diff.inHours}h";
    if (diff.inDays == 1) return "hier";
    return "il y a ${diff.inDays}j";
  }
}