// lib/views/profile/completer_profil_screen.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/providers/auth_provider.dart';
import 'package:kademi_app/data/providers/rattachement_provider.dart';
import 'package:kademi_app/data/services/rattachement_service.dart';
import 'package:provider/provider.dart';

import 'widgets/champs_hierarchie.dart';
import 'widgets/message_etat.dart';
import 'widgets/selecteur_hierarchie.dart';

/// Renvoie `true` à l'écran précédent quand le parcours est enregistré.
class CompleterProfilScreen extends StatefulWidget {
  const CompleterProfilScreen({super.key, this.service});

  /// Injectable pour les tests.
  final RattachementService? service;

  @override
  State<CompleterProfilScreen> createState() => _CompleterProfilScreenState();
}

class _CompleterProfilScreenState extends State<CompleterProfilScreen> {
  late final RattachementProvider _provider = RattachementProvider(
    service: widget.service,
  );
  String? _userId;

  @override
  void initState() {
    super.initState();
    _userId = context.read<AuthProvider>().currentUser?.id;
    final id = _userId;
    if (id != null) _provider.initialiser(id);
  }

  @override
  void dispose() {
    _provider.dispose();
    super.dispose();
  }

  Future<void> _enregistrer() async {
    final id = _userId;
    if (id == null) return;
    // Tout ce qui dépend du context est capturé avant l'await.
    final messager = ScaffoldMessenger.of(context);
    final navigateur = Navigator.of(context);
    final auth = context.read<AuthProvider>();

    final ok = await _provider.enregistrer(id);
    if (!mounted) return;
    if (!ok) {
      HapticFeedback.lightImpact();
      return; // le message d'erreur est affiché dans l'écran
    }
    unawaited(auth.reessayerConnexion()); // relit le profil en mémoire
    messager.showSnackBar(
      const SnackBar(
        content: Text(
          'Parcours enregistré.',
          style: TextStyle(fontFamily: 'Poppins'),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
    navigateur.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KademiColors.fondGeneral,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: const IconThemeData(color: KademiColors.bleuProfond),
        title: const Text(
          'Mon parcours académique',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: KademiColors.textePrincipal,
          ),
        ),
      ),
      body: SafeArea(
        child: ChangeNotifierProvider<RattachementProvider>.value(
          value: _provider,
          child: Consumer<RattachementProvider>(
            builder: (context, p, _) => _corps(p),
          ),
        ),
      ),
    );
  }

  Widget _corps(RattachementProvider p) {
    if (_userId == null) {
      return const MessageEtat(
        'Ta session a expiré. Reconnecte-toi pour continuer.',
      );
    }
    if (p.initialisation) {
      return Center(
        child: Semantics(
          label: 'Chargement de ton parcours',
          child: const CircularProgressIndicator(
            color: KademiColors.bleuProfond,
            strokeWidth: 2.5,
          ),
        ),
      );
    }
    if (p.erreurInit != null) {
      return MessageEtat(
        p.erreurInit!,
        libelleAction: 'Réessayer',
        onAction: () => _provider.initialiser(_userId!),
      );
    }

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            children: [
              const Text(
                'Indique où tu étudies : Kademi te proposera les communautés '
                'de ta promotion, de ta filière et de ta faculté.',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13.5,
                  height: 1.55,
                  color: KademiColors.texteSecondaire,
                ),
              ),
              const SizedBox(height: 20),
              for (final c in champsHierarchie) ...[
                SelecteurHierarchie(
                  libelle: c.libelle,
                  indice: c.indice,
                  indiceInactif: c.inactif,
                  messageVide: c.vide,
                  options: p.options(c.niveau),
                  valeur: p.choix(c.niveau),
                  actif: p.actif(c.niveau),
                  chargement: p.enChargement(c.niveau),
                  onChanged: (id) => _provider.choisir(c.niveau, id),
                ),
                const SizedBox(height: 16),
              ],
              if (p.erreurAction != null)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    p.erreurAction!,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12.5,
                      color: KademiColors.erreur,
                    ),
                  ),
                ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: KademiColors.separateur)),
          ),
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              onPressed: (p.complet && !p.enregistrement) ? _enregistrer : null,
              style: FilledButton.styleFrom(
                backgroundColor: KademiColors.bleuProfond,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: p.enregistrement
                  ? Semantics(
                      label: 'Enregistrement en cours',
                      child: const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2.5,
                        ),
                      ),
                    )
                  : const Text(
                      'Enregistrer mon parcours',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}