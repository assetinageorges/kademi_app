// lib/views/home/widgets/onboarding_dialog.dart
import 'package:flutter/material.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';

/// Dialog de complétion de profil.
/// N'utilise PAS Consumer<AuthProvider> ni context.read() pendant le build.
/// Toute interaction avec AuthProvider se fait via les callbacks fournis
/// par HomeScreen qui a accès au Provider.
class OnboardingDialog extends StatefulWidget {
  final String nom;
  final String? photoUrl;
  final Future<void> Function(String niveau) onConfirmer;
  final VoidCallback onUpdatePhoto;

  const OnboardingDialog({
    super.key,
    required this.nom,
    required this.photoUrl,
    required this.onConfirmer,
    required this.onUpdatePhoto,
  });

  static Future<bool> afficher(
    BuildContext context, {
    required String nom,
    required String? photoUrl,
    required Future<void> Function(String niveau) onConfirmer,
    required VoidCallback onUpdatePhoto,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => OnboardingDialog(
        nom: nom,
        photoUrl: photoUrl,
        onConfirmer: onConfirmer,
        onUpdatePhoto: onUpdatePhoto,
      ),
    );
    return result ?? false;
  }

  @override
  State<OnboardingDialog> createState() => _OnboardingDialogState();
}

class _OnboardingDialogState extends State<OnboardingDialog> {
  String? _niveauChoisi;
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    final bool aPhoto =
        widget.photoUrl != null && widget.photoUrl!.isNotEmpty;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Titre
            Row(
              children: [
                Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: KademiColors.bleuProfond.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.school_outlined,
                      color: KademiColors.bleuProfond, size: 20),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text('Complétez votre profil',
                      style: TextStyle(
                          fontFamily: 'Poppins', fontWeight: FontWeight.bold,
                          fontSize: 15, color: KademiColors.bleuProfond)),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Avatar
            GestureDetector(
              onTap: widget.onUpdatePhoto,
              child: Stack(
                alignment: Alignment.bottomRight,
                children: [
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(colors: [
                        KademiColors.bleuCyan, KademiColors.bleuProfond,
                      ]),
                    ),
                    child: CircleAvatar(
                      radius: 44,
                      backgroundColor: KademiColors.fondChamp,
                      backgroundImage:
                          aPhoto ? NetworkImage(widget.photoUrl!) : null,
                      child: !aPhoto
                          ? Text(widget.nom.substring(0, 1).toUpperCase(),
                              style: const TextStyle(
                                  color: KademiColors.bleuProfond,
                                  fontFamily: 'Poppins',
                                  fontWeight: FontWeight.bold,
                                  fontSize: 28))
                          : null,
                    ),
                  ),
                  Container(
                    width: 26, height: 26,
                    decoration: BoxDecoration(
                      color: KademiColors.bleuProfond,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: const Icon(Icons.camera_alt_rounded,
                        size: 12, color: Colors.white),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Nom
            Text(widget.nom,
                style: const TextStyle(
                    fontFamily: 'Poppins', fontWeight: FontWeight.w600,
                    fontSize: 15, color: KademiColors.textePrincipal)),
            const SizedBox(height: 20),

            // Dropdown — état 100% local
            DropdownButtonFormField<String>(
              value: _niveauChoisi,
              decoration: InputDecoration(
                hintText: 'Sélectionnez votre niveau',
                hintStyle: const TextStyle(fontFamily: 'Poppins', fontSize: 13,
                    color: KademiColors.texteSecondaire),
                filled: true,
                fillColor: KademiColors.fondChamp,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                        color: KademiColors.bleuProfond, width: 1.5)),
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 12),
                prefixIcon: const Icon(Icons.school_outlined,
                    color: KademiColors.bleuMoyen, size: 18),
              ),
              items: ['Licence 1', 'Licence 2', 'Licence 3', 'Master 1', 'Master 2']
                  .map((n) => DropdownMenuItem(
                        value: n,
                        child: Text(n,
                            style: const TextStyle(
                                fontFamily: 'Poppins', fontSize: 13)),
                      ))
                  .toList(),
              onChanged: (v) => setState(() => _niveauChoisi = v),
            ),
            const SizedBox(height: 20),

            // Bouton confirmer
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: KademiColors.bleuProfond,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                onPressed:
                    _niveauChoisi == null || _isLoading ? null : _confirmer,
                child: _isLoading
                    ? const SizedBox(
                        width: 20, height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Text('Confirmer',
                        style: TextStyle(
                            color: Colors.white, fontFamily: 'Poppins',
                            fontWeight: FontWeight.w600)),
              ),
            ),

            // Plus tard
            TextButton(
              onPressed:
                  _isLoading ? null : () => Navigator.of(context).pop(false),
              child: const Text('Plus tard',
                  style: TextStyle(fontFamily: 'Poppins', fontSize: 13,
                      color: KademiColors.texteSecondaire)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmer() async {
    if (_niveauChoisi == null) return;
    setState(() => _isLoading = true);
    try {
      await widget.onConfirmer(_niveauChoisi!);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Erreur : $e'),
          backgroundColor: KademiColors.erreur,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10)),
        ));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
}