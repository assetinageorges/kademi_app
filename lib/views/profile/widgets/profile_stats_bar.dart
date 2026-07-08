// views/profile/widgets/profile_stats_bar.dart
import 'package:flutter/material.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/providers/suivi_provider.dart';
import 'package:provider/provider.dart';

class ProfileStatsBar extends StatefulWidget {
  final String nbPublications;
  final String userId;

  const ProfileStatsBar({
    super.key,
    required this.nbPublications,
    required this.userId,
  });

  @override
  State<ProfileStatsBar> createState() => _ProfileStatsBarState();
}

class _ProfileStatsBarState extends State<ProfileStatsBar> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<SuiviProvider>();
      provider.chargerAbonnes(widget.userId);
      provider.chargerAbonnements(widget.userId);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<SuiviProvider>(
      builder: (context, suivi, _) {
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: KademiColors.separateur, width: 0.8),
            boxShadow: const [
              BoxShadow(
                color: Color(0x06012169),
                blurRadius: 10,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              // Publications
              Expanded(
                child: _StatItem(
                  valeur: widget.nbPublications,
                  label: 'Publications',
                  icon: Icons.article_rounded,
                  couleur: KademiColors.bleuProfond,
                  onTap: null,
                ),
              ),
              _Separateur(),

              // Abonnés
              Expanded(
                child: _StatItem(
                  valeur: suivi.chargementAbonnes ? '...' : '${suivi.nombreAbonnes}',
                  label: 'Abonnés',
                  icon: Icons.people_rounded,
                  couleur: KademiColors.bleuCyan,
                  onTap: () => _afficherListe(
                    context,
                    titre: 'Abonnés',
                    liste: suivi.abonnes
                        .map(
                          (s) => _ItemProfil(
                            nom: s.profilAssocie?.nom ?? 'Étudiant',
                            photoUrl: s.profilAssocie?.photoUrl,
                            niveau: s.profilAssocie?.niveau,
                            university: s.profilAssocie?.university,
                          ),
                        )
                        .toList(),
                  ),
                ),
              ),
              _Separateur(),

              // Abonnements
              Expanded(
                child: _StatItem(
                  valeur: suivi.chargementAbonnements ? '...' : '${suivi.nombreAbonnements}',
                  label: 'Abonnements',
                  icon: Icons.person_add_rounded,
                  couleur: const Color(0xFF7C3AED),
                  onTap: () => _afficherListe(
                    context,
                    titre: 'Abonnements',
                    liste: suivi.abonnements
                        .map(
                          (s) => _ItemProfil(
                            nom: s.profilAssocie?.nom ?? 'Étudiant',
                            photoUrl: s.profilAssocie?.photoUrl,
                            niveau: s.profilAssocie?.niveau,
                            university: s.profilAssocie?.university,
                          ),
                        )
                        .toList(),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _afficherListe(
    BuildContext context, {
    required String titre,
    required List<_ItemProfil> liste,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _ListeSuivisSheet(titre: titre, liste: liste),
    );
  }
}

// ─── Liste abonnés/abonnements en bottom sheet ────────────────
class _ListeSuivisSheet extends StatelessWidget {
  final String titre;
  final List<_ItemProfil> liste;

  const _ListeSuivisSheet({required this.titre, required this.liste});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.6,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 8),
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: KademiColors.separateur,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Text(
              titre,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: KademiColors.textePrincipal,
              ),
            ),
          ),
          const Divider(height: 1, color: KademiColors.separateur),
          Expanded(
            child: liste.isEmpty
                ? Center(
                    child: Text(
                      'Aucun $titre pour l\'instant',
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 13,
                        color: KademiColors.texteSecondaire,
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: liste.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 14),
                    itemBuilder: (_, i) {
                      final item = liste[i];
                      final initiales = item.nom
                          .trim()
                          .split(' ')
                          .take(2)
                          .map((p) => p.isNotEmpty ? p[0] : '')
                          .join()
                          .toUpperCase();

                      // Concaténation propre du niveau et de l'université
                      final hasSub = item.niveau != null || item.university != null;
                      final String sousTitre = [
                        if (item.niveau != null) item.niveau,
                        if (item.university != null) item.university
                      ].join(' • ');

                      return Row(
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: KademiColors.bleuProfond,
                            backgroundImage: item.photoUrl != null
                                ? NetworkImage(item.photoUrl!)
                                : null,
                            child: item.photoUrl == null
                                ? Text(
                                    initiales,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontFamily: 'Poppins',
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  )
                                : null,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  item.nom,
                                  style: const TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: KademiColors.textePrincipal,
                                  ),
                                ),
                                if (hasSub) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    sousTitre,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontFamily: 'Poppins',
                                      fontSize: 11,
                                      color: KademiColors.texteSecondaire,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _ItemProfil {
  final String nom;
  final String? photoUrl;
  final String? niveau;
  final String? university;
  const _ItemProfil({
    required this.nom,
    this.photoUrl,
    this.niveau,
    this.university,
  });
}

class _StatItem extends StatelessWidget {
  final String valeur;
  final String label;
  final IconData icon;
  final Color couleur;
  final VoidCallback? onTap; // 😉 Rendu fonctionnel via InkWell ci-dessous

  const _StatItem({
    required this.valeur,
    required this.label,
    required this.icon,
    required this.couleur,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      highlightColor: couleur.withOpacity(0.05),
      splashColor: couleur.withOpacity(0.1),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: couleur.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 16, color: couleur, applyTextScaling: false),
            ),
            const SizedBox(height: 6),
            Text(
              valeur,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: KademiColors.textePrincipal,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 10,
                color: KademiColors.texteSecondaire,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _Separateur extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(width: 0.8, height: 40, color: KademiColors.separateur);
  }
}