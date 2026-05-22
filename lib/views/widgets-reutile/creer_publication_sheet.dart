// views/widgets-reutile/creer_publication_sheet.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:google_fonts/google_fonts.dart';

import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/modeles/user_model.dart';
import 'package:kademi_app/data/modeles/post_model.dart';
import 'package:kademi_app/data/modeles/annonce_model.dart';
import 'package:kademi_app/data/modeles/evenement_model.dart';
import 'package:kademi_app/data/services/publication_service.dart';
import 'package:kademi_app/data/providers/auth_provider.dart';

// ── Ouvre le bon sheet selon le rôle ──────────────────────
void ouvrirCreerPublication(BuildContext context) {
  final user = context.read<AuthProvider>().currentUser;
  if (user == null) return;

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _SheetChoixPublication(user: user),
  );
}

// ── Choix du type de publication ──────────────────────────
class _SheetChoixPublication extends StatelessWidget {
  final UserModel user;
  const _SheetChoixPublication({required this.user});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Poignée
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            "Que veux-tu publier ?",
            style: TextStyle(
              fontFamily: "Poppins",
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: KademiColors.bleuProfond,
            ),
          ),
          const SizedBox(height: 20),

          // ── Post : disponible pour tous ────────────────
          _itemChoix(
            context,
            icon: Icons.edit_note,
            couleur: KademiColors.bleuCyan,
            titre: "Publication",
            sousTitre: "Partage quelque chose avec le campus",
            onTap: () {
              Navigator.pop(context);
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (_) => _SheetPost(user: user),
              );
            },
          ),
          SizedBox(height: 12),
          _itemChoix(
            context,
            icon: Icons.announcement_outlined,
            couleur: KademiColors.bleuCyan,
            titre: "Annonce",
            sousTitre: "Partage une annonce",
            onTap: () {
              Navigator.pop(context);
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (_) => _SheetPost(user: user),
              );
            },
          ),

          // ── Annonce : délégué uniquement ───────────────
          if (user.role == RoleUtilisateur.delegue) ...[
            const SizedBox(height: 12),
            _itemChoix(
              context,
              icon: Icons.campaign,
              couleur: Colors.red,
              titre: "Annonce officielle",
              sousTitre: "Urgent, document ou rappel pour ta promo",
              onTap: () {
                Navigator.pop(context);
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => _SheetAnnonce(user: user),
                );
              },
            ),
          ],

          // ── Événement : association uniquement ─────────
          if (user.role == RoleUtilisateur.association) ...[
            const SizedBox(height: 12),
            _itemChoix(
              context,
              icon: Icons.event,
              couleur: Colors.green,
              titre: "Événement",
              sousTitre: "Soirée, conférence, atelier...",
              onTap: () {
                Navigator.pop(context);
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => _SheetEvenement(user: user),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _itemChoix(
    BuildContext context, {
    required IconData icon,
    required Color couleur,
    required String titre,
    required String sousTitre,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: couleur.withOpacity(0.06),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: couleur.withOpacity(0.2)),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: couleur.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: couleur, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titre,
                    style: const TextStyle(
                      fontFamily: "Poppins",
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                      color: KademiColors.bleuProfond,
                    ),
                  ),
                  Text(
                    sousTitre,
                    style: const TextStyle(
                      fontFamily: "Poppins",
                      fontSize: 12,
                      color: KademiColors.bleuMoyen,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              size: 14,
              color: KademiColors.bleuMoyen,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Sheet création de post ─────────────────────────────────
class _SheetPost extends StatefulWidget {
  final UserModel user;
  const _SheetPost({required this.user});
  @override
  State<_SheetPost> createState() => _SheetPostState();
}

class _SheetPostState extends State<_SheetPost> {
  final TextEditingController _contenuController = TextEditingController();
  final PublicationService _service = PublicationService();
  String? _imageUrl;
  bool _enChargement = false;
  bool _hasContent = false;

  @override
  void initState() {
    super.initState();
    _contenuController.addListener(() {
      setState(() => _hasContent = _contenuController.text.trim().isNotEmpty);
    });
  }

  @override
  void dispose() {
    _contenuController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        child: Column(
          children: [
            // ── Header ──────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 8, 12),
              child: Row(
                children: [
                  // Avatar
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: KademiColors.bleuMoyen,
                    backgroundImage: widget.user.photoUrl != null
                        ? NetworkImage(widget.user.photoUrl!)
                        : null,
                    child: widget.user.photoUrl == null
                        ? Text(
                            widget.user.name[0].toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(width: 12),

                  // Nom + visibilité
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.user.name,
                          style: GoogleFonts.plusJakartaSans(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: KademiColors.bleuProfond,
                          ),
                        ),
                        const SizedBox(height: 2),
                        // Chip visibilité
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: KademiColors.bleuMoyen,
                              width: 1,
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.public,
                                size: 12,
                                color: KademiColors.bleuProfond,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                "Tout le campus",
                                style: TextStyle(
                                  fontFamily: "Poppins",
                                  fontSize: 11,
                                  color: KademiColors.bleuProfond,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(width: 2),
                              Icon(
                                Icons.keyboard_arrow_down,
                                size: 14,
                                color: KademiColors.bleuProfond,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Bouton fermer
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.close,
                      color: KademiColors.bleuProfond,
                      size: 24,
                    ),
                  ),
                ],
              ),
            ),

            const Divider(height: 0.5, thickness: 0.5),

            // ── Zone de texte principale ─────────────────
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _contenuController,
                        maxLines: null,
                        expands: true,
                        textAlignVertical: TextAlignVertical.top,
                        style: const TextStyle(
                          fontFamily: "Poppins",
                          fontSize: 16,
                          color: KademiColors.bleuProfond,
                          height: 1.5,
                        ),
                        decoration: InputDecoration(
                          hintText: "Quoi de neuf sur le campus ?",
                          hintStyle: TextStyle(
                            fontFamily: "Poppins",
                            fontSize: 16,
                            color: KademiColors.bleuMoyen.withOpacity(0.7),
                          ),
                          border: InputBorder.none,
                        ),
                      ),
                    ),

                    // Aperçu image si uploadée
                    if (_imageUrl != null) ...[
                      const SizedBox(height: 8),
                      Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.network(
                              _imageUrl!,
                              height: 160,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            ),
                          ),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: GestureDetector(
                              onTap: () => setState(() => _imageUrl = null),
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(
                                  color: Colors.black54,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.close,
                                  color: Colors.white,
                                  size: 16,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                ),
              ),
            ),

            const Divider(height: 0.5, thickness: 0.5),

            // ── Barre d'outils bas ───────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(
                children: [
                  // Image
                  IconButton(
                    onPressed: () async {
                      final url = await _service.uploaderImage(
                        bucket: 'posts',
                        uid: widget.user.id,
                        dossier: 'images',
                      );
                      if (url != null) setState(() => _imageUrl = url);
                    },
                    icon: const Icon(
                      Icons.image_outlined,
                      color: KademiColors.bleuMoyen,
                      size: 26,
                    ),
                    tooltip: "Image",
                  ),
                  // Document
                  IconButton(
                    onPressed: () {},
                    icon: const Icon(
                      Icons.insert_drive_file_outlined,
                      color: KademiColors.bleuMoyen,
                      size: 26,
                    ),
                    tooltip: "Document",
                  ),
                  // Événement
                  IconButton(
                    onPressed: () {},
                    icon: const Icon(
                      Icons.calendar_today_outlined,
                      color: KademiColors.bleuMoyen,
                      size: 24,
                    ),
                    tooltip: "Événement",
                  ),
                  // Plus
                  IconButton(
                    onPressed: () {},
                    icon: const Icon(
                      Icons.add_circle_outline,
                      color: KademiColors.bleuMoyen,
                      size: 26,
                    ),
                    tooltip: "Plus",
                  ),

                  const Spacer(),

                  // Bouton Publier
                  AnimatedOpacity(
                    opacity: _hasContent ? 1.0 : 0.4,
                    duration: const Duration(milliseconds: 200),
                    child: SizedBox(
                      height: 38,
                      child: ElevatedButton(
                        onPressed: (_hasContent && !_enChargement)
                            ? _publier
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: KademiColors.bleuProfond,
                          disabledBackgroundColor: KademiColors.bleuMoyen,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 0,
                          ),
                        ),
                        child: _enChargement
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(
                                "Publier",
                                style: GoogleFonts.plusJakartaSans(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            SizedBox(height: MediaQuery.of(context).padding.bottom),
          ],
        ),
      ),
    );
  }

  Future<void> _publier() async {
    if (_contenuController.text.trim().isEmpty) return;
    setState(() => _enChargement = true);
    try {
      await _service.creerPost(
        PostModel(
          id: '',
          auteurId: widget.user.id,
          auteurNom: widget.user.name,
          auteurPhotoUrl: widget.user.photoUrl,
          contenu: _contenuController.text.trim(),
          imageUrl: _imageUrl,
          roleAuteur: widget.user.role.name,
          createdAt: DateTime.now(),
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Erreur : $e"),
            backgroundColor: KademiColors.erreur,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _enChargement = false);
    }
  }
}

// ── Sheet création d'annonce (délégué) ────────────────────
class _SheetAnnonce extends StatefulWidget {
  final UserModel user;
  const _SheetAnnonce({required this.user});
  @override
  State<_SheetAnnonce> createState() => _SheetAnnonceState();
}

class _SheetAnnonceState extends State<_SheetAnnonce> {
  final TextEditingController _titreController = TextEditingController();
  final TextEditingController _contenuController = TextEditingController();
  final PublicationService _service = PublicationService();
  TypeAnnonce _typeChoisi = TypeAnnonce.rappel;
  bool _enChargement = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _poignee(),
            const SizedBox(height: 16),
            const Text(
              "Nouvelle annonce",
              style: TextStyle(
                fontFamily: "Poppins",
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: KademiColors.bleuProfond,
              ),
            ),
            const SizedBox(height: 16),

            // Sélecteur de type
            Row(
              children: TypeAnnonce.values.map((type) {
                final couleurs = {
                  TypeAnnonce.urgent: Colors.red,
                  TypeAnnonce.document: Colors.blue,
                  TypeAnnonce.rappel: Colors.amber,
                };
                final labels = {
                  TypeAnnonce.urgent: "Urgent",
                  TypeAnnonce.document: "Document",
                  TypeAnnonce.rappel: "Rappel",
                };
                final couleur = couleurs[type]!;
                final selected = _typeChoisi == type;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _typeChoisi = type),
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: selected
                            ? couleur.withOpacity(0.15)
                            : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: selected ? couleur : Colors.transparent,
                          width: 1.5,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          labels[type]!,
                          style: TextStyle(
                            fontFamily: "Poppins",
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: selected ? couleur : Colors.grey,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            TextField(
              controller: _titreController,
              decoration: InputDecoration(
                hintText: "Titre de l'annonce",
                hintStyle: const TextStyle(fontFamily: "Poppins"),
                filled: true,
                fillColor: Colors.grey.shade50,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _contenuController,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: "Détails de l'annonce...",
                hintStyle: const TextStyle(fontFamily: "Poppins"),
                filled: true,
                fillColor: Colors.grey.shade50,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _enChargement ? null : _publier,
                style: ElevatedButton.styleFrom(
                  backgroundColor: KademiColors.bleuProfond,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _enChargement
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                        "Publier l'annonce",
                        style: TextStyle(
                          fontFamily: "Poppins",
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _publier() async {
    if (_titreController.text.trim().isEmpty ||
        _contenuController.text.trim().isEmpty)
      return;
    setState(() => _enChargement = true);
    try {
      final user = widget.user;
      await _service.creerAnnonce(
        AnnonceModel(
          id: '',
          delegueId: user.id,
          delegueNom: user.name,
          titre: _titreController.text.trim(),
          contenu: _contenuController.text.trim(),
          type: _typeChoisi,
          targetPath: "${user.niveau}_${user.domaine}_${user.university}"
              .toUpperCase()
              .replaceAll(' ', '_'),
          createdAt: DateTime.now(),
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Erreur : $e"),
          backgroundColor: KademiColors.erreur,
        ),
      );
    } finally {
      if (mounted) setState(() => _enChargement = false);
    }
  }
}

// ── Sheet création d'événement (association) ──────────────
class _SheetEvenement extends StatefulWidget {
  final UserModel user;
  const _SheetEvenement({required this.user});
  @override
  State<_SheetEvenement> createState() => _SheetEvenementState();
}

class _SheetEvenementState extends State<_SheetEvenement> {
  final TextEditingController _titreController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  final TextEditingController _lieuController = TextEditingController();
  final PublicationService _service = PublicationService();
  DateTime? _dateChoisie;
  bool _enChargement = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _poignee(),
              const SizedBox(height: 16),
              const Text(
                "Nouvel événement",
                style: TextStyle(
                  fontFamily: "Poppins",
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: KademiColors.bleuProfond,
                ),
              ),
              const SizedBox(height: 16),
              _champTexte(_titreController, "Nom de l'événement", Icons.event),
              const SizedBox(height: 12),
              _champTexte(
                _descController,
                "Description",
                Icons.notes,
                maxLines: 3,
              ),
              const SizedBox(height: 12),
              _champTexte(_lieuController, "Lieu", Icons.location_on),
              const SizedBox(height: 12),

              // Sélecteur de date
              InkWell(
                onTap: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: DateTime.now().add(const Duration(days: 1)),
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (date != null) setState(() => _dateChoisie = date);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.calendar_today,
                        color: KademiColors.bleuMoyen,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        _dateChoisie == null
                            ? "Choisir la date"
                            : "${_dateChoisie!.day}/${_dateChoisie!.month}/${_dateChoisie!.year}",
                        style: TextStyle(
                          fontFamily: "Poppins",
                          color: _dateChoisie == null
                              ? KademiColors.bleuMoyen
                              : KademiColors.bleuProfond,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _enChargement ? null : _publier,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _enChargement
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                          "Créer l'événement",
                          style: TextStyle(
                            fontFamily: "Poppins",
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _champTexte(
    TextEditingController controller,
    String hint,
    IconData icon, {
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(fontFamily: "Poppins"),
        prefixIcon: Icon(icon, color: KademiColors.bleuMoyen, size: 20),
        filled: true,
        fillColor: Colors.grey.shade50,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Future<void> _publier() async {
    if (_titreController.text.trim().isEmpty || _dateChoisie == null) return;
    setState(() => _enChargement = true);
    try {
      await _service.creerEvenement(
        EvenementModel(
          id: '',
          associationId: widget.user.id,
          associationNom: widget.user.name,
          titre: _titreController.text.trim(),
          description: _descController.text.trim(),
          lieu: _lieuController.text.trim(),
          dateEvenement: _dateChoisie!,
          createdAt: DateTime.now(),
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Erreur : $e"),
          backgroundColor: KademiColors.erreur,
        ),
      );
    } finally {
      if (mounted) setState(() => _enChargement = false);
    }
  }
}

Widget _poignee() {
  return Center(
    child: Container(
      width: 40,
      height: 4,
      decoration: BoxDecoration(
        color: Colors.grey.shade300,
        borderRadius: BorderRadius.circular(2),
      ),
    ),
  );
}
