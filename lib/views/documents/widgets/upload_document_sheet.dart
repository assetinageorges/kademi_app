// lib/views/documents/widgets/upload_document_sheet.dart
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/modeles/user_model.dart';
import 'package:kademi_app/data/providers/auth_provider.dart';
import 'package:kademi_app/data/providers/document_provider.dart';
import 'package:kademi_app/data/services/mandat_service.dart';
import 'package:provider/provider.dart';
import 'package:universal_io/io.dart' as io;

// ─── Point d'entrée statique ──────────────────────────────────
class UploadDocumentSheet extends StatefulWidget {
  const UploadDocumentSheet({super.key});

  /// Ouvre la sheet. Retourne `true` si un document a été uploadé.
  static Future<bool?> afficher(BuildContext context) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const UploadDocumentSheet(),
    );
  }

  @override
  State<UploadDocumentSheet> createState() => _UploadDocumentSheetState();
}

class _UploadDocumentSheetState extends State<UploadDocumentSheet> {
  final _titreCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  final _mandatService = MandatService();

  PlatformFile? _fichierSelectionne;
  String _publicCible = 'ma_promo'; // utilisé par admin et association
  String? _erreurLocale;

  // Délégué : mandats publiables et mandat choisi
  List<MandatActif> _mandats = [];
  MandatActif? _mandatChoisi;
  bool _chargementMandats = false;
  String? _erreurMandats;

  bool _estDelegue = false;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().currentUser;
    _estDelegue = user?.role == RoleUtilisateur.delegue;
    if (_estDelegue && user != null) {
      _chargerMandats(user.id);
    }
  }

  @override
  void dispose() {
    _titreCtrl.dispose();
    super.dispose();
  }

  Future<void> _chargerMandats(String userId) async {
    setState(() {
      _chargementMandats = true;
      _erreurMandats = null;
    });
    try {
      final liste = await _mandatService.mandatsActifs(userId);
      if (!mounted) return;
      // Les mandats « faculté » ne sont pas proposés : aucune règle de lecture
      // ne rattache encore ces publications à un public.
      final publiables = liste.where((m) => m.portee != 'faculte').toList();
      setState(() {
        _mandats = publiables;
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

  // ── Sélectionner un fichier ───────────────────────────────
  Future<void> _choisirFichier() async {
    HapticFeedback.selectionClick();

    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'doc', 'docx'],
      withData: true,
    );

    if (result != null && result.files.isNotEmpty) {
      final fichier = result.files.first;
      setState(() {
        _fichierSelectionne = fichier;
        _erreurLocale = null;

        if (_titreCtrl.text.isEmpty) {
          final nom = fichier.name;
          final dot = nom.lastIndexOf('.');
          _titreCtrl.text = dot > 0 ? nom.substring(0, dot) : nom;
        }
      });
    }
  }

  bool get _peutUploader {
    if (_fichierSelectionne == null) return false;
    if (_estDelegue && _mandatChoisi == null) return false;
    return true;
  }

  // ── Envoi via le Provider ─────────────────────────────────
  Future<void> _uploader() async {
    if (!_formKey.currentState!.validate()) return;
    if (_fichierSelectionne == null) {
      setState(() => _erreurLocale = 'Sélectionne un fichier.');
      return;
    }
    if (_estDelegue && _mandatChoisi == null) {
      setState(
        () => _erreurLocale = 'Choisis le mandat au nom duquel publier.',
      );
      return;
    }

    HapticFeedback.mediumImpact();

    final authProvider = context.read<AuthProvider>();
    final docProvider = context.read<DocumentProvider>();
    final user = authProvider.currentUser;
    if (user == null) return;

    try {
      final fichier = _fichierSelectionne!;

      final Uint8List bytes = (kIsWeb)
          ? fichier.bytes!
          : (fichier.bytes ?? await io.File(fichier.path!).readAsBytes());

      final succes = await docProvider.partagerDocument(
        bytes: bytes,
        nomFichier: fichier.name,
        titre: _titreCtrl.text.trim(),
        publicCible: _publicCible,
        utilisateur: user,
        mandat: _estDelegue ? _mandatChoisi : null,
      );

      if (succes && mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      setState(() => _erreurLocale = 'Une erreur inattendue est survenue.');
    }
  }

  // ─── BUILD ────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final hauteurClavier = MediaQuery.of(context).viewInsets.bottom;

    final docProviderWatch = context.watch<DocumentProvider>();
    final enTraindUploader = docProviderWatch.enTraindUploader;
    final progression = docProviderWatch.progressionUpload;
    final erreurGlobale = docProviderWatch.erreur;

    final affichageErreur = erreurGlobale ?? _erreurLocale;

    return Padding(
      padding: EdgeInsets.only(bottom: hauteurClavier),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Poignee(),
            _EnTete(uploading: enTraindUploader),
            const Divider(height: 1, color: KademiColors.separateur),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ① Fichier
                      _ZoneSelecteurFichier(
                        fichier: _fichierSelectionne,
                        onChoisir: enTraindUploader ? null : _choisirFichier,
                      ),
                      const SizedBox(height: 20),

                      // ② Titre
                      const _LabelChamp(texte: 'Titre du document'),
                      const SizedBox(height: 8),
                      _ChampTitre(
                        controller: _titreCtrl,
                        enabled: !enTraindUploader,
                      ),
                      const SizedBox(height: 20),

                      // ③ Visibilité : mandat (délégué) ou choix historique
                      if (_estDelegue) ...[
                        const _LabelChamp(texte: 'Publier au nom de'),
                        const SizedBox(height: 8),
                        _sectionMandat(enTraindUploader),
                      ] else ...[
                        const _LabelChamp(texte: 'Visible par'),
                        const SizedBox(height: 8),
                        _SelectorPublic(
                          valeur: _publicCible,
                          onChanger: enTraindUploader
                              ? null
                              : (v) => setState(() => _publicCible = v),
                        ),
                      ],
                      const SizedBox(height: 20),

                      // ④ Progression
                      if (enTraindUploader) ...[
                        _BarreUpload(progression: progression),
                        const SizedBox(height: 16),
                      ],

                      // ⑤ Erreurs
                      if (affichageErreur != null) ...[
                        _MessageErreur(message: affichageErreur),
                        const SizedBox(height: 16),
                      ],
                    ],
                  ),
                ),
              ),
            ),

            // ⑥ Bouton
            _BoutonUpload(
              uploading: enTraindUploader,
              fichierChoisi: _peutUploader,
              onUpload: _uploader,
            ),
          ],
        ),
      ),
    );
  }

  // ── Section mandat (délégué) ──────────────────────────────
  Widget _sectionMandat(bool enTraindUploader) {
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
      return _AvisMandat(
        texte: _erreurMandats!,
        onReessayer: () {
          final user = context.read<AuthProvider>().currentUser;
          if (user != null) _chargerMandats(user.id);
        },
      );
    }
    if (_mandats.isEmpty) {
      return const _AvisMandat(
        texte:
            'Tu n\'as aucun mandat actif. Un mandat validé par '
            'l\'administration est nécessaire pour publier un document.',
      );
    }
    return Column(
      children: _mandats.map((m) {
        final actif = _mandatChoisi?.id == m.id;
        final expire = m.expireLe.toLocal();
        return GestureDetector(
          onTap: enTraindUploader
              ? null
              : () {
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
                  color: actif
                      ? KademiColors.bleuProfond
                      : KademiColors.separateur,
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// WIDGETS INTERNES
// ═══════════════════════════════════════════════════════════════

class _AvisMandat extends StatelessWidget {
  final String texte;
  final VoidCallback? onReessayer;
  const _AvisMandat({required this.texte, this.onReessayer});

  @override
  Widget build(BuildContext context) {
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
          if (onReessayer != null)
            TextButton(
              onPressed: onReessayer,
              child: const Text(
                'Réessayer',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  color: KademiColors.bleuProfond,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Poignee extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Container(
        width: 36,
        height: 4,
        decoration: BoxDecoration(
          color: KademiColors.separateur,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}

class _EnTete extends StatelessWidget {
  final bool uploading;
  const _EnTete({required this.uploading});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: KademiColors.bleuProfond.withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.upload_file_rounded,
              size: 20,
              color: KademiColors.bleuProfond,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Partager un document',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: KademiColors.textePrincipal,
                  ),
                ),
                Text(
                  'PDF, Image ou Word · max 20 Mo',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    color: KademiColors.texteSecondaire,
                  ),
                ),
              ],
            ),
          ),
          if (!uploading)
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: KademiColors.fondChamp,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: KademiColors.texteSecondaire,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ZoneSelecteurFichier extends StatelessWidget {
  final PlatformFile? fichier;
  final VoidCallback? onChoisir;

  const _ZoneSelecteurFichier({required this.fichier, required this.onChoisir});

  @override
  Widget build(BuildContext context) {
    if (fichier != null) {
      return _FichierSelectionne(fichier: fichier!, onChanger: onChoisir);
    }
    return _ZoneVide(onChoisir: onChoisir);
  }
}

class _ZoneVide extends StatelessWidget {
  final VoidCallback? onChoisir;
  const _ZoneVide({required this.onChoisir});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onChoisir,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 32),
        decoration: BoxDecoration(
          color: KademiColors.fondChamp,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: KademiColors.bleuProfond.withOpacity(0.2),
            width: 1.5,
          ),
        ),
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: KademiColors.bleuProfond.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.add_rounded,
                size: 28,
                color: KademiColors.bleuProfond,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Appuyer pour choisir un fichier',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: KademiColors.bleuProfond,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'PDF · JPG · PNG · DOC · DOCX',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 11,
                color: KademiColors.texteSecondaire,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FichierSelectionne extends StatelessWidget {
  final PlatformFile fichier;
  final VoidCallback? onChanger;

  const _FichierSelectionne({required this.fichier, required this.onChanger});

  @override
  Widget build(BuildContext context) {
    final config = _configType(fichier.extension ?? '');
    final taille = fichier.size >= 1024 * 1024
        ? '${(fichier.size / (1024 * 1024)).toStringAsFixed(1)} Mo'
        : '${(fichier.size / 1024).toStringAsFixed(0)} Ko';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: (config['couleur'] as Color).withOpacity(0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: (config['couleur'] as Color).withOpacity(0.25),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: (config['couleur'] as Color).withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  config['icone'] as IconData,
                  color: config['couleur'] as Color,
                  size: 20,
                ),
                Text(
                  config['label'] as String,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 8,
                    fontWeight: FontWeight.w700,
                    color: config['couleur'] as Color,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fichier.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: KademiColors.textePrincipal,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  taille,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    color: KademiColors.texteSecondaire,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: onChanger,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: KademiColors.fondChamp,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Changer',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: KademiColors.bleuProfond,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Map<String, dynamic> _configType(String ext) {
    switch (ext.toLowerCase()) {
      case 'pdf':
        return {
          'icone': Icons.picture_as_pdf_rounded,
          'couleur': const Color(0xFFDC2626),
          'label': 'PDF',
        };
      case 'jpg':
      case 'jpeg':
      case 'png':
        return {
          'icone': Icons.image_rounded,
          'couleur': const Color(0xFF059669),
          'label': 'IMG',
        };
      case 'doc':
      case 'docx':
        return {
          'icone': Icons.description_rounded,
          'couleur': const Color(0xFF2563EB),
          'label': 'DOC',
        };
      default:
        return {
          'icone': Icons.insert_drive_file_rounded,
          'couleur': KademiColors.bleuMoyen,
          'label': 'FILE',
        };
    }
  }
}

class _LabelChamp extends StatelessWidget {
  final String texte;
  const _LabelChamp({required this.texte});

  @override
  Widget build(BuildContext context) {
    return Text(
      texte,
      style: const TextStyle(
        fontFamily: 'Poppins',
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: KademiColors.textePrincipal,
      ),
    );
  }
}

class _ChampTitre extends StatelessWidget {
  final TextEditingController controller;
  final bool enabled;

  const _ChampTitre({required this.controller, required this.enabled});

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      textCapitalization: TextCapitalization.sentences,
      style: const TextStyle(
        fontFamily: 'Poppins',
        fontSize: 13,
        color: KademiColors.textePrincipal,
      ),
      decoration: InputDecoration(
        hintText: 'Ex : Cours Analyse S2, TD Chimie…',
        hintStyle: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 13,
          color: KademiColors.texteSecondaire,
        ),
        filled: true,
        fillColor: KademiColors.fondChamp,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: KademiColors.separateur,
            width: 0.8,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: KademiColors.bleuProfond,
            width: 1.5,
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
      ),
      validator: (v) {
        if (v == null || v.trim().isEmpty) {
          return 'Le titre est obligatoire';
        }
        if (v.trim().length < 3) {
          return 'Titre trop court (min 3 caractères)';
        }
        return null;
      },
    );
  }
}

class _SelectorPublic extends StatelessWidget {
  final String valeur;
  final void Function(String)? onChanger;

  const _SelectorPublic({required this.valeur, required this.onChanger});

  @override
  Widget build(BuildContext context) {
    final options = [
      (
        'ma_promo',
        'Ma promotion',
        Icons.school_rounded,
        KademiColors.bleuProfond,
      ),
      (
        'campus',
        'Tout le campus',
        Icons.location_city_rounded,
        const Color(0xFF059669),
      ),
      (
        'filiere',
        'Ma filière',
        Icons.account_tree_rounded,
        const Color(0xFF7C3AED),
      ),
    ];

    return Column(
      children: options.map((opt) {
        final (code, label, icone, couleur) = opt;
        final selectionne = valeur == code;

        return GestureDetector(
          onTap: onChanger != null ? () => onChanger!(code) : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: selectionne
                  ? couleur.withOpacity(0.06)
                  : KademiColors.fondChamp,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selectionne
                    ? couleur.withOpacity(0.4)
                    : KademiColors.separateur,
                width: selectionne ? 1.5 : 0.8,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  icone,
                  size: 18,
                  color: selectionne ? couleur : KademiColors.texteSecondaire,
                ),
                const SizedBox(width: 10),
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13,
                    fontWeight: selectionne ? FontWeight.w600 : FontWeight.w400,
                    color: selectionne ? couleur : KademiColors.textePrincipal,
                  ),
                ),
                const Spacer(),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selectionne ? couleur : Colors.transparent,
                    border: Border.all(
                      color: selectionne ? couleur : KademiColors.separateur,
                      width: 1.5,
                    ),
                  ),
                  child: selectionne
                      ? const Icon(
                          Icons.check_rounded,
                          size: 12,
                          color: Colors.white,
                        )
                      : null,
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _BarreUpload extends StatelessWidget {
  final double progression;
  const _BarreUpload({required this.progression});

  @override
  Widget build(BuildContext context) {
    final pct = (progression * 100).toInt();
    final label = pct < 40
        ? 'Lecture du fichier…'
        : pct < 70
        ? 'Envoi en cours…'
        : pct < 90
        ? 'Enregistrement…'
        : 'Finalisation…';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                color: KademiColors.bleuProfond,
                fontWeight: FontWeight.w500,
              ),
            ),
            Text(
              '$pct %',
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                color: KademiColors.bleuProfond,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: progression,
            minHeight: 6,
            backgroundColor: KademiColors.fondChamp,
            valueColor: const AlwaysStoppedAnimation<Color>(
              KademiColors.bleuProfond,
            ),
          ),
        ),
      ],
    );
  }
}

class _MessageErreur extends StatelessWidget {
  final String message;
  const _MessageErreur({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: KademiColors.erreur.withOpacity(0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: KademiColors.erreur.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 16,
            color: KademiColors.erreur,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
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

class _BoutonUpload extends StatelessWidget {
  final bool uploading;
  final bool fichierChoisi;
  final VoidCallback onUpload;

  const _BoutonUpload({
    required this.uploading,
    required this.fichierChoisi,
    required this.onUpload,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: (uploading || !fichierChoisi) ? null : onUpload,
            style: ElevatedButton.styleFrom(
              backgroundColor: KademiColors.bleuProfond,
              disabledBackgroundColor: KademiColors.bleuProfond.withOpacity(
                0.5,
              ),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: uploading
                ? const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(width: 10),
                      Text(
                        'Envoi en cours…',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  )
                : const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.cloud_upload_rounded, size: 20),
                      SizedBox(width: 8),
                      Text(
                        'Partager le document',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
