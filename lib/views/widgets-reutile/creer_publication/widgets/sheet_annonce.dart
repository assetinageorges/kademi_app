// views/widgets-reutile/creer_publication/sheet_annonce.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/modeles/annonce_model.dart';
import 'package:kademi_app/data/modeles/user_model.dart';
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
  final _service = PublicationService();

  TypeAnnonce _type = TypeAnnonce.rappel;
  bool _enChargement = false;

  bool get _peutPublier =>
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
  }

  @override
  void dispose() {
    _titreCtrl.dispose();
    _contenuCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cfg = _configs[_type]!;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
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
                    child: const Icon(Icons.campaign_rounded,
                        color: KademiColors.erreur, size: 20),
                  ),
                  const SizedBox(width: 12),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Nouvelle annonce',
                          style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: KademiColors.textePrincipal)),
                      Text('Visible par toute ta promotion',
                          style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 12,
                              color: KademiColors.texteSecondaire)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // ── Sélecteur type ────────────────────────
              const Text('Type d\'annonce',
                  style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: KademiColors.texteSecondaire)),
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
                              width: 1.5),
                        ),
                        child: Column(
                          children: [
                            Icon(c.icon,
                                size: 20,
                                color: actif
                                    ? c.couleur
                                    : KademiColors.texteSecondaire),
                            const SizedBox(height: 4),
                            Text(c.label,
                                style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: actif
                                        ? c.couleur
                                        : KademiColors.texteSecondaire)),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // ── Titre ────────────────────────────────
              SheetChamp(
                  controller: _titreCtrl,
                  hint: 'Titre de l\'annonce',
                  icon: Icons.title_rounded),
              const SizedBox(height: 10),

              // ── Contenu ──────────────────────────────
              SheetChamp(
                  controller: _contenuCtrl,
                  hint: 'Détails de l\'annonce...',
                  icon: Icons.notes_rounded,
                  maxLines: 4),
              const SizedBox(height: 20),

              // ── Bouton publier ────────────────────────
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
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: _enChargement
                      ? const SizedBox(
                          width: 20, height: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(cfg.icon, size: 18, color: Colors.white),
                            const SizedBox(width: 8),
                            const Text('Publier l\'annonce',
                                style: TextStyle(
                                    fontFamily: 'Poppins',
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14)),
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

  Future<void> _publier() async {
    HapticFeedback.lightImpact();
    setState(() => _enChargement = true);
    try {
      final u = widget.user;
      await _service.creerAnnonce(AnnonceModel(
        id: '',
        delegueId: u.id,
        delegueNom: u.name,
        titre: _titreCtrl.text.trim(),
        contenu: _contenuCtrl.text.trim(),
        type: _type,
        targetPath: '${u.niveau}_${u.domaine}_${u.university}'
            .toUpperCase()
            .replaceAll(' ', '_'),
        createdAt: DateTime.now(),
      ));
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) afficherErreurSheet(context, e.toString());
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