// lib/views/widgets-reutile/creer_publication/widgets/sheet_annonce.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/modeles/annonce_model.dart';
import 'package:kademi_app/data/modeles/user_model.dart';
import 'package:kademi_app/data/services/mandat_service.dart';
import 'package:kademi_app/data/services/publication_service.dart';
import 'sheet_helpers.dart';

class SheetAnnonce extends StatefulWidget {
  final UserModel user;
  const SheetAnnonce({super.key, required this.user});

  @override
  State<SheetAnnonce> createState() => _SheetAnnonceState();
}

class _SheetAnnonceState extends State<SheetAnnonce> {
  final _titreCtrl = TextEditingController();
  final _contenuCtrl = TextEditingController();
  final _publicationService = PublicationService();
  final _mandatService = MandatService();

  TypeAnnonce _type = TypeAnnonce.rappel;
  bool _enChargement = false;

  List<MandatActif> _mandats = [];
  MandatActif? _mandatChoisi;
  bool _chargementMandats = true;
  String? _erreurMandats;

  bool get _peutPublier =>
      _mandatChoisi != null &&
      _titreCtrl.text.trim().isNotEmpty &&
      _contenuCtrl.text.trim().isNotEmpty &&
      !_enChargement;

  // Config visuelle par type d'annonce
  static const Map<TypeAnnonce, _TypeConfig> _configs = {
    TypeAnnonce.urgent: _TypeConfig(
      label: 'Urgent',
      icon: Icons.warning_amber_rounded,
      couleur: Color(0xFFDC2626),
      bg: Color(0xFFFEF2F2),
    ),
    TypeAnnonce.document: _TypeConfig(
      label: 'Document',
      icon: Icons.description_rounded,
      couleur: Color(0xFF2563EB),
      bg: Color(0xFFEFF6FF),
    ),
    TypeAnnonce.rappel: _TypeConfig(
      label: 'Rappel',
      icon: Icons.notifications_rounded,
      couleur: Color(0xFFD97706),
      bg: Color(0xFFFFFBEB),
    ),
  };

  @override
  void initState() {
    super.initState();
    _titreCtrl.addListener(() => setState(() {}));
    _contenuCtrl.addListener(() => setState(() {}));
    _chargerMandats();
  }

  @override
  void dispose() {
    _titreCtrl.dispose();
    _contenuCtrl.dispose();
    super.dispose();
  }

  Future<void> _chargerMandats() async {
    try {
      final liste = await _mandatService.mandatsActifs(widget.user.id);
      if (!mounted) return;
      // Les mandats « faculté » ne sont pas proposés : aucune règle de lecture
      // ne rattache encore ces publications à un public.
      final publiables = liste.where((m) => m.portee != 'faculte').toList();
      setState(() {
        _mandats = publiables;
        // Un seul mandat : pré-sélectionné. Plusieurs : choix explicite.
        _mandatChoisi = publiables.length == 1 ? publiables.first : null;
        _chargementMandats = false;
      });
    } on MandatException catch (e) {
      if (!mounted) return;
      setState(() {
        _erreurMandats = e.message;
        _chargementMandats = false;
      });
    }
  }

  void _reessayerMandats() {
    setState(() {
      _chargementMandats = true;
      _erreurMandats = null;
    });
    _chargerMandats();
  }

  @override
  Widget build(BuildContext context) {
    final cfg = _configs[_type]!;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SheetPoignee(),
              const SizedBox(height: 20),

              // ── En-tête ──────────────────────────────
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: KademiColors.erreur.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.campaign_rounded,
                      color: KademiColors.erreur,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Nouvelle annonce',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: KademiColors.textePrincipal,
                        ),
                      ),
                      Text(
                        'Publiée au nom de l\'un de tes mandats',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          color: KademiColors.texteSecondaire,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // ── Sélecteur type ────────────────────────
              const Text(
                'Type d\'annonce',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: KademiColors.texteSecondaire,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: TypeAnnonce.values.map((type) {
                  final c = _configs[type]!;
                  final actif = _type == type;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _type = type);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: actif ? c.bg : KademiColors.fondChamp,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: actif ? c.couleur : Colors.transparent,
                            width: 1.5,
                          ),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              c.icon,
                              size: 20,
                              color: actif
                                  ? c.couleur
                                  : KademiColors.texteSecondaire,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              c.label,
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: actif
                                    ? c.couleur
                                    : KademiColors.texteSecondaire,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // ── Mandat ───────────────────────────────
              _sectionMandat(),
              const SizedBox(height: 16),

              // ── Titre ────────────────────────────────
              SheetChamp(
                controller: _titreCtrl,
                hint: 'Titre de l\'annonce',
                icon: Icons.title_rounded,
              ),
              const SizedBox(height: 10),

              // ── Contenu ──────────────────────────────
              SheetChamp(
                controller: _contenuCtrl,
                hint: 'Détails de l\'annonce...',
                icon: Icons.notes_rounded,
                maxLines: 4,
              ),
              const SizedBox(height: 20),

              // ── Bouton publier ───────────────────────
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _peutPublier ? _publier : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: cfg.couleur,
                    disabledBackgroundColor: cfg.couleur.withOpacity(0.4),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _enChargement
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(cfg.icon, size: 18, color: Colors.white),
                            const SizedBox(width: 8),
                            const Text(
                              'Publier l\'annonce',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Section mandat : chargement, erreur, vide ou choix ──────
  Widget _sectionMandat() {
    if (_chargementMandats) {
      return const Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: KademiColors.bleuProfond,
          ),
        ),
      );
    }
    if (_erreurMandats != null) {
      return _avis(
        _erreurMandats!,
        action: TextButton(
          onPressed: _reessayerMandats,
          child: const Text(
            'Réessayer',
            style: TextStyle(
              fontFamily: 'Poppins',
              color: KademiColors.bleuProfond,
            ),
          ),
        ),
      );
    }
    if (_mandats.isEmpty) {
      return _avis(
        'Tu n\'as aucun mandat actif. Un mandat validé par l\'administration '
        'est nécessaire pour publier une annonce.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Publier au nom de',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: KademiColors.texteSecondaire,
          ),
        ),
        const SizedBox(height: 8),
        ..._mandats.map(_optionMandat),
      ],
    );
  }

  Widget _optionMandat(MandatActif m) {
    final actif = _mandatChoisi?.id == m.id;
    final expire = m.expireLe.toLocal();

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _mandatChoisi = m);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: actif
              ? KademiColors.bleuProfond.withOpacity(0.06)
              : KademiColors.fondChamp,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: actif
                ? KademiColors.bleuProfond.withOpacity(0.4)
                : KademiColors.separateur,
            width: actif ? 1.5 : 0.8,
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.verified_user_rounded,
              size: 18,
              color: actif
                  ? KademiColors.bleuProfond
                  : KademiColors.texteSecondaire,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    m.libelle,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      fontWeight: actif ? FontWeight.w600 : FontWeight.w400,
                      color: KademiColors.textePrincipal,
                    ),
                  ),
                  Text(
                    'Valide jusqu\'au ${expire.day}/${expire.month}/${expire.year}',
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11,
                      color: KademiColors.texteSecondaire,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              actif
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_unchecked_rounded,
              size: 20,
              color: actif ? KademiColors.bleuProfond : KademiColors.separateur,
            ),
          ],
        ),
      ),
    );
  }

  Widget _avis(String texte, {Widget? action}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: KademiColors.avertissement.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: KademiColors.avertissement.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            texte,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12.5,
              height: 1.5,
              color: KademiColors.textePrincipal,
            ),
          ),
          if (action != null) action,
        ],
      ),
    );
  }

  Future<void> _publier() async {
    final mandat = _mandatChoisi;
    if (mandat == null) return;

    HapticFeedback.lightImpact();
    setState(() => _enChargement = true);
    try {
      final u = widget.user;
      await _publicationService.creerAnnonce(
        AnnonceModel(
          id: '',
          delegueId: u.id,
          delegueNom: u.name,
          titre: _titreCtrl.text.trim(),
          contenu: _contenuCtrl.text.trim(),
          type: _type,
          targetPath: cheminCiblePourMandat(mandat, cheminPromotion(u)),
          createdAt: DateTime.now(),
        ),
        portee: mandat.portee,
        cibleId: mandat.cibleId,
      );
      if (mounted) Navigator.pop(context);
    } on PublicationException catch (e) {
      if (mounted) afficherErreurSheet(context, e.message);
    } catch (_) {
      if (mounted) {
        afficherErreurSheet(context, 'Publication impossible. Réessaie.');
      }
    } finally {
      if (mounted) setState(() => _enChargement = false);
    }
  }
}

// ── Config type annonce ───────────────────────────────────────
class _TypeConfig {
  final String label;
  final IconData icon;
  final Color couleur;
  final Color bg;
  const _TypeConfig({
    required this.label,
    required this.icon,
    required this.couleur,
    required this.bg,
  });
}
