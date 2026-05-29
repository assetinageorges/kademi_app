// views/widgets-reutile/creer_publication/sheet_evenement.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/modeles/evenement_model.dart';
import 'package:kademi_app/data/modeles/user_model.dart';
import 'package:kademi_app/data/services/publication_service.dart';
import 'image_picker_sheet.dart';
import 'sheet_helpers.dart';

class SheetEvenement extends StatefulWidget {
  final UserModel user;
  const SheetEvenement({super.key, required this.user});

  @override
  State<SheetEvenement> createState() => _SheetEvenementState();
}

class _SheetEvenementState extends State<SheetEvenement> {
  final _titreCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _lieuCtrl = TextEditingController();
  final _service = PublicationService();

  DateTime? _dateChoisie;
  TimeOfDay? _heureChoisie;
  String? _afficheUrl;
  bool _enChargement = false;

  bool get _peutPublier =>
      _titreCtrl.text.trim().isNotEmpty &&
      _dateChoisie != null &&
      !_enChargement;

  @override
  void initState() {
    super.initState();
    _titreCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _titreCtrl.dispose();
    _descCtrl.dispose();
    _lieuCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
                    width: 40, height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFF059669).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.celebration_rounded,
                        color: Color(0xFF059669), size: 20),
                  ),
                  const SizedBox(width: 12),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Nouvel événement',
                          style: TextStyle(
                              fontFamily: 'Poppins', fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: KademiColors.textePrincipal)),
                      Text('Soirée, conférence, atelier...',
                          style: TextStyle(
                              fontFamily: 'Poppins', fontSize: 12,
                              color: KademiColors.texteSecondaire)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // ── Affiche événement ─────────────────────
              _buildAfficheZone(),
              const SizedBox(height: 16),

              // ── Champs ───────────────────────────────
              SheetChamp(controller: _titreCtrl,
                  hint: 'Nom de l\'événement', icon: Icons.event_rounded),
              const SizedBox(height: 10),
              SheetChamp(controller: _descCtrl,
                  hint: 'Description (optionnel)', icon: Icons.notes_rounded,
                  maxLines: 3),
              const SizedBox(height: 10),
              SheetChamp(controller: _lieuCtrl,
                  hint: 'Lieu', icon: Icons.location_on_rounded),
              const SizedBox(height: 10),

              // ── Date + Heure ──────────────────────────
              Row(
                children: [
                  Expanded(child: _buildDatePicker()),
                  const SizedBox(width: 10),
                  Expanded(child: _buildHeurePicker()),
                ],
              ),
              const SizedBox(height: 20),

              // ── Bouton créer ──────────────────────────
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _peutPublier ? _publier : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF059669),
                    disabledBackgroundColor:
                        const Color(0xFF059669).withOpacity(0.4),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: _enChargement
                      ? const SizedBox(
                          width: 20, height: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.celebration_rounded,
                                size: 18, color: Colors.white),
                            SizedBox(width: 8),
                            Text('Créer l\'événement',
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

  // ─── Zone affiche ─────────────────────────────────────────
  Widget _buildAfficheZone() {
    if (_afficheUrl != null) {
      return Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.network(_afficheUrl!,
                width: double.infinity, height: 160, fit: BoxFit.cover),
          ),
          // Bouton changer
          Positioned(
            bottom: 8, right: 8,
            child: GestureDetector(
              onTap: _choisirAffiche,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.55),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.edit_rounded, size: 13, color: Colors.white),
                    SizedBox(width: 4),
                    Text('Changer',
                        style: TextStyle(
                            fontFamily: 'Poppins', fontSize: 11,
                            color: Colors.white, fontWeight: FontWeight.w500)),
                  ],
                ),
              ),
            ),
          ),
          // Bouton supprimer
          Positioned(
            top: 8, right: 8,
            child: GestureDetector(
              onTap: () => setState(() => _afficheUrl = null),
              child: Container(
                width: 28, height: 28,
                decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.55),
                    shape: BoxShape.circle),
                child: const Icon(Icons.close_rounded,
                    size: 15, color: Colors.white),
              ),
            ),
          ),
        ],
      );
    }

    // Zone vide — inviter à ajouter une affiche
    return GestureDetector(
      onTap: _choisirAffiche,
      child: Container(
        width: double.infinity,
        height: 120,
        decoration: BoxDecoration(
          color: const Color(0xFF059669).withOpacity(0.05),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: const Color(0xFF059669).withOpacity(0.3),
              width: 1.5,
              style: BorderStyle.solid),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_photo_alternate_rounded,
                size: 30, color: Color(0xFF059669)),
            SizedBox(height: 6),
            Text('Ajouter une affiche',
                style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF059669))),
            Text('Format recommandé : 9:16',
                style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    color: KademiColors.texteSecondaire)),
          ],
        ),
      ),
    );
  }

  void _choisirAffiche() {
    ImagePickerSheet.afficher(
      context,
      bucket: 'events',
      uid: widget.user.id,
      dossier: 'affiches',
      onImage: (url) {
        if (url != null) setState(() => _afficheUrl = url);
      },
    );
  }

  // ─── Sélecteur date ───────────────────────────────────────
  Widget _buildDatePicker() {
    return GestureDetector(
      onTap: () async {
        final date = await showDatePicker(
          context: context,
          initialDate: DateTime.now().add(const Duration(days: 1)),
          firstDate: DateTime.now(),
          lastDate: DateTime.now().add(const Duration(days: 365)),
          builder: (ctx, child) => Theme(
            data: Theme.of(ctx).copyWith(
              colorScheme: const ColorScheme.light(
                primary: KademiColors.bleuProfond,
              ),
            ),
            child: child!,
          ),
        );
        if (date != null) setState(() => _dateChoisie = date);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        decoration: BoxDecoration(
          color: KademiColors.fondChamp,
          borderRadius: BorderRadius.circular(12),
          border: _dateChoisie != null
              ? Border.all(
                  color: KademiColors.bleuProfond.withOpacity(0.3))
              : null,
        ),
        child: Row(
          children: [
            Icon(Icons.calendar_today_rounded,
                size: 16,
                color: _dateChoisie != null
                    ? KademiColors.bleuProfond
                    : KademiColors.texteSecondaire),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _dateChoisie == null
                    ? 'Date'
                    : '${_dateChoisie!.day}/${_dateChoisie!.month}/${_dateChoisie!.year}',
                style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    color: _dateChoisie != null
                        ? KademiColors.textePrincipal
                        : KademiColors.texteSecondaire),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Sélecteur heure ──────────────────────────────────────
  Widget _buildHeurePicker() {
    return GestureDetector(
      onTap: () async {
        final heure = await showTimePicker(
          context: context,
          initialTime: const TimeOfDay(hour: 18, minute: 0),
          builder: (ctx, child) => Theme(
            data: Theme.of(ctx).copyWith(
              colorScheme: const ColorScheme.light(
                primary: KademiColors.bleuProfond,
              ),
            ),
            child: child!,
          ),
        );
        if (heure != null) setState(() => _heureChoisie = heure);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        decoration: BoxDecoration(
          color: KademiColors.fondChamp,
          borderRadius: BorderRadius.circular(12),
          border: _heureChoisie != null
              ? Border.all(
                  color: KademiColors.bleuProfond.withOpacity(0.3))
              : null,
        ),
        child: Row(
          children: [
            Icon(Icons.access_time_rounded,
                size: 16,
                color: _heureChoisie != null
                    ? KademiColors.bleuProfond
                    : KademiColors.texteSecondaire),
            const SizedBox(width: 8),
            Text(
              _heureChoisie == null
                  ? 'Heure'
                  : _heureChoisie!.format(context),
              style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  color: _heureChoisie != null
                      ? KademiColors.textePrincipal
                      : KademiColors.texteSecondaire),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _publier() async {
    HapticFeedback.lightImpact();
    setState(() => _enChargement = true);
    try {
      // Combine date + heure si disponible
      DateTime dateFinale = _dateChoisie!;
      if (_heureChoisie != null) {
        dateFinale = DateTime(
          _dateChoisie!.year, _dateChoisie!.month, _dateChoisie!.day,
          _heureChoisie!.hour, _heureChoisie!.minute,
        );
      }

      await _service.creerEvenement(EvenementModel(
        id: '',
        associationId: widget.user.id,
        associationNom: widget.user.name,
        titre: _titreCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        lieu: _lieuCtrl.text.trim(),
        dateEvenement: dateFinale,
        afficheUrl: _afficheUrl,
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