// lib/views/profile/devenir_annonceur_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/modeles/user_model.dart';
import 'package:kademi_app/data/providers/auth_provider.dart';
import 'package:kademi_app/data/services/badge_service.dart';
import 'package:provider/provider.dart';

// ─── Textes (centralisés : relecture ux-copy et i18n futurs) ─────────────
abstract final class _T {
  static const titreEcran = 'Devenir Annonceur';
  static const heroTitre = 'Guide les étudiants de ton campus';
  static const heroTexte =
      'Les Annonceurs créent des Repères : des canaux fiables pour partager '
      'les infos d\'inscription, l\'entraide et l\'orientation.';
  static const garanties = [
    (Icons.verified_user_rounded, 'Ta demande est lue par l\'équipe Kademi.'),
    (
      Icons.groups_rounded,
      'Tu choisis qui peut voir et rejoindre chacun de tes Repères.',
    ),
    (
      Icons.notifications_active_rounded,
      'Tu es prévenu(e) dès que ta demande est traitée.',
    ),
  ];

  static const porteeTitre = 'Qui veux-tu accompagner ?';
  static const porteeSousTitre =
      'Choisis le public le plus large que tu souhaites atteindre. '
      'À la création de chaque Repère, tu pourras toujours cibler plus petit.';
  static const porteeErreur = 'Choisis le public que tu veux accompagner.';

  static const motivationTitre = 'Parle-nous de ton projet';
  static const motivationAide =
      'Ex : j\'aide les L1 de biologie à s\'orienter et à retrouver les '
      'infos d\'inscription.';
  static const motivationVide =
      'Explique-nous ce que tu veux faire en tant qu\'Annonceur.';

  static const charte =
      'Je m\'engage à ne partager que des informations exactes et utiles '
      'aux étudiants.';
  static const charteErreur = 'Coche cette case pour pouvoir envoyer ta demande.';

  static const envoyer = 'Envoyer ma demande';
}

// ─── Portées proposées à un Annonceur ────────────────────────────────────
const _porteesProposees = [
  PorteeDiffusion.promotion,
  PorteeDiffusion.parcours,
  PorteeDiffusion.faculte,
  PorteeDiffusion.general,
];

extension _PorteeAnnonceur on PorteeDiffusion {
  String get libelleChip => switch (this) {
    PorteeDiffusion.promotion => 'Ma promotion',
    PorteeDiffusion.parcours => 'Ma filière',
    PorteeDiffusion.faculte => 'Ma faculté',
    PorteeDiffusion.general => 'Toute l\'université',
    PorteeDiffusion.interUniversitaire => 'Plusieurs universités',
  };

  IconData get icone => switch (this) {
    PorteeDiffusion.promotion => Icons.school_rounded,
    PorteeDiffusion.parcours => Icons.account_tree_rounded,
    PorteeDiffusion.faculte => Icons.apartment_rounded,
    PorteeDiffusion.general => Icons.location_city_rounded,
    PorteeDiffusion.interUniversitaire => Icons.hub_rounded,
  };

  String get explication => switch (this) {
    PorteeDiffusion.promotion =>
      'Tes Repères s\'adressent aux étudiants de ton année, par exemple '
          'L2 Biologie. Idéal pour un soutien très ciblé.',
    PorteeDiffusion.parcours =>
      'Tes Repères s\'adressent à toute ta filière, de la L1 au Master. '
          'Idéal pour des conseils d\'orientation.',
    PorteeDiffusion.faculte =>
      'Tes Repères s\'adressent à tous les étudiants de ta faculté. '
          'Idéal pour les informations d\'inscription ou de calendrier.',
    PorteeDiffusion.general =>
      'Tes Repères peuvent atteindre toute l\'université. Cette portée est '
          'accordée après une vérification renforcée par l\'équipe Kademi.',
    PorteeDiffusion.interUniversitaire =>
      'Réservé aux partenaires institutionnels.',
  };
}

// ─── Écran ───────────────────────────────────────────────────────────────
class DevenirAnnonceurScreen extends StatefulWidget {
  const DevenirAnnonceurScreen({super.key, this.service});

  /// Injectable pour les tests.
  final BadgeService? service;

  @override
  State<DevenirAnnonceurScreen> createState() => _DevenirAnnonceurScreenState();
}

class _DevenirAnnonceurScreenState extends State<DevenirAnnonceurScreen> {
  late final BadgeService _service = widget.service ?? BadgeService();
  final _formKey = GlobalKey<FormState>();
  final _motivCtrl = TextEditingController();

  EtatAnnonceur? _etat;
  bool _chargement = true;
  String? _erreurChargement;

  PorteeDiffusion? _portee;
  bool _charte = false;
  bool _afficherErreurs = false;
  bool _envoi = false;
  bool _succes = false;

  bool get _dirty =>
      !_succes &&
      (_motivCtrl.text.trim().isNotEmpty || _portee != null || _charte);

  @override
  void initState() {
    super.initState();
    _charger();
  }

  @override
  void dispose() {
    _motivCtrl.dispose();
    super.dispose();
  }

  Future<void> _charger() async {
    final userId = context.read<AuthProvider>().currentUser?.id;
    if (userId == null) {
      setState(() {
        _chargement = false;
        _erreurChargement = 'Ta session a expiré. Reconnecte-toi pour continuer.';
      });
      return;
    }

    setState(() {
      _chargement = true;
      _erreurChargement = null;
    });

    try {
      final etat = await _service.chargerEtatAnnonceur(userId);
      if (!mounted) return;
      setState(() {
        _etat = etat;
        _chargement = false;
      });
    } on BadgeException catch (e) {
      if (!mounted) return;
      setState(() {
        _erreurChargement = e.message;
        _chargement = false;
      });
    }
  }

  String? _validerMotivation(String? valeur) {
    final n = (valeur ?? '').trim().length;
    if (n == 0) return _T.motivationVide;
    if (n < BadgeService.motivationMin) {
      final reste = BadgeService.motivationMin - n;
      return 'Encore $reste caractère${reste > 1 ? 's' : ''} pour que nous '
          'comprenions ton projet.';
    }
    return null;
  }

  Future<void> _envoyer() async {
    FocusScope.of(context).unfocus();
    setState(() => _afficherErreurs = true);

    final formulaireOk = _formKey.currentState?.validate() ?? false;
    final portee = _portee;
    if (!formulaireOk || portee == null || !_charte) {
      HapticFeedback.lightImpact();
      return;
    }

    final userId = context.read<AuthProvider>().currentUser?.id;
    if (userId == null) return;

    setState(() => _envoi = true);
    try {
      await _service.soumettreDemandeAnnonceur(
        userId: userId,
        portee: portee,
        motivation: _motivCtrl.text,
      );
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      setState(() {
        _envoi = false;
        _succes = true;
      });
    } on BadgeException catch (e) {
      if (!mounted) return;
      setState(() => _envoi = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              e.message,
              style: const TextStyle(fontFamily: 'Poppins'),
            ),
            backgroundColor: KademiColors.erreur,
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  Future<bool> _confirmerAbandon() async {
    final quitter = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Abandonner la demande ?',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
        content: const Text(
          'Ce que tu as saisi sera perdu.',
          style: TextStyle(fontFamily: 'Poppins', fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'Continuer',
              style: TextStyle(fontFamily: 'Poppins'),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Abandonner',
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
    return quitter ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final quitter = await _confirmerAbandon();
        if (quitter && mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        backgroundColor: KademiColors.fondGeneral,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          scrolledUnderElevation: 0,
          iconTheme: const IconThemeData(color: KademiColors.bleuProfond),
          title: const Text(
            _T.titreEcran,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: KademiColors.textePrincipal,
            ),
          ),
        ),
        body: SafeArea(child: _corps()),
      ),
    );
  }

  Widget _corps() {
    if (_chargement) {
      return Center(
        child: Semantics(
          label: 'Chargement de ta demande',
          child: const CircularProgressIndicator(
            color: KademiColors.bleuProfond,
            strokeWidth: 2.5,
          ),
        ),
      );
    }

    if (_erreurChargement != null) {
      return _EtatInfo(
        icone: Icons.cloud_off_rounded,
        couleur: KademiColors.texteSecondaire,
        titre: 'Connexion impossible',
        message: _erreurChargement!,
        libelleAction: 'Réessayer',
        onAction: _charger,
      );
    }

    if (_succes) {
      return Semantics(
        liveRegion: true,
        child: _EtatInfo(
          icone: Icons.check_circle_rounded,
          couleur: const Color(0xFF047857),
          titre: 'Demande envoyée',
          message:
              'Nous l\'examinons dans les meilleurs délais. Tu recevras une '
              'notification dès qu\'elle est traitée.',
          libelleAction: 'Terminé',
          onAction: () => Navigator.of(context).pop(),
        ),
      );
    }

    final etat = _etat;
    if (etat == null) return const SizedBox.shrink();

    if (etat.estAnnonceur) {
      return _EtatInfo(
        icone: Icons.verified_rounded,
        couleur: const Color(0xFF047857),
        titre: 'Tu es déjà Annonceur',
        message: 'Tu peux créer tes Repères depuis la page Messages.',
        libelleAction: 'Retour',
        onAction: () => Navigator.of(context).pop(),
      );
    }

    final derniere = etat.derniereDemande;
    if (derniere != null && derniere.enCours) {
      return _EtatInfo(
        icone: Icons.hourglass_top_rounded,
        couleur: KademiColors.bleuProfond,
        titre: 'Demande en cours d\'examen',
        message:
            'Envoyée le ${_date(derniere.createdAt)}. Inutile d\'en renvoyer '
            'une : nous te prévenons dès qu\'elle est traitée.',
        libelleAction: 'Retour',
        onAction: () => Navigator.of(context).pop(),
      );
    }

    return _formulaire(derniere);
  }

  String _date(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  Widget _formulaire(DemandeBadge? derniere) {
    final porteeEnErreur = _afficherErreurs && _portee == null;
    final charteEnErreur = _afficherErreurs && !_charte;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: [
              const _Hero(),
              if (derniere != null && derniere.rejetee) ...[
                const SizedBox(height: 16),
                _BandeauRejet(motif: derniere.motifRejet),
              ],
              const SizedBox(height: 28),

              // ── Portée ─────────────────────────────────────
              const _TitreSection(
                titre: _T.porteeTitre,
                sousTitre: _T.porteeSousTitre,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _porteesProposees.map((p) {
                  final selectionnee = _portee == p;
                  return ChoiceChip(
                    avatar: Icon(
                      p.icone,
                      size: 18,
                      color: selectionnee
                          ? Colors.white
                          : KademiColors.bleuProfond,
                    ),
                    label: Text(p.libelleChip),
                    selected: selectionnee,
                    showCheckmark: false,
                    onSelected: _envoi
                        ? null
                        : (_) => setState(() => _portee = p),
                    labelStyle: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: selectionnee
                          ? Colors.white
                          : KademiColors.textePrincipal,
                    ),
                    selectedColor: KademiColors.bleuProfond,
                    backgroundColor: KademiColors.fondChamp,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    shape: const StadiumBorder(),
                    side: BorderSide(
                      color: porteeEnErreur
                          ? KademiColors.erreur
                          : selectionnee
                          ? KademiColors.bleuProfond
                          : KademiColors.separateur,
                    ),
                  );
                }).toList(),
              ),
              if (porteeEnErreur) ...[
                const SizedBox(height: 8),
                const _MessageErreur(texte: _T.porteeErreur),
              ],
              Semantics(
                liveRegion: true,
                child: AnimatedSize(
                  duration: const Duration(milliseconds: 200),
                  alignment: Alignment.topCenter,
                  child: _portee == null
                      ? const SizedBox(width: double.infinity)
                      : Container(
                          key: ValueKey(_portee),
                          width: double.infinity,
                          margin: const EdgeInsets.only(top: 12),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: KademiColors.bleuProfond.withValues(
                              alpha: 0.06,
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _portee!.explication,
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 12.5,
                              height: 1.5,
                              color: KademiColors.textePrincipal,
                            ),
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 28),

              // ── Motivation ─────────────────────────────────
              const _TitreSection(
                titre: _T.motivationTitre,
                sousTitre: _T.motivationAide,
              ),
              const SizedBox(height: 12),
              Form(
                key: _formKey,
                child: TextFormField(
                  controller: _motivCtrl,
                  enabled: !_envoi,
                  maxLines: 5,
                  minLines: 4,
                  maxLength: BadgeService.motivationMax,
                  keyboardType: TextInputType.multiline,
                  textCapitalization: TextCapitalization.sentences,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  validator: _validerMotivation,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(fontFamily: 'Poppins', fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Décris ce que tu veux partager et à qui…',
                    hintStyle: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      color: KademiColors.texteSecondaire,
                    ),
                    errorStyle: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      color: KademiColors.erreur,
                    ),
                    filled: true,
                    fillColor: KademiColors.fondChamp,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: KademiColors.bleuProfond,
                        width: 1.5,
                      ),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: KademiColors.erreur,
                        width: 1.5,
                      ),
                    ),
                    focusedErrorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: KademiColors.erreur,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // ── Charte ─────────────────────────────────────
              CheckboxListTile(
                value: _charte,
                onChanged: _envoi
                    ? null
                    : (v) => setState(() => _charte = v ?? false),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: KademiColors.bleuProfond,
                title: const Text(
                  _T.charte,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13,
                    height: 1.4,
                    color: KademiColors.textePrincipal,
                  ),
                ),
              ),
              if (charteEnErreur) const _MessageErreur(texte: _T.charteErreur),
            ],
          ),
        ),
        _BarreAction(envoi: _envoi, onEnvoyer: _envoyer),
      ],
    );
  }
}

// ─── Sous-widgets ────────────────────────────────────────────────────────
class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: KademiColors.bleuProfond.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.campaign_rounded,
              color: KademiColors.bleuProfond,
              size: 28,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Semantics(
          header: true,
          child: const Text(
            _T.heroTitre,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 20,
              fontWeight: FontWeight.w700,
              height: 1.3,
              color: KademiColors.textePrincipal,
            ),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          _T.heroTexte,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 13.5,
            height: 1.55,
            color: KademiColors.texteSecondaire,
          ),
        ),
        const SizedBox(height: 16),
        for (final (icone, texte) in _T.garanties)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Icon(icone, size: 20, color: KademiColors.bleuProfond),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    texte,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      height: 1.45,
                      color: KademiColors.textePrincipal,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _TitreSection extends StatelessWidget {
  const _TitreSection({required this.titre, required this.sousTitre});

  final String titre;
  final String sousTitre;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            titre,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: KademiColors.textePrincipal,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          sousTitre,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 12.5,
            height: 1.5,
            color: KademiColors.texteSecondaire,
          ),
        ),
      ],
    );
  }
}

class _MessageErreur extends StatelessWidget {
  const _MessageErreur({required this.texte});

  final String texte;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Row(
        children: [
          const ExcludeSemantics(
            child: Icon(
              Icons.error_outline_rounded,
              size: 16,
              color: KademiColors.erreur,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              texte,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                color: KademiColors.erreur,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BandeauRejet extends StatelessWidget {
  const _BandeauRejet({required this.motif});

  final String? motif;

  @override
  Widget build(BuildContext context) {
    final detail = (motif == null || motif!.trim().isEmpty)
        ? 'Aucun motif n\'a été précisé.'
        : motif!.trim();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: KademiColors.erreur.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: KademiColors.erreur.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ta dernière demande n\'a pas été retenue',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: KademiColors.textePrincipal,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            detail,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12.5,
              height: 1.45,
              color: KademiColors.textePrincipal,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Tu peux en envoyer une nouvelle en précisant davantage ton projet.',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12.5,
              height: 1.45,
              color: KademiColors.texteSecondaire,
            ),
          ),
        ],
      ),
    );
  }
}

class _BarreAction extends StatelessWidget {
  const _BarreAction({required this.envoi, required this.onEnvoyer});

  final bool envoi;
  final VoidCallback onEnvoyer;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: KademiColors.separateur)),
      ),
      child: SizedBox(
        width: double.infinity,
        height: 52,
        child: Semantics(
          button: true,
          label: envoi ? 'Envoi de ta demande en cours' : _T.envoyer,
          excludeSemantics: true,
          child: FilledButton(
            onPressed: envoi ? null : onEnvoyer,
            style: FilledButton.styleFrom(
              backgroundColor: KademiColors.bleuProfond,
              disabledBackgroundColor: KademiColors.bleuProfond.withValues(
                alpha: 0.6,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: envoi
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.5,
                    ),
                  )
                : const Text(
                    _T.envoyer,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _EtatInfo extends StatelessWidget {
  const _EtatInfo({
    required this.icone,
    required this.couleur,
    required this.titre,
    required this.message,
    required this.libelleAction,
    required this.onAction,
  });

  final IconData icone;
  final Color couleur;
  final String titre;
  final String message;
  final String libelleAction;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(child: Icon(icone, size: 64, color: couleur)),
            const SizedBox(height: 18),
            Semantics(
              header: true,
              child: Text(
                titre,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: KademiColors.textePrincipal,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13.5,
                height: 1.55,
                color: KademiColors.texteSecondaire,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 48,
              child: FilledButton(
                onPressed: onAction,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(160, 48),
                  backgroundColor: KademiColors.bleuProfond,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  libelleAction,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}