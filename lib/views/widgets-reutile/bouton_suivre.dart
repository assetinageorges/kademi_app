// lib/views/widgets-reutile/bouton_suivre.dart
import 'package:flutter/material.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/providers/suivi_provider.dart';
import 'package:provider/provider.dart';

class BoutonSuivre extends StatefulWidget {
  final String cibleId;
  final bool compact; // true = icône seule, false = icône + texte

  const BoutonSuivre({
    super.key,
    required this.cibleId,
    this.compact = false,
  });

  @override
  State<BoutonSuivre> createState() => _BoutonSuivreState();
}

class _BoutonSuivreState extends State<BoutonSuivre> {
  bool _enCours = false;

  @override
  void initState() {
    super.initState();
    // Vérifier l'état initial depuis la base
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<SuiviProvider>().verifierSiAbonne(widget.cibleId);
      }
    });
  }

  Future<void> _basculer() async {
    if (_enCours) return;
    setState(() => _enCours = true);

    try {
      await context.read<SuiviProvider>().basculerSuivi(widget.cibleId);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Erreur : $e',
              style: const TextStyle(fontFamily: 'Poppins'),
            ),
            backgroundColor: KademiColors.erreur,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _enCours = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<SuiviProvider>(
      builder: (context, provider, _) {
        final estAbonne = provider.estAbonne(widget.cibleId);

        return GestureDetector(
          onTap: _enCours ? null : _basculer,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 38,
            padding: EdgeInsets.symmetric(
              horizontal: widget.compact ? 12 : 20,
            ),
            decoration: BoxDecoration(
              color: estAbonne
                  ? Colors.transparent
                  : KademiColors.bleuProfond,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: KademiColors.bleuProfond,
                width: 1.5,
              ),
            ),
            child: _enCours
                ? SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: estAbonne
                          ? KademiColors.bleuProfond
                          : Colors.white,
                    ),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        estAbonne
                            ? Icons.person_remove_rounded
                            : Icons.person_add_rounded,
                        size: 16,
                        color: estAbonne
                            ? KademiColors.bleuProfond
                            : Colors.white,
                      ),
                      if (!widget.compact) ...[
                        const SizedBox(width: 6),
                        Text(
                          estAbonne ? 'Abonné' : 'Suivre',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: estAbonne
                                ? KademiColors.bleuProfond
                                : Colors.white,
                          ),
                        ),
                      ],
                    ],
                  ),
          ),
        );
      },
    );
  }
}