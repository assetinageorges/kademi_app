// lib/views/widgets-reutile/creer_publication/sheet_post.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/modeles/post_model.dart';
import 'package:kademi_app/data/modeles/user_model.dart';
import 'package:kademi_app/data/services/publication_service.dart';
import 'image_picker_sheet.dart';
import 'sheet_helpers.dart';

class SheetPost extends StatefulWidget {
  final UserModel user;
  const SheetPost({super.key, required this.user});

  @override
  State<SheetPost> createState() => _SheetPostState();
}

class _SheetPostState extends State<SheetPost> {
  final _contenuCtrl = TextEditingController();
  final _focusNode = FocusNode();
  final _service = PublicationService();

  String? _imageUrl;
  bool _enChargement = false;
  String _publicCible = 'Tout le campus';

  // Progression upload image (0.0 → 1.0, null = pas d'upload en cours)
  double? _uploadProgress;

  static const List<String> _optionsVisibilite = [
    'Tout le campus',
    'Ma promo',
    'Mon département',
  ];

  bool get _peutPublier =>
      _contenuCtrl.text.trim().isNotEmpty &&
      !_enChargement &&
      _uploadProgress == null;

  @override
  void initState() {
    super.initState();
    _contenuCtrl.addListener(() => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _focusNode.requestFocus(),
    );
  }

  @override
  void dispose() {
    _contenuCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.88,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            _buildHeader(),

            // ── Barre de progression upload (inline) ────
            if (_uploadProgress != null)
              _BarreProgression(progress: _uploadProgress!),

            const Divider(height: 1, thickness: 0.5,
                color: KademiColors.separateur),
            Expanded(child: _buildCorps()),
            const Divider(height: 1, thickness: 0.5,
                color: KademiColors.separateur),
            _buildBarreOutils(),
          ],
        ),
      ),
    );
  }

  // ─── EN-TÊTE ─────────────────────────────────────────────
  Widget _buildHeader() {
    final bool aPhoto = widget.user.photoUrl != null &&
        widget.user.photoUrl!.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 8, 12),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: KademiColors.bleuProfond,
            backgroundImage:
                aPhoto ? NetworkImage(widget.user.photoUrl!) : null,
            child: !aPhoto
                ? Text(
                    widget.user.name[0].toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  )
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.user.name,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: KademiColors.textePrincipal,
                  ),
                ),
                const SizedBox(height: 4),
                _SelecteurVisibilite(
                  valeur: _publicCible,
                  options: _optionsVisibilite,
                  onChanged: (v) => setState(() => _publicCible = v),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close_rounded,
                color: KademiColors.texteSecondaire, size: 22),
          ),
        ],
      ),
    );
  }

  // ─── CORPS ───────────────────────────────────────────────
  Widget _buildCorps() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _contenuCtrl,
            focusNode: _focusNode,
            maxLines: null,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 16,
              color: KademiColors.textePrincipal,
              height: 1.6,
            ),
            decoration: InputDecoration(
              hintText: 'Quoi de neuf sur le campus ?',
              hintStyle: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 16,
                color: KademiColors.texteSecondaire.withOpacity(0.7),
              ),
              border: InputBorder.none,
            ),
          ),
          if (_imageUrl != null) ...[
            const SizedBox(height: 12),
            _ApercuImage(
              url: _imageUrl!,
              onSupprimer: () => setState(() => _imageUrl = null),
            ),
          ],
        ],
      ),
    );
  }

  // ─── BARRE D'OUTILS ──────────────────────────────────────
  Widget _buildBarreOutils() {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          children: [
            // Bouton image
            _OutilBtn(
              icon: _uploadProgress != null
                  ? Icons.hourglass_top_rounded
                  : Icons.image_rounded,
              tooltip: 'Image',
              actif: _imageUrl != null,
              onTap: _uploadProgress != null
                  ? null // désactivé pendant upload
                  : () => ImagePickerSheet.afficher(
                        context,
                        bucket: 'posts',
                        uid: widget.user.id,
                        dossier: 'images',
                        onImage: (url) {
                          if (url != null) setState(() => _imageUrl = url);
                          setState(() => _uploadProgress = null);
                        },
                        onProgress: (p) =>
                            setState(() => _uploadProgress = p),
                      ),
            ),

            _OutilBtn(
              icon: Icons.attach_file_rounded,
              tooltip: 'Document',
              onTap: () {},
            ),
            _OutilBtn(
              icon: Icons.poll_outlined,
              tooltip: 'Sondage',
              onTap: () {},
            ),

            const Spacer(),

            if (_contenuCtrl.text.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(
                  '${_contenuCtrl.text.length}',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    color: _contenuCtrl.text.length > 500
                        ? KademiColors.erreur
                        : KademiColors.texteSecondaire,
                  ),
                ),
              ),

            // Bouton publier
            AnimatedOpacity(
              opacity: _peutPublier ? 1.0 : 0.4,
              duration: const Duration(milliseconds: 200),
              child: SizedBox(
                height: 38,
                child: ElevatedButton(
                  onPressed: _peutPublier ? _publier : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: KademiColors.bleuProfond,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                  ),
                  child: _enChargement
                      ? const SizedBox(
                          width: 16, height: 16,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : const Text(
                          'Publier',
                          style: TextStyle(
                            fontFamily: 'Poppins',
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
    );
  }

  // ─── PUBLICATION ─────────────────────────────────────────
  Future<void> _publier() async {
    if (!_peutPublier) return;
    HapticFeedback.lightImpact();
    setState(() => _enChargement = true);

    try {
      await _service.creerPost(
        PostModel(
          id: '',
          auteurId: widget.user.id,
          auteurNom: widget.user.name,
          auteurPhotoUrl: widget.user.photoUrl,
          contenu: _contenuCtrl.text.trim(),
          imageUrl: _imageUrl,
          roleAuteur: widget.user.role.name,
          publicCible: _publicCible,
          createdAt: DateTime.now(),
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) afficherErreurSheet(context, e.toString());
    } finally {
      if (mounted) setState(() => _enChargement = false);
    }
  }
}

// ─── Barre de progression inline ─────────────────────────────
class _BarreProgression extends StatelessWidget {
  final double progress;
  const _BarreProgression({required this.progress});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: KademiColors.bleuProfond.withOpacity(0.04),
      child: Row(
        children: [
          const Icon(Icons.cloud_upload_rounded,
              size: 16, color: KademiColors.bleuProfond),
          const SizedBox(width: 10),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress,
                backgroundColor: KademiColors.fondChamp,
                valueColor: const AlwaysStoppedAnimation<Color>(
                    KademiColors.bleuProfond),
                minHeight: 6,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '${(progress * 100).toInt()} %',
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: KademiColors.bleuProfond,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Sélecteur de visibilité ─────────────────────────────────
class _SelecteurVisibilite extends StatelessWidget {
  final String valeur;
  final List<String> options;
  final ValueChanged<String> onChanged;

  const _SelecteurVisibilite({
    required this.valeur,
    required this.options,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _afficherChoix(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          border: Border.all(color: KademiColors.bleuProfond, width: 1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.public_rounded,
                size: 12, color: KademiColors.bleuProfond),
            const SizedBox(width: 4),
            Text(
              valeur,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: KademiColors.bleuProfond,
              ),
            ),
            const SizedBox(width: 2),
            const Icon(Icons.keyboard_arrow_down_rounded,
                size: 14, color: KademiColors.bleuProfond),
          ],
        ),
      ),
    );
  }

  void _afficherChoix(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Qui peut voir cette publication ?',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: KademiColors.textePrincipal,
              ),
            ),
            const SizedBox(height: 16),
            ...options.map(
              (opt) => ListTile(
                onTap: () {
                  Navigator.pop(context);
                  onChanged(opt);
                },
                leading: Icon(_iconeVisibilite(opt),
                    color: KademiColors.bleuProfond, size: 20),
                title: Text(opt,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: KademiColors.textePrincipal,
                    )),
                trailing: valeur == opt
                    ? const Icon(Icons.check_circle_rounded,
                        color: KademiColors.bleuProfond, size: 20)
                    : null,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _iconeVisibilite(String option) {
    switch (option) {
      case 'Tout le campus':
        return Icons.public_rounded;
      case 'Ma promo':
        return Icons.school_rounded;
      case 'Mon département':
        return Icons.account_tree_rounded;
      default:
        return Icons.group_rounded;
    }
  }
}

// ─── Aperçu image ─────────────────────────────────────────────
class _ApercuImage extends StatelessWidget {
  final String url;
  final VoidCallback onSupprimer;

  const _ApercuImage({required this.url, required this.onSupprimer});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Image.network(
            url,
            width: double.infinity,
            height: 200,
            fit: BoxFit.cover,
            loadingBuilder: (_, child, progress) {
              if (progress == null) return child;
              return Container(
                height: 200,
                decoration: BoxDecoration(
                  color: KademiColors.fondChamp,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Center(
                  child: CircularProgressIndicator(
                      color: KademiColors.bleuProfond, strokeWidth: 2),
                ),
              );
            },
          ),
        ),
        Positioned(
          top: 8, right: 8,
          child: GestureDetector(
            onTap: onSupprimer,
            child: Container(
              width: 30, height: 30,
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.55),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close_rounded,
                  color: Colors.white, size: 16),
            ),
          ),
        ),
        Positioned(
          bottom: 8, left: 8,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.5),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check_circle_rounded, size: 12, color: Colors.white),
                SizedBox(width: 4),
                Text('Image ajoutée',
                    style: TextStyle(
                        fontFamily: 'Poppins', fontSize: 11,
                        color: Colors.white, fontWeight: FontWeight.w500)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Bouton outil ─────────────────────────────────────────────
class _OutilBtn extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final bool actif;

  const _OutilBtn({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.actif = false,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(
            icon,
            size: 24,
            color: actif
                ? KademiColors.bleuProfond
                : KademiColors.bleuMoyen,
          ),
        ),
      ),
    );
  }
}