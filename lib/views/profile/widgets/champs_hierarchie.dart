// lib/views/profile/widgets/champs_hierarchie.dart
import 'package:kademi_app/data/providers/rattachement_provider.dart';

/// Libellés et messages de chaque niveau de la hiérarchie (centralisés pour
/// la relecture de copy et une future traduction).
class ChampHierarchie {
  const ChampHierarchie(this.niveau, this.libelle, this.indice, this.inactif, this.vide);

  final NiveauHierarchie niveau;
  final String libelle;
  final String indice;
  final String inactif;
  final String vide;
}

const champsHierarchie = [
  ChampHierarchie(
    NiveauHierarchie.universite,
    'Université',
    'Choisis ton université',
    '',
    'Aucune université n\'est encore renseignée. Contacte l\'équipe Kademi.',
  ),
  ChampHierarchie(
    NiveauHierarchie.faculte,
    'Faculté',
    'Choisis ta faculté',
    'Choisis d\'abord ton université',
    'Aucune faculté n\'est encore renseignée pour cette université.',
  ),
  ChampHierarchie(
    NiveauHierarchie.departement,
    'Filière',
    'Choisis ta filière',
    'Choisis d\'abord ta faculté',
    'Aucune filière n\'est encore renseignée pour cette faculté.',
  ),
  ChampHierarchie(
    NiveauHierarchie.promotion,
    'Promotion',
    'Choisis ta promotion',
    'Choisis d\'abord ta filière',
    'Aucune promotion n\'est encore ouverte pour cette filière.',
  ),
];