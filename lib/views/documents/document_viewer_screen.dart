// lib/views/documents/document_viewer_screen.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:http/http.dart' as http;
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/modeles/document_model.dart';
import 'package:kademi_app/data/providers/document_provider.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

class DocumentViewerScreen extends StatefulWidget {
  final DocumentModel doc;

  const DocumentViewerScreen({super.key, required this.doc});

  @override
  State<DocumentViewerScreen> createState() => _DocumentViewerScreenState();
}

class _DocumentViewerScreenState extends State<DocumentViewerScreen> {
  // États communs
  bool _chargement = true;
  String? _erreur;
  String? _cheminLocal;

  // PDF
  int _pageActuelle = 0;
  int _totalPages = 0;
  PDFViewController? _pdfCtrl;
  bool _barreVisible = true;

  @override
  void initState() {
    super.initState();
    _preparer();
  }

  // ── Prépare le fichier : local ou téléchargement temporaire ──
  Future<void> _preparer() async {
    try {
      // Si déjà téléchargé localement
      if (widget.doc.estTelecharge && widget.doc.cheminLocal != null) {
        setState(() {
          _cheminLocal = widget.doc.cheminLocal;
          _chargement = false;
        });
        return;
      }

      // Sinon : téléchargement temporaire pour lecture
      setState(() => _chargement = true);
      final chemin = await _telechargerTemp(widget.doc.fichierUrl);
      setState(() {
        _cheminLocal = chemin;
        _chargement = false;
      });
    } catch (e) {
      setState(() {
        _erreur = 'Impossible de charger le document';
        _chargement = false;
      });
    }
  }

  Future<String> _telechargerTemp(String url) async {
    final response = await http.get(Uri.parse(url));
    if (response.statusCode != 200) {
      throw Exception('Erreur HTTP ${response.statusCode}');
    }
    final dir = await getTemporaryDirectory();
    final extension = _extensionDepuisUrl(url);
    final fichier = File(
        '${dir.path}/kademi_temp_${widget.doc.id}.$extension');
    await fichier.writeAsBytes(response.bodyBytes);
    return fichier.path;
  }

  String _extensionDepuisUrl(String url) {
    final uri = Uri.parse(url);
    final path = uri.path;
    final dot = path.lastIndexOf('.');
    if (dot != -1 && dot < path.length - 1) {
      return path.substring(dot + 1).toLowerCase();
    }
    return 'pdf';
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: const Color(0xFF1A1A2E),
        body: Stack(
          children: [
            // ── Contenu principal ─────────────────────
            _buildContenu(),

            // ── Barre supérieure ──────────────────────
            AnimatedPositioned(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeInOut,
              top: _barreVisible ? 0 : -120,
              left: 0,
              right: 0,
              child: _BarreSuperieure(
                doc: widget.doc,
                pageActuelle: _pageActuelle,
                totalPages: _totalPages,
                onRetour: () => Navigator.pop(context),
                onTelechager: () =>
                    context.read<DocumentProvider>().telecharger(widget.doc),
              ),
            ),

            // ── Barre inférieure PDF ──────────────────
            if (widget.doc.typeFichier == TypeFichier.pdf &&
                _totalPages > 0 &&
                !_chargement)
              AnimatedPositioned(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOut,
                bottom: _barreVisible ? 0 : -80,
                left: 0,
                right: 0,
                child: _BarreInferieurePDF(
                  pageActuelle: _pageActuelle,
                  totalPages: _totalPages,
                  onPagePrecedente: () {
                    if (_pageActuelle > 0) {
                      _pdfCtrl?.setPage(_pageActuelle - 1);
                    }
                  },
                  onPageSuivante: () {
                    if (_pageActuelle < _totalPages - 1) {
                      _pdfCtrl?.setPage(_pageActuelle + 1);
                    }
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ── Contenu selon le type ─────────────────────────────────
  Widget _buildContenu() {
    if (_chargement) return const _ChargementViewer();
    if (_erreur != null) return _ErreurViewer(message: _erreur!);
    if (_cheminLocal == null) return const _ErreurViewer(message: 'Fichier non disponible');

    switch (widget.doc.typeFichier) {
      case TypeFichier.pdf:
        return _VisionneusePDF(
          chemin: _cheminLocal!,
          onReady: (ctrl, total) => setState(() {
            _pdfCtrl = ctrl;
            _totalPages = total;
          }),
          onPageChanged: (page) => setState(() => _pageActuelle = page),
          onTap: () => setState(() => _barreVisible = !_barreVisible),
        );
      case TypeFichier.image:
        return _VisionneaseImage(
          chemin: _cheminLocal!,
          onTap: () => setState(() => _barreVisible = !_barreVisible),
        );
      default:
        return _FichierNonSupporte(doc: widget.doc);
    }
  }
}

// ─── Visionneuse PDF ─────────────────────────────────────────
class _VisionneusePDF extends StatelessWidget {
  final String chemin;
  final void Function(PDFViewController, int) onReady;
  final void Function(int) onPageChanged;
  final VoidCallback onTap;

  const _VisionneusePDF({
    required this.chemin,
    required this.onReady,
    required this.onPageChanged,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: PDFView(
        filePath: chemin,
        enableSwipe: true,
        swipeHorizontal: false,
        autoSpacing: true,
        pageFling: true,
        pageSnap: true,
        backgroundColor: const Color(0xFF1A1A2E),
        onRender: (pages) {
          if (pages != null) onReady(_PDFViewControllerPlaceholder(), pages);
        },
        onViewCreated: (ctrl) => onReady(ctrl, 0),
        onPageChanged: (page, total) {
          if (page != null) onPageChanged(page);
        },
        onError: (e) => debugPrint('PDF error: $e'),
      ),
    );
  }
}

// Placeholder pour éviter l'erreur de type
class _PDFViewControllerPlaceholder implements PDFViewController {
  @override dynamic noSuchMethod(Invocation i) => null;
}

// ─── Visionneuse image ────────────────────────────────────────
class _VisionneaseImage extends StatelessWidget {
  final String chemin;
  final VoidCallback onTap;

  const _VisionneaseImage({required this.chemin, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: InteractiveViewer(
        minScale: 0.5,
        maxScale: 4.0,
        child: Center(
          child: Image.file(
            File(chemin),
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const _ErreurViewer(
              message: 'Impossible d\'afficher l\'image',
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Barre supérieure ─────────────────────────────────────────
class _BarreSuperieure extends StatelessWidget {
  final DocumentModel doc;
  final int pageActuelle;
  final int totalPages;
  final VoidCallback onRetour;
  final VoidCallback onTelechager;

  const _BarreSuperieure({
    required this.doc,
    required this.pageActuelle,
    required this.totalPages,
    required this.onRetour,
    required this.onTelechager,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xDD000000), Colors.transparent],
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            children: [
              // Retour
              _BoutonViewer(
                icon: Icons.arrow_back_ios_new_rounded,
                onTap: onRetour,
              ),
              const SizedBox(width: 10),

              // Titre + sous-titre
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      doc.titre,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      totalPages > 0
                          ? '${pageActuelle + 1} / $totalPages pages'
                          : doc.auteurNom,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11,
                        color: Colors.white.withOpacity(0.7),
                      ),
                    ),
                  ],
                ),
              ),

              // Télécharger
              if (!doc.estTelecharge)
                Consumer<DocumentProvider>(
                  builder: (_, prov, __) {
                    final enCours = prov.estEnTelechargement(doc.id);
                    return _BoutonViewer(
                      icon: enCours
                          ? Icons.hourglass_top_rounded
                          : Icons.download_rounded,
                      onTap: enCours ? null : onTelechager,
                    );
                  },
                )
              else
                _BoutonViewer(
                  icon: Icons.check_circle_rounded,
                  couleur: const Color(0xFF059669),
                  onTap: null,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Barre inférieure PDF ────────────────────────────────────
class _BarreInferieurePDF extends StatelessWidget {
  final int pageActuelle;
  final int totalPages;
  final VoidCallback onPagePrecedente;
  final VoidCallback onPageSuivante;

  const _BarreInferieurePDF({
    required this.pageActuelle,
    required this.totalPages,
    required this.onPagePrecedente,
    required this.onPageSuivante,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [Color(0xDD000000), Colors.transparent],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _BoutonViewer(
            icon: Icons.chevron_left_rounded,
            onTap: pageActuelle > 0 ? onPagePrecedente : null,
            taille: 32,
          ),

          // Indicateur de page
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.5),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                  color: Colors.white.withOpacity(0.2)),
            ),
            child: Text(
              '${pageActuelle + 1} / $totalPages',
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),

          _BoutonViewer(
            icon: Icons.chevron_right_rounded,
            onTap: pageActuelle < totalPages - 1 ? onPageSuivante : null,
            taille: 32,
          ),
        ],
      ),
    );
  }
}

// ─── Bouton rond du viewer ────────────────────────────────────
class _BoutonViewer extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final Color couleur;
  final double taille;

  const _BoutonViewer({
    required this.icon,
    required this.onTap,
    this.couleur = Colors.white,
    this.taille = 40,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedOpacity(
        opacity: onTap == null ? 0.4 : 1.0,
        duration: const Duration(milliseconds: 200),
        child: Container(
          width: taille,
          height: taille,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.15),
            shape: BoxShape.circle,
            border: Border.all(
                color: Colors.white.withOpacity(0.2)),
          ),
          child: Icon(icon, color: couleur, size: taille * 0.5),
        ),
      ),
    );
  }
}

// ─── États ───────────────────────────────────────────────────
class _ChargementViewer extends StatelessWidget {
  const _ChargementViewer();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(
            color: Colors.white,
            strokeWidth: 2,
          ),
          SizedBox(height: 16),
          Text(
            'Ouverture du document...',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 14,
              color: Colors.white70,
            ),
          ),
        ],
      ),
    );
  }
}

class _ErreurViewer extends StatelessWidget {
  final String message;

  const _ErreurViewer({required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline_rounded,
              size: 48, color: Colors.white54),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 14,
              color: Colors.white70,
            ),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back_rounded,
                color: Colors.white, size: 16),
            label: const Text('Retour',
                style: TextStyle(
                    fontFamily: 'Poppins', color: Colors.white)),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Colors.white38),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
    );
  }
}

class _FichierNonSupporte extends StatelessWidget {
  final DocumentModel doc;

  const _FichierNonSupporte({required this.doc});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.insert_drive_file_rounded,
              size: 64, color: Colors.white38),
          const SizedBox(height: 16),
          const Text(
            'Aperçu non disponible\npour ce type de fichier',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 14,
              color: Colors.white70,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () {
              context.read<DocumentProvider>().telecharger(doc);
              Navigator.pop(context);
            },
            icon: const Icon(Icons.download_rounded, size: 16),
            label: const Text('Télécharger',
                style: TextStyle(
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w600)),
            style: ElevatedButton.styleFrom(
              backgroundColor: KademiColors.bleuProfond,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
    );
  }
}