import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/modeles/user_model.dart';
import 'package:kademi_app/data/providers/auth_provider.dart';
import 'package:kademi_app/data/providers/message_provider.dart';
import 'package:kademi_app/data/services/message_service.dart';

import 'conversation_screen.dart';
import 'widgets/step_indicator.dart';

class CreerCommunauteScreen extends StatefulWidget {
  final String type; // 'association' | 'communautaire'
  final String monId;
  final String monNom;

  const CreerCommunauteScreen({
    super.key,
    required this.type,
    required this.monId,
    required this.monNom,
  });

  @override
  State<CreerCommunauteScreen> createState() => _CreerCommunauteScreenState();
}

class _CreerCommunauteScreenState extends State<CreerCommunauteScreen> {
  final PageController _pageCtrl = PageController();
  final MessageService _service = MessageService();
  int _etape = 0;

  final _nomCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  Uint8List? _photoBytes;
  final List<Map<String, dynamic>> _membresChoisis = [];

  PorteeDiffusion? _porteeChoisie;
  String? _cibleChoisieId;
  String _modeAdhesion = 'libre';

  bool _creation = false;
  bool _succes = false;

  String get _titre => widget.type == 'association' ? 'Cercle' : 'Repère';

  bool get _etape1Valide =>
      _nomCtrl.text.trim().length >= 3 &&
      _descCtrl.text.trim().length >= 10 &&
      _porteeChoisie != null &&
      (_porteeChoisie == PorteeDiffusion.general ||
          _porteeChoisie == PorteeDiffusion.interUniversitaire ||
          _cibleChoisieId != null);

  @override
  void dispose() {
    _pageCtrl.dispose();
    _nomCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _choisirPhoto() async {
    final picker = ImagePicker();
    final fichier = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 75,
      maxWidth: 800,
    );
    if (fichier == null) return;
    final bytes = await fichier.readAsBytes();
    if (mounted) setState(() => _photoBytes = bytes);
  }

  void _suivant() {
    if (_etape == 0 && !_etape1Valide) return;
    if (_etape < 2) {
      setState(() => _etape++);
      _pageCtrl.nextPage(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  void _precedent() {
    if (_etape == 0) {
      Navigator.pop(context);
      return;
    }
    setState(() => _etape--);
    _pageCtrl.previousPage(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  Future<void> _creer() async {
    setState(() => _creation = true);

    // 🚀 SÉCURITÉ : Capturer le Provider AVANT le traitement asynchrone
    final messageProvider = context.read<MessageProvider>();

    try {
      String? photoUrl;
      if (_photoBytes != null) {
        photoUrl = await _service.uploaderPhotoCommunaute(
          widget.monId,
          _photoBytes!,
        );
      }

      if (!mounted) return;

      final conv = await messageProvider.creerGroupe(
        creePar: widget.monId,
        creeurNom: widget.monNom,
        nom: _nomCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        photoUrl: photoUrl,
        porteeDiffusion: _porteeChoisie,
        cibleDiffusionId: _cibleChoisieId,
        modeAdhesion: _modeAdhesion,
        type: widget.type,
        membres: _membresChoisis
            .map(
              (m) => {
                'id': m['id']?.toString() ?? '',
                'nom': m['name']?.toString() ?? 'Étudiant',
              },
            )
            .toList(),
      );

      if (!mounted) return;

      setState(() {
        _creation = false;
        _succes = true;
      });

      await Future.delayed(const Duration(milliseconds: 1400));
      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ConversationScreen(
            conversation: conv,
            monId: widget.monId,
            monNom: widget.monNom,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _creation = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
            style: const TextStyle(fontFamily: 'Poppins'),
          ),
          backgroundColor: KademiColors.erreur,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<bool> _confirmerAbandon() async {
    if (_nomCtrl.text.isEmpty &&
        _descCtrl.text.isEmpty &&
        _photoBytes == null) {
      return true;
    }
    final confirme = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Abandonner la création ?',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
        content: const Text(
          'Les informations saisies seront perdues.',
          style: TextStyle(fontFamily: 'Poppins', fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              'Continuer',
              style: TextStyle(fontFamily: 'Poppins'),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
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
    return confirme ?? false;
  }

  @override
  Widget build(BuildContext context) {
    if (_succes) return _EcranSucces(titre: _titre);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmerAbandon() && mounted) Navigator.pop(context);
      },
      child: Scaffold(
        backgroundColor: KademiColors.fondGeneral,
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(110),
          child: Container(
            color: Colors.white,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: _precedent,
                          icon: const Icon(
                            Icons.arrow_back_ios_new_rounded,
                            size: 18,
                          ),
                        ),
                        Text(
                          'Créer un $_titre',
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: KademiColors.textePrincipal,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    StepIndicator(
                      etapeActuelle: _etape,
                      labels: const ['Identité', 'Membres', 'Récap'],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        body: PageView(
          controller: _pageCtrl,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _EtapeIdentite(
              monId: widget.monId,
              service: _service,
              nomCtrl: _nomCtrl,
              descCtrl: _descCtrl,
              photoBytes: _photoBytes,
              onChoisirPhoto: _choisirPhoto,
              onChanged: () => setState(() {}),
              porteesAutorisees:
                  context.read<AuthProvider>().currentUser?.porteesAutorisees ??
                  [],
              porteeChoisie: _porteeChoisie,
              onPorteeChanged: (p) => setState(() {
                _porteeChoisie = p;
                _cibleChoisieId = null;
              }),
              cibleChoisieId: _cibleChoisieId,
              onCibleChanged: (id) => setState(() => _cibleChoisieId = id),
              modeAdhesion: _modeAdhesion,
              onModeAdhesionChanged: (m) => setState(() => _modeAdhesion = m),
            ),
            _EtapeMembres(
              monId: widget.monId,
              membresChoisis: _membresChoisis,
              onToggle: (m) => setState(() {
                final existe = _membresChoisis.any((e) => e['id'] == m['id']);
                if (existe) {
                  _membresChoisis.removeWhere((e) => e['id'] == m['id']);
                } else {
                  _membresChoisis.add(m);
                }
              }),
            ),
            _EtapeRecap(
              titre: _titre,
              nom: _nomCtrl.text,
              description: _descCtrl.text,
              photoBytes: _photoBytes,
              nbMembres: _membresChoisis.length,
              creation: _creation,
              onCreer: _creer,
            ),
          ],
        ),
        bottomNavigationBar: _etape < 2
            ? SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _etape == 0 && !_etape1Valide
                          ? null
                          : _suivant,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: KademiColors.bleuProfond,
                        disabledBackgroundColor: KademiColors.bleuMoyen
                            .withOpacity(0.4),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Continuer',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              )
            : null,
      ),
    );
  }
}

// ─── Étape 1 : Identité + Portée + Adhésion ─────────────────
class _EtapeIdentite extends StatelessWidget {
  final String monId;
  final MessageService service;
  final TextEditingController nomCtrl;
  final TextEditingController descCtrl;
  final Uint8List? photoBytes;
  final VoidCallback onChoisirPhoto;
  final VoidCallback onChanged;
  final List<PorteeDiffusion> porteesAutorisees;
  final PorteeDiffusion? porteeChoisie;
  final void Function(PorteeDiffusion) onPorteeChanged;
  final String? cibleChoisieId;
  final void Function(String) onCibleChanged;
  final String modeAdhesion;
  final void Function(String) onModeAdhesionChanged;

  const _EtapeIdentite({
    required this.monId,
    required this.service,
    required this.nomCtrl,
    required this.descCtrl,
    required this.photoBytes,
    required this.onChoisirPhoto,
    required this.onChanged,
    required this.porteesAutorisees,
    required this.porteeChoisie,
    required this.onPorteeChanged,
    required this.cibleChoisieId,
    required this.onCibleChanged,
    required this.modeAdhesion,
    required this.onModeAdhesionChanged,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Center(
          child: GestureDetector(
            onTap: onChoisirPhoto,
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: KademiColors.fondChamp,
                image: photoBytes != null
                    ? DecorationImage(
                        image: MemoryImage(photoBytes!),
                        fit: BoxFit.cover,
                      )
                    : null,
                border: Border.all(color: KademiColors.separateur, width: 1),
              ),
              child: photoBytes == null
                  ? const Icon(
                      Icons.add_a_photo_rounded,
                      color: KademiColors.bleuMoyen,
                      size: 26,
                    )
                  : null,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            photoBytes == null
                ? 'Ajouter une photo (optionnel)'
                : 'Changer la photo',
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              color: KademiColors.texteSecondaire,
            ),
          ),
        ),
        const SizedBox(height: 28),
        const Text(
          'Nom',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: KademiColors.textePrincipal,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: nomCtrl,
          onChanged: (_) => onChanged(),
          maxLength: 60,
          style: const TextStyle(fontFamily: 'Poppins', fontSize: 14),
          decoration: InputDecoration(
            hintText: 'Ex : Club d\'Intelligence Artificielle',
            hintStyle: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              color: KademiColors.texteSecondaire,
            ),
            filled: true,
            fillColor: KademiColors.fondChamp,
            counterText: '',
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
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Description',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: KademiColors.textePrincipal,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Aide les étudiants à comprendre en un coup d\'œil ce que tu proposes.',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 11.5,
            color: KademiColors.texteSecondaire,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: descCtrl,
          onChanged: (_) => onChanged(),
          maxLines: 4,
          maxLength: 220,
          style: const TextStyle(fontFamily: 'Poppins', fontSize: 14),
          decoration: InputDecoration(
            hintText: 'Décris l\'objectif et à qui ça s\'adresse...',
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
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: KademiColors.bleuProfond,
                width: 1.5,
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'Qui peut voir et rejoindre ce canal ?',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: KademiColors.textePrincipal,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Ce choix ne pourra plus être modifié après création.',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 11.5,
            color: KademiColors.texteSecondaire,
          ),
        ),
        const SizedBox(height: 10),
        if (porteesAutorisees.isEmpty)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: KademiColors.erreur.withOpacity(0.06),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: KademiColors.erreur.withOpacity(0.2)),
            ),
            child: const Text(
              'Ton compte n\'a pas encore de portée de diffusion autorisée. Contacte l\'administration.',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12.5,
                color: KademiColors.erreur,
              ),
            ),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: porteesAutorisees.map((p) {
              final selectionne = porteeChoisie == p;
              return ChoiceChip(
                label: Text(p.libelle),
                selected: selectionne,
                onSelected: (_) => onPorteeChanged(p),
                labelStyle: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: selectionne
                      ? Colors.white
                      : KademiColors.textePrincipal,
                ),
                selectedColor: KademiColors.bleuProfond,
                backgroundColor: KademiColors.fondChamp,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                side: BorderSide.none,
              );
            }).toList(),
          ),
        if (porteeChoisie != null &&
            porteeChoisie != PorteeDiffusion.general &&
            porteeChoisie != PorteeDiffusion.interUniversitaire) ...[
          const SizedBox(height: 14),
          _SelecteurCible(
            monId: monId,
            service: service,
            portee: porteeChoisie!,
            cibleChoisieId: cibleChoisieId,
            onChanged: onCibleChanged,
          ),
        ],
        const SizedBox(height: 24),
        const Text(
          'Comment rejoint-on ce canal ?',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: KademiColors.textePrincipal,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _OptionAdhesion(
                titre: 'Ouvert',
                sousTitre: 'Rejoint direct',
                icone: Icons.lock_open_rounded,
                selectionne: modeAdhesion == 'libre',
                onTap: () => onModeAdhesionChanged('libre'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _OptionAdhesion(
                titre: 'Sur demande',
                sousTitre: 'Tu valides chaque entrée',
                icone: Icons.lock_outline_rounded,
                selectionne: modeAdhesion == 'sur_demande',
                onTap: () => onModeAdhesionChanged('sur_demande'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _OptionAdhesion extends StatelessWidget {
  final String titre;
  final String sousTitre;
  final IconData icone;
  final bool selectionne;
  final VoidCallback onTap;

  const _OptionAdhesion({
    required this.titre,
    required this.sousTitre,
    required this.icone,
    required this.selectionne,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selectionne
              ? KademiColors.bleuProfond.withOpacity(0.08)
              : KademiColors.fondChamp,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selectionne
                ? KademiColors.bleuProfond
                : KademiColors.separateur,
            width: selectionne ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icone,
              size: 20,
              color: selectionne
                  ? KademiColors.bleuProfond
                  : KademiColors.texteSecondaire,
            ),
            const SizedBox(height: 8),
            Text(
              titre,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: selectionne
                    ? KademiColors.bleuProfond
                    : KademiColors.textePrincipal,
              ),
            ),
            Text(
              sousTitre,
              style: const TextStyle(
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

// ─── Sélecteur de cible découplé ─────────────────────────────
class _SelecteurCible extends StatefulWidget {
  final String monId;
  final MessageService service;
  final PorteeDiffusion portee;
  final String? cibleChoisieId;
  final void Function(String) onChanged;

  const _SelecteurCible({
    required this.monId,
    required this.service,
    required this.portee,
    required this.cibleChoisieId,
    required this.onChanged,
  });

  @override
  State<_SelecteurCible> createState() => _SelecteurCibleState();
}

class _SelecteurCibleState extends State<_SelecteurCible> {
  List<Map<String, dynamic>> _options = [];
  bool _chargement = true;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  @override
  void didUpdateWidget(covariant _SelecteurCible old) {
    super.didUpdateWidget(old);
    if (old.portee != widget.portee) _charger();
  }

  Future<void> _charger() async {
    if (!mounted) return;
    setState(() => _chargement = true);

    // 🚀 DÉCOUPLAGE : Passage par le service plutôt qu'un accès Supabase direct
    final options = await widget.service.chargerCiblesPourPortee(
      portee: widget.portee,
      userId: widget.monId,
    );

    if (mounted) {
      setState(() {
        _options = options;
        _chargement = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_chargement) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: SizedBox(
          height: 20,
          width: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: KademiColors.bleuProfond,
          ),
        ),
      );
    }
    if (_options.isEmpty) {
      return const Text(
        'Aucune option disponible pour ton profil.',
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 12,
          color: KademiColors.texteSecondaire,
        ),
      );
    }
    return DropdownButtonFormField<String>(
      initialValue:
          _options.any((o) => o['id'].toString() == widget.cibleChoisieId)
          ? widget.cibleChoisieId
          : null,
      items: _options
          .map(
            (o) => DropdownMenuItem(
              value: o['id'].toString(),
              child: Text(
                o['label']?.toString() ?? '',
                style: const TextStyle(fontFamily: 'Poppins', fontSize: 13),
              ),
            ),
          )
          .toList(),
      onChanged: (v) {
        if (v != null) widget.onChanged(v);
      },
      decoration: InputDecoration(
        filled: true,
        fillColor: KademiColors.fondChamp,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

// ─── Étape 2 : Membres initiaux ────────────────────────────
class _EtapeMembres extends StatefulWidget {
  final String monId;
  final List<Map<String, dynamic>> membresChoisis;
  final void Function(Map<String, dynamic>) onToggle;

  const _EtapeMembres({
    required this.monId,
    required this.membresChoisis,
    required this.onToggle,
  });

  @override
  State<_EtapeMembres> createState() => _EtapeMembresState();
}

class _EtapeMembresState extends State<_EtapeMembres> {
  final _searchCtrl = TextEditingController();
  final MessageService _service = MessageService();
  List<Map<String, dynamic>> _resultats = [];
  bool _chargement = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _chercher(String query) async {
    if (query.trim().isEmpty) {
      if (mounted) setState(() => _resultats = []);
      return;
    }
    setState(() => _chargement = true);
    final res = await _service.chercherUtilisateurs(query);
    if (mounted) {
      setState(() {
        _resultats = res.where((u) => u['id'] != widget.monId).toList();
        _chargement = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Inviter des membres',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Optionnel — tu pourras en ajouter d\'autres après la création.',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  color: KademiColors.texteSecondaire,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _searchCtrl,
                onChanged: _chercher,
                style: const TextStyle(fontFamily: 'Poppins', fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'Rechercher un étudiant...',
                  hintStyle: const TextStyle(
                    fontFamily: 'Poppins',
                    color: KademiColors.texteSecondaire,
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: KademiColors.bleuMoyen,
                    size: 20,
                  ),
                  suffixIcon: _chargement
                      ? const Padding(
                          padding: EdgeInsets.all(12),
                          child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: KademiColors.bleuProfond,
                            ),
                          ),
                        )
                      : null,
                  filled: true,
                  fillColor: KademiColors.fondChamp,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (widget.membresChoisis.isNotEmpty)
          SizedBox(
            height: 64,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: widget.membresChoisis.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final m = widget.membresChoisis[i];
                final nom = (m['name'] ?? m['nom'] ?? 'É').toString();
                return Stack(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: KademiColors.bleuProfond,
                      child: Text(
                        nom.substring(0, 1).toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Positioned(
                      top: -2,
                      right: -2,
                      child: GestureDetector(
                        onTap: () => widget.onToggle(m),
                        child: Container(
                          width: 16,
                          height: 16,
                          decoration: const BoxDecoration(
                            color: KademiColors.erreur,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close_rounded,
                            size: 10,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        const SizedBox(height: 8),
        Expanded(
          child: ListView.builder(
            itemCount: _resultats.length,
            itemBuilder: (_, i) {
              final u = _resultats[i];
              final selectionne = widget.membresChoisis.any(
                (s) => s['id'] == u['id'],
              );
              final nom = (u['name'] ?? u['nom'] ?? 'Étudiant').toString();
              final photoUrl = u['photo_url']?.toString();

              return ListTile(
                onTap: () => widget.onToggle(u),
                leading: CircleAvatar(
                  radius: 20,
                  backgroundColor: KademiColors.bleuProfond,
                  backgroundImage: photoUrl != null
                      ? NetworkImage(photoUrl)
                      : null,
                  child: photoUrl == null
                      ? Text(
                          nom.substring(0, 1).toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        )
                      : null,
                ),
                title: Text(
                  nom,
                  style: const TextStyle(fontFamily: 'Poppins', fontSize: 14),
                ),
                trailing: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: selectionne
                        ? KademiColors.bleuProfond
                        : Colors.transparent,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selectionne
                          ? KademiColors.bleuProfond
                          : KademiColors.separateur,
                      width: 2,
                    ),
                  ),
                  child: selectionne
                      ? const Icon(
                          Icons.check_rounded,
                          size: 13,
                          color: Colors.white,
                        )
                      : null,
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ─── Étape 3 : Récapitulatif ────────────────────────────────
class _EtapeRecap extends StatelessWidget {
  final String titre;
  final String nom;
  final String description;
  final Uint8List? photoBytes;
  final int nbMembres;
  final bool creation;
  final VoidCallback onCreer;

  const _EtapeRecap({
    required this.titre,
    required this.nom,
    required this.description,
    required this.photoBytes,
    required this.nbMembres,
    required this.creation,
    required this.onCreer,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: KademiColors.separateur),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: KademiColors.fondChamp,
                    image: photoBytes != null
                        ? DecorationImage(
                            image: MemoryImage(photoBytes!),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: photoBytes == null
                      ? const Icon(
                          Icons.groups_rounded,
                          color: KademiColors.bleuMoyen,
                        )
                      : null,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nom.isEmpty ? 'Sans nom' : nom,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        description.isEmpty
                            ? 'Aucune description'
                            : description,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12.5,
                          color: KademiColors.texteSecondaire,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '$nbMembres membre${nbMembres > 1 ? 's' : ''} invité${nbMembres > 1 ? 's' : ''}',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: KademiColors.bleuProfond,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: creation ? null : onCreer,
              style: ElevatedButton.styleFrom(
                backgroundColor: KademiColors.bleuProfond,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: creation
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : Text(
                      'Créer le $titre',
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
    );
  }
}

// ─── Écran de succès ─────────────────────────────────────────
class _EcranSucces extends StatelessWidget {
  final String titre;

  const _EcranSucces({required this.titre});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: const Color(0xFF059669).withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_rounded,
                color: Color(0xFF059669),
                size: 44,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              '$titre créé !',
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Ouverture de la conversation...',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                color: KademiColors.texteSecondaire,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
