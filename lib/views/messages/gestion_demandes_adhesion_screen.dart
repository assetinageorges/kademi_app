// lib/views/messages/gestion_demandes_adhesion_screen.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/modeles/conversation_model.dart';
import 'package:kademi_app/data/services/adhesion_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Le créateur d'un canal en mode `sur_demande` traite ici les candidatures.
/// Points d'entrée : menu du canal (créateur uniquement, mode sur_demande).
class GestionDemandesAdhesionScreen extends StatefulWidget {
  const GestionDemandesAdhesionScreen({
    super.key,
    required this.conversation,
    required this.monId,
    this.service,
  });

  final ConversationModel conversation;
  final String monId;

  /// Injectable pour les tests.
  final AdhesionService? service;

  @override
  State<GestionDemandesAdhesionScreen> createState() =>
      _GestionDemandesAdhesionScreenState();
}

class _GestionDemandesAdhesionScreenState
    extends State<GestionDemandesAdhesionScreen> {
  late final AdhesionService _service = widget.service ?? AdhesionService();

  List<DemandeAdhesionModel> _demandes = [];
  bool _chargement = true;
  String? _erreur;

  /// Demandes en cours de traitement (chaque carte a son propre état).
  final Set<String> _enCours = {};
  late int _membresCount = widget.conversation.membresCount;

  RealtimeChannel? _canal;
  int _requete = 0; // ignore les réponses obsolètes

  String get _nomCanal => widget.conversation.nom ?? 'ce canal';
  int? get _limite => widget.conversation.limiteMembres;
  bool get _limiteAtteinte => _limite != null && _membresCount >= _limite!;

  @override
  void initState() {
    super.initState();
    _charger();
    _canal = _service.ecouterDemandes(widget.conversation.id, () {
      if (mounted) _charger(silencieux: true);
    });
  }

  @override
  void dispose() {
    _canal?.unsubscribe();
    super.dispose();
  }

  Future<void> _charger({bool silencieux = false}) async {
    final id = ++_requete;
    if (!silencieux) {
      setState(() {
        _chargement = true;
        _erreur = null;
      });
    }
    try {
      final liste = await _service.chargerDemandesEnAttente(
        widget.conversation.id,
      );
      if (!mounted || id != _requete) return;
      setState(() {
        _demandes = liste;
        _chargement = false;
        _erreur = null;
      });
    } on AdhesionException catch (e) {
      if (!mounted || id != _requete) return;
      setState(() {
        _chargement = false;
        // Un rafraîchissement silencieux raté ne doit pas masquer la liste.
        if (!silencieux || _demandes.isEmpty) _erreur = e.message;
      });
    }
  }

  void _toast(ScaffoldMessengerState messager, String texte,
      {bool erreur = false}) {
    messager
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            texte,
            style: const TextStyle(fontFamily: 'Poppins'),
          ),
          backgroundColor: erreur ? KademiColors.erreur : null,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _accepter(DemandeAdhesionModel d) async {
    if (_enCours.contains(d.id)) return;
    final messager = ScaffoldMessenger.of(context);
    HapticFeedback.lightImpact();
    setState(() => _enCours.add(d.id));

    try {
      await _service.accepter(demandeId: d.id, traiteParId: widget.monId);
      if (!mounted) return;
      setState(() {
        _demandes.removeWhere((x) => x.id == d.id);
        _enCours.remove(d.id);
        _membresCount++;
      });
      _toast(messager, '${d.nom} a rejoint « $_nomCanal ».');
      unawaited(
        _service.notifierDecision(
          candidatId: d.demandeurId,
          nomCanal: _nomCanal,
          conversationId: widget.conversation.id,
          acceptee: true,
        ),
      );
    } on AdhesionException catch (e) {
      if (!mounted) return;
      setState(() => _enCours.remove(d.id));
      _toast(messager, e.message, erreur: true);
    }
  }

  Future<void> _refuser(DemandeAdhesionModel d) async {
    if (_enCours.contains(d.id)) return;
    final confirme = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'Refuser la demande de ${d.nom} ?',
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
        content: Text(
          'Cette personne ne sera pas ajoutée à « $_nomCanal » et en sera '
          'informée. Elle pourra envoyer une nouvelle demande plus tard.',
          style: const TextStyle(fontFamily: 'Poppins', fontSize: 13, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'Garder en attente',
              style: TextStyle(fontFamily: 'Poppins'),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Refuser',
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
    if (confirme != true || !mounted) return;

    final messager = ScaffoldMessenger.of(context);
    setState(() => _enCours.add(d.id));
    try {
      await _service.refuser(demandeId: d.id, traiteParId: widget.monId);
      if (!mounted) return;
      setState(() {
        _demandes.removeWhere((x) => x.id == d.id);
        _enCours.remove(d.id);
      });
      _toast(messager, 'Demande de ${d.nom} refusée.');
      unawaited(
        _service.notifierDecision(
          candidatId: d.demandeurId,
          nomCanal: _nomCanal,
          conversationId: widget.conversation.id,
          acceptee: false,
        ),
      );
    } on AdhesionException catch (e) {
      if (!mounted) return;
      setState(() => _enCours.remove(d.id));
      _toast(messager, e.message, erreur: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KademiColors.fondGeneral,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: const IconThemeData(color: KademiColors.bleuProfond),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Demandes d\'adhésion',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: KademiColors.textePrincipal,
              ),
            ),
            Text(
              _nomCanal,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                color: KademiColors.texteSecondaire,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: KademiColors.bleuProfond,
          onRefresh: () => _charger(silencieux: true),
          child: _contenu(),
        ),
      ),
    );
  }

  Widget _contenu() {
    const physique = AlwaysScrollableScrollPhysics();

    if (_chargement) {
      return Semantics(
        label: 'Chargement des demandes',
        child: ListView(
          physics: physique,
          padding: const EdgeInsets.all(16),
          children: const [
            _SkeletonCarte(),
            SizedBox(height: 12),
            _SkeletonCarte(),
            SizedBox(height: 12),
            _SkeletonCarte(),
          ],
        ),
      );
    }

    if (_erreur != null && _demandes.isEmpty) {
      return ListView(
        physics: physique,
        padding: const EdgeInsets.all(28),
        children: [
          const SizedBox(height: 48),
          _EtatMessage(
            icone: Icons.cloud_off_rounded,
            titre: 'Chargement impossible',
            message: _erreur!,
            libelleAction: 'Réessayer',
            onAction: _charger,
          ),
        ],
      );
    }

    if (_demandes.isEmpty) {
      return ListView(
        physics: physique,
        padding: const EdgeInsets.all(28),
        children: [
          const SizedBox(height: 48),
          _EtatMessage(
            icone: Icons.inbox_rounded,
            titre: 'Aucune demande en attente',
            message:
                'Les nouvelles candidatures pour « $_nomCanal » apparaîtront '
                'ici dès qu\'un étudiant demandera à rejoindre.',
          ),
        ],
      );
    }

    return ListView.separated(
      physics: physique,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      itemCount: _demandes.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, i) {
        if (i == 0) {
          return _EnTete(
            nbDemandes: _demandes.length,
            membres: _membresCount,
            limite: _limite,
            limiteAtteinte: _limiteAtteinte,
          );
        }
        final d = _demandes[i - 1];
        return _CarteCandidat(
          key: ValueKey(d.id),
          demande: d,
          occupe: _enCours.contains(d.id),
          accepterDesactive: _limiteAtteinte,
          onAccepter: () => _accepter(d),
          onRefuser: () => _refuser(d),
        );
      },
    );
  }
}

// ─── Sous-widgets ────────────────────────────────────────────────────────

class _EnTete extends StatelessWidget {
  const _EnTete({
    required this.nbDemandes,
    required this.membres,
    required this.limite,
    required this.limiteAtteinte,
  });

  final int nbDemandes;
  final int membres;
  final int? limite;
  final bool limiteAtteinte;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            nbDemandes == 1
                ? '1 demande en attente'
                : '$nbDemandes demandes en attente',
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: KademiColors.textePrincipal,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          limite == null
              ? '$membres membre${membres > 1 ? 's' : ''}'
              : '$membres / $limite membres',
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 12.5,
            color: KademiColors.texteSecondaire,
          ),
        ),
        if (limiteAtteinte) ...[
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: KademiColors.erreur.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'La limite de $limite membres est atteinte : tu ne peux plus '
              'accepter de demandes pour le moment.',
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12.5,
                height: 1.45,
                color: KademiColors.textePrincipal,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _CarteCandidat extends StatelessWidget {
  const _CarteCandidat({
    super.key,
    required this.demande,
    required this.occupe,
    required this.accepterDesactive,
    required this.onAccepter,
    required this.onRefuser,
  });

  final DemandeAdhesionModel demande;
  final bool occupe;
  final bool accepterDesactive;
  final VoidCallback onAccepter;
  final VoidCallback onRefuser;

  @override
  Widget build(BuildContext context) {
    final niveau = demande.niveau;
    final meta = [
      if (niveau != null && niveau.trim().isNotEmpty) niveau.trim(),
      _ilYa(demande.createdAt),
    ].join(' · ');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: KademiColors.separateur),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExcludeSemantics(
                child: CircleAvatar(
                  radius: 24,
                  backgroundColor: KademiColors.bleuProfond,
                  backgroundImage: demande.photoUrl != null
                      ? NetworkImage(demande.photoUrl!)
                      : null,
                  child: demande.photoUrl == null
                      ? Text(
                          demande.initiale,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        )
                      : null,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      demande.nom,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: KademiColors.textePrincipal,
                      ),
                    ),
                    Text(
                      meta,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12,
                        color: KademiColors.texteSecondaire,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: KademiColors.fondChamp,
              borderRadius: BorderRadius.circular(12),
            ),
            child: demande.messageNettoye != null
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Son message',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: KademiColors.texteSecondaire,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        demande.messageNettoye!,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 13,
                          height: 1.5,
                          color: KademiColors.textePrincipal,
                        ),
                      ),
                    ],
                  )
                : const Text(
                    'Aucun message joint à cette demande.',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12.5,
                      fontStyle: FontStyle.italic,
                      color: KademiColors.texteSecondaire,
                    ),
                  ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: occupe ? null : onRefuser,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    foregroundColor: KademiColors.erreur,
                    side: BorderSide(
                      color: occupe
                          ? KademiColors.separateur
                          : KademiColors.erreur,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    'Refuser',
                    semanticsLabel: 'Refuser la demande de ${demande.nom}',
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: (occupe || accepterDesactive) ? null : onAccepter,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    backgroundColor: KademiColors.bleuProfond,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: occupe
                      ? Semantics(
                          label: 'Traitement de la demande en cours',
                          child: const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          ),
                        )
                      : Text(
                          'Accepter',
                          semanticsLabel:
                              'Accepter la demande de ${demande.nom}',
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
        ],
      ),
    );
  }

  static String _ilYa(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 1) return 'à l\'instant';
    if (diff.inMinutes < 60) return 'il y a ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'il y a ${diff.inHours} h';
    if (diff.inDays < 7) return 'il y a ${diff.inDays} j';
    return 'le ${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}';
  }
}

class _EtatMessage extends StatelessWidget {
  const _EtatMessage({
    required this.icone,
    required this.titre,
    required this.message,
    this.libelleAction,
    this.onAction,
  });

  final IconData icone;
  final String titre;
  final String message;
  final String? libelleAction;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ExcludeSemantics(
          child: Icon(icone, size: 56, color: KademiColors.bleuMoyen),
        ),
        const SizedBox(height: 16),
        Semantics(
          header: true,
          child: Text(
            titre,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 17,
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
        if (libelleAction != null && onAction != null) ...[
          const SizedBox(height: 20),
          FilledButton(
            onPressed: onAction,
            style: FilledButton.styleFrom(
              minimumSize: const Size(160, 48),
              backgroundColor: KademiColors.bleuProfond,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(
              libelleAction!,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _SkeletonCarte extends StatefulWidget {
  const _SkeletonCarte();

  @override
  State<_SkeletonCarte> createState() => _SkeletonCarteState();
}

class _SkeletonCarteState extends State<_SkeletonCarte>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, _) {
          final teinte = Color.lerp(
            const Color(0xFFE8EDF5),
            const Color(0xFFF8FAFC),
            _ctrl.value,
          )!;
          Widget barre(double largeur, double hauteur) => Container(
            width: largeur,
            height: hauteur,
            decoration: BoxDecoration(
              color: teinte,
              borderRadius: BorderRadius.circular(6),
            ),
          );
          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: KademiColors.separateur),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(radius: 24, backgroundColor: teinte),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [barre(140, 12), const SizedBox(height: 8), barre(90, 10)],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                barre(double.infinity, 54),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: barre(double.infinity, 48)),
                    const SizedBox(width: 10),
                    Expanded(child: barre(double.infinity, 48)),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}