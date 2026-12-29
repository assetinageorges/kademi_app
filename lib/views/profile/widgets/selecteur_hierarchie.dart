// lib/views/profile/widgets/selecteur_hierarchie.dart
import 'package:flutter/material.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/services/rattachement_service.dart';

/// Un niveau de la hiérarchie (université, faculté, filière, promotion).
/// Le libellé est porté par le champ lui-même : lu par les lecteurs d'écran.
class SelecteurHierarchie extends StatelessWidget {
  const SelecteurHierarchie({
    super.key,
    required this.libelle,
    required this.indice,
    required this.indiceInactif,
    required this.messageVide,
    required this.options,
    required this.valeur,
    required this.onChanged,
    this.actif = true,
    this.chargement = false,
  });

  final String libelle;
  final String indice;
  final String indiceInactif;
  final String messageVide;
  final List<OptionHierarchie> options;
  final String? valeur;
  final ValueChanged<String> onChanged;
  final bool actif;
  final bool chargement;

  @override
  Widget build(BuildContext context) {
    final vide = actif && !chargement && options.isEmpty;
    final interactif = actif && !chargement && !vide;
    final valeurValide = options.any((o) => o.id == valeur) ? valeur : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InputDecorator(
          decoration: InputDecoration(
            labelText: libelle,
            floatingLabelBehavior: FloatingLabelBehavior.always,
            labelStyle: const TextStyle(
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w600,
              color: KademiColors.textePrincipal,
            ),
            filled: true,
            fillColor: KademiColors.fondChamp,
            enabled: interactif,
            contentPadding: const EdgeInsets.fromLTRB(14, 16, 8, 8),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            suffixIcon: chargement
                ? const Padding(
                    padding: EdgeInsets.all(14),
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: KademiColors.bleuProfond,
                      ),
                    ),
                  )
                : null,
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: valeurValide,
              borderRadius: BorderRadius.circular(12),
              dropdownColor: Colors.white,
              hint: Text(
                actif ? indice : indiceInactif,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13.5,
                  color: KademiColors.texteSecondaire,
                ),
              ),
              items: options
                  .map(
                    (o) => DropdownMenuItem(
                      value: o.id,
                      child: Text(
                        o.libelle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 13.5,
                          color: KademiColors.textePrincipal,
                        ),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: interactif
                  ? (v) {
                      if (v != null) onChanged(v);
                    }
                  : null,
            ),
          ),
        ),
        if (vide)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Text(
              messageVide,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                height: 1.4,
                color: KademiColors.texteSecondaire,
              ),
            ),
          ),
      ],
    );
  }
}