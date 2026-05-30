// lib/views/campus/widgets/evenement_card.dart
import 'package:flutter/material.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/modeles/evenement_model.dart';

class EvenementCard extends StatelessWidget {
  final EvenementModel evenement;

  const EvenementCard({super.key, required this.evenement});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: KademiColors.separateur, width: 0.8),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06012169),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Affiche ──────────────────────────────────
          _Affiche(evenement: evenement),

          // ── Corps ────────────────────────────────────
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Titre
                Text(
                  evenement.titre,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: KademiColors.textePrincipal,
                  ),
                ),
                const SizedBox(height: 8),

                // Association
                Row(
                  children: [
                    CircleAvatar(
                      radius: 12,
                      backgroundColor: const Color(0xFF1D9E75),
                      child: Text(
                        evenement.associationNom
                            .substring(0, 1)
                            .toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      evenement.associationNom,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: KademiColors.texteSecondaire,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.verified_rounded,
                      size: 13,
                      color: Color(0xFF1D9E75),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Infos date + lieu
                _InfoRow(
                  icon: Icons.calendar_today_rounded,
                  texte: evenement.dateLisible,
                  couleur: KademiColors.bleuCyan,
                ),
                const SizedBox(height: 5),
                _InfoRow(
                  icon: Icons.access_time_rounded,
                  texte: evenement.heureLisible,
                  couleur: KademiColors.bleuProfond,
                ),
                const SizedBox(height: 5),
                _InfoRow(
                  icon: Icons.location_on_rounded,
                  texte: evenement.lieu,
                  couleur: KademiColors.erreur,
                ),

                if (evenement.description.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    evenement.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      height: 1.5,
                      color: KademiColors.texteSecondaire,
                    ),
                  ),
                ],

                const SizedBox(height: 14),

                // Bouton + compteur
                Row(
                  children: [
                    // Participants
                    Row(
                      children: [
                        const Icon(
                          Icons.people_rounded,
                          size: 15,
                          color: KademiColors.texteSecondaire,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${evenement.participantsCount} participant${evenement.participantsCount > 1 ? 's' : ''}',
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 12,
                            color: KademiColors.texteSecondaire,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),

                    // Bouton Je participe (non fonctionnel)
                    _BoutonParticipe(estAVenir: evenement.estAVenir),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Affiche de l'événement ───────────────────────────────────
class _Affiche extends StatelessWidget {
  final EvenementModel evenement;

  const _Affiche({required this.evenement});

  @override
  Widget build(BuildContext context) {
    // Badge "dans X jours"
    Widget? badge;
    if (evenement.estAVenir) {
      final jours = evenement.joursRestants;
      final texte = jours == 0
          ? "Aujourd'hui"
          : jours == 1
              ? 'Demain'
              : 'Dans $jours jours';
      badge = Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: jours <= 3
              ? KademiColors.erreur
              : KademiColors.bleuProfond,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          texte,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      );
    }

    if (evenement.afficheUrl != null) {
      return Stack(
        children: [
          ClipRRect(
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(18)),
            child: Image.network(
              evenement.afficheUrl!,
              width: double.infinity,
              height: 180,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _fondDegrade(),
              loadingBuilder: (_, child, progress) {
                if (progress == null) return child;
                return _fondDegrade();
              },
            ),
          ),
          if (badge != null)
            Positioned(top: 12, right: 12, child: badge),
        ],
      );
    }

    // Pas d'affiche → dégradé avec titre
    return Stack(
      children: [
        _fondDegrade(),
        if (badge != null) Positioned(top: 12, right: 12, child: badge),
      ],
    );
  }

  Widget _fondDegrade() {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
      child: Container(
        height: 110,
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF012169), Color(0xFF1A5276)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: Icon(
            Icons.celebration_rounded,
            size: 40,
            color: Colors.white.withOpacity(0.3),
          ),
        ),
      ),
    );
  }
}

// ─── Ligne d'info (icône + texte) ────────────────────────────
class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String texte;
  final Color couleur;

  const _InfoRow({
    required this.icon,
    required this.texte,
    required this.couleur,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 14, color: couleur),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            texte,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              color: KademiColors.textePrincipal,
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Bouton Je participe ──────────────────────────────────────
class _BoutonParticipe extends StatefulWidget {
  final bool estAVenir;
  const _BoutonParticipe({required this.estAVenir});

  @override
  State<_BoutonParticipe> createState() => _BoutonParticipeState();
}

class _BoutonParticipeState extends State<_BoutonParticipe> {
  bool _participe = false;

  @override
  Widget build(BuildContext context) {
    if (!widget.estAVenir) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: KademiColors.fondChamp,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Text(
          'Événement passé',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 11,
            color: KademiColors.texteSecondaire,
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: () => setState(() => _participe = !_participe),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: _participe
              ? const Color(0xFF059669)
              : KademiColors.bleuProfond,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: (_participe
                      ? const Color(0xFF059669)
                      : KademiColors.bleuProfond)
                  .withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _participe
                  ? Icons.check_circle_rounded
                  : Icons.add_circle_outline_rounded,
              size: 14,
              color: Colors.white,
            ),
            const SizedBox(width: 5),
            Text(
              _participe ? 'Inscrit !' : 'Je participe',
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}