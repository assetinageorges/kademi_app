// views/profile/widgets/profile_stats_bar.dart
import 'package:flutter/material.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';

class ProfileStatsBar extends StatelessWidget {
  final String nbPublications;
  final String universite;
  final String departement;

  const ProfileStatsBar({
    super.key,
    required this.nbPublications,
    required this.universite,
    required this.departement,
  });

  @override
  Widget build(BuildContext context) {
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
          Expanded(
            child: _StatItem(
              valeur: nbPublications,
              label: 'Publications',
              icon: Icons.article_rounded,
              couleur: KademiColors.bleuProfond,
            ),
          ),
          _Separateur(),
          Expanded(
            child: _StatItem(
              valeur: universite,
              label: 'Université',
              icon: Icons.account_balance_rounded,
              couleur: KademiColors.bleuCyan,
            ),
          ),
          _Separateur(),
          Expanded(
            child: _StatItem(
              valeur: departement,
              label: 'Département',
              icon: Icons.schema_rounded,
              couleur: const Color(0xFF7C3AED),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String valeur;
  final String label;
  final IconData icon;
  final Color couleur;

  const _StatItem({
    required this.valeur,
    required this.label,
    required this.icon,
    required this.couleur,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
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
    );
  }
}

class _Separateur extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 0.8,
      height: 40,
      color: KademiColors.separateur,
    );
  }
}