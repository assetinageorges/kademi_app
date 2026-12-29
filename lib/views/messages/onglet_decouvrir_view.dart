// lib/views/messages/onglet_decouvrir_view.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/modeles/conversation_model.dart';
import 'package:kademi_app/data/modeles/user_model.dart';
import 'package:kademi_app/data/providers/auth_provider.dart';
import 'package:kademi_app/data/providers/decouvrir_provider.dart';
import 'package:kademi_app/data/providers/message_provider.dart';
import 'package:kademi_app/data/services/adhesion_service.dart';
import 'package:provider/provider.dart';

import '../profile/completer_profil_screen.dart';

/// Onglet « Découvrir » : Cercles et Repères publics qui correspondent au
/// profil académique de l'étudiant, qu'il n'a pas encore rejoints.
///
/// Cycle de vie : cette vue possède son DecouvrirProvider (créé dans initState,
/// disposé dans dispose) et reste vivante entre deux changements d'onglet
/// (AutomaticKeepAliveClientMixin) pour ne pas recharger à chaque swipe.
class OngletDecouvrirView extends StatefulWidget {
  const OngletDecouvrirView({super.key, this.onCompleterProfil, this.service});

  /// Affiché quand le profil n'est pas encore rattaché à une université.
  final VoidCallback? onCompleterProfil;

  /// Injectable pour les tests.
  final AdhesionService? service;

  @override
  State<OngletDecouvrirView> createState() => _OngletDecouvrirViewState();
}

class _OngletDecouvrirViewState extends State<OngletDecouvrirView>
    with AutomaticKeepAliveClientMixin {
  late final DecouvrirProvider _provider;
  String? _userId;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _provider = DecouvrirProvider(service: widget.service);
    _userId = context.read<AuthProvider>().currentUser?.id;
    final id = _userId;
    if (id != null) _provider.charger(id);
  }

  @override
  void dispose() {
    _provider.dispose();
    super.dispose();
  }

  Future<void> _actualiser() async {
    final id = _userId;
    if (id == null) return;
    await _provider.charger(id, silencieux: true);
  }

  Future<void> _completerProfil() async {
    final id = _userId;
    if (id == null) return;
    final modifie = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const CompleterProfilScreen()),
    );
    if (modifie == true && mounted) _provider.charger(id);
  }

  void _toast(
    ScaffoldMessengerState messager,
    String texte, {
    bool erreur = false,
  }) {
    messager
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(texte, style: const TextStyle(fontFamily: 'Poppins')),
          backgroundColor: erreur ? KademiColors.erreur : null,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _agir(ConversationModel c) async {
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) return;

    // Tout ce qui dépend du context est capturé AVANT l'await.
    final messager = ScaffoldMessenger.of(context);
    final messages = context.read<MessageProvider>();
    final nom = c.nom ?? 'ce canal';

    HapticFeedback.lightImpact();
    final res = await _provider.agir(c, userId: user.id, userNom: user.name);
    if (!mounted) return;

    switch (res.type) {
      case TypeResultat.rejoint:
        _toast(
          messager,
          'Bienvenue dans « $nom » ! Retrouve-le dans l\'onglet Communauté.',
        );
        unawaited(messages.rafraichir(user.id));
      case TypeResultat.demandeEnvoyee:
        _toast(
          messager,
          'Demande envoyée à « $nom ». Tu seras prévenu(e) dès sa réponse.',
        );
      case TypeResultat.dejaEnvoyee:
        _toast(messager, res.message ?? 'Tu as déjà envoyé une demande.');
      case TypeResultat.echec:
        _toast(
          messager,
          res.message ?? 'Une erreur est survenue. Réessaie dans un instant.',
          erreur: true,
        );
      case TypeResultat.ignore:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // requis par AutomaticKeepAliveClientMixin
    return ChangeNotifierProvider<DecouvrirProvider>.value(
      value: _provider,
      child: Consumer<DecouvrirProvider>(
        builder: (context, p, _) => _contenu(p),
      ),
    );
  }

  Widget _contenu(DecouvrirProvider p) {
    const physique = AlwaysScrollableScrollPhysics();
    final id = _userId;

    if (id == null) {
      return const _EtatVide(
        icone: Icons.lock_outline_rounded,
        titre: 'Session expirée',
        message: 'Reconnecte-toi pour découvrir des communautés.',
      );
    }

    switch (p.etat) {
      case EtatDecouverte.chargement:
        return Semantics(
          label: 'Chargement des communautés',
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

      case EtatDecouverte.erreur:
        return RefreshIndicator(
          color: KademiColors.bleuProfond,
          onRefresh: _actualiser,
          child: ListView(
            physics: physique,
            children: [
              _EtatVide(
                icone: Icons.cloud_off_rounded,
                titre: 'Chargement impossible',
                message: p.erreur ?? 'Une erreur est survenue.',
                libelleAction: 'Réessayer',
                onAction: () => _provider.charger(id),
              ),
            ],
          ),
        );

      case EtatDecouverte.profilIncomplet:
        return ListView(
          physics: physique,
          children: [
            _EtatVide(
              icone: Icons.school_outlined,
              titre: 'Complète ton profil académique',
              message:
                  'Indique ton université, ta filière et ta promotion pour que '
                  'nous te proposions les communautés qui te concernent.',
              libelleAction:
                  'Compléter mon profil pour découvrir les communautés',
              onAction: widget.onCompleterProfil ?? _completerProfil,
            ),
          ],
        );

      case EtatDecouverte.pret:
        final liste = p.communautes;
        if (liste.isEmpty) {
          return RefreshIndicator(
            color: KademiColors.bleuProfond,
            onRefresh: _actualiser,
            child: ListView(
              physics: physique,
              children: [
                _EtatVide(
                  icone: Icons.explore_outlined,
                  titre: 'Rien à découvrir pour l\'instant',
                  message:
                      'Les nouveaux Cercles et Repères de ta promotion, de ta '
                      'filière ou de ta faculté apparaîtront ici.',
                  libelleAction: 'Actualiser',
                  onAction: () => _provider.charger(id),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          color: KademiColors.bleuProfond,
          onRefresh: _actualiser,
          child: ListView.separated(
            physics: physique,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            itemCount: liste.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (_, i) {
              if (i == 0) return const _EnTeteDecouverte();
              final c = liste[i - 1];
              return CarteDecouverte(
                key: ValueKey(c.id),
                conv: c,
                enCours: p.estEnCours(c.id),
                demandeEnvoyee: p.aDemandeEnvoyee(c.id),
                onAction: () => _agir(c),
              );
            },
          ),
        );
    }
  }
}

// ─── Carte de communauté ─────────────────────────────────────────────────

/// Carte publique (non privée) pour pouvoir être testée isolément.
class CarteDecouverte extends StatelessWidget {
  const CarteDecouverte({
    super.key,
    required this.conv,
    required this.enCours,
    required this.demandeEnvoyee,
    required this.onAction,
  });

  final ConversationModel conv;
  final bool enCours;
  final bool demandeEnvoyee;
  final VoidCallback onAction;

  bool get _complet =>
      conv.limiteMembres != null && conv.membresCount >= conv.limiteMembres!;

  String get _libelleMembres {
    final n = conv.membresCount;
    final limite = conv.limiteMembres;
    return '${limite == null ? '$n' : '$n / $limite'} membre${n > 1 ? 's' : ''}';
  }

  @override
  Widget build(BuildContext context) {
    final nom = conv.nom ?? 'Sans nom';
    final type = _styleType(conv);
    final portee = _stylePortee(conv.porteeDiffusion);
    final description = conv.description?.trim();

    return Semantics(
      container: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: KademiColors.separateur, width: 0.8),
          boxShadow: const [
            BoxShadow(
              color: Color(0x06012169),
              blurRadius: 10,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: type.fond,
                      borderRadius: BorderRadius.circular(14),
                      image: conv.photoUrl != null
                          ? DecorationImage(
                              image: NetworkImage(conv.photoUrl!),
                              fit: BoxFit.cover,
                            )
                          : null,
                    ),
                    child: conv.photoUrl == null
                        ? Icon(type.icone, color: type.texte, size: 24)
                        : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nom,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: KademiColors.textePrincipal,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _Badge(style: type),
                          if (portee != null) _Badge(style: portee),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              (description == null || description.isEmpty)
                  ? 'Aucune description pour le moment.'
                  : description,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                height: 1.5,
                fontStyle: (description == null || description.isEmpty)
                    ? FontStyle.italic
                    : FontStyle.normal,
                color: KademiColors.texteSecondaire,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const ExcludeSemantics(
                      child: Icon(
                        Icons.group_outlined,
                        size: 18,
                        color: KademiColors.texteSecondaire,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _libelleMembres,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: KademiColors.textePrincipal,
                      ),
                    ),
                  ],
                ),
                _action(nom),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _action(String nom) {
    if (_complet) {
      return const _Statut(
        texte: 'Complet',
        icone: Icons.block_rounded,
        fond: Color(0xFFF3F4F6),
        couleur: Color(0xFF374151),
      );
    }
    if (demandeEnvoyee) {
      return const _Statut(
        texte: 'Demande envoyée',
        icone: Icons.check_circle_rounded,
        fond: Color(0xFFD1FAE5),
        couleur: Color(0xFF065F46),
      );
    }

    final libelle = conv.estAdhesionLibre ? 'Rejoindre' : 'Demander l\'accès';
    final libelleVocal = conv.estAdhesionLibre
        ? 'Rejoindre $nom'
        : 'Demander l\'accès à $nom';

    return FilledButton(
      onPressed: enCours ? null : onAction,
      style: FilledButton.styleFrom(
        minimumSize: const Size(128, 48), // zone de frappe ≥ 48 dp
        padding: const EdgeInsets.symmetric(horizontal: 18),
        backgroundColor: KademiColors.bleuProfond,
        disabledBackgroundColor: KademiColors.bleuProfond.withValues(
          alpha: 0.6,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: enCours
          ? Semantics(
              label: 'Envoi en cours',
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
              libelle,
              semanticsLabel: libelleVocal,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
    );
  }
}

// ─── Badges : couleurs + icône + texte (jamais la couleur seule) ─────────
// Contrastes calculés (texte / fond) ≥ 6,4:1 — le seuil WCAG AA est 4,5:1.

class _StyleBadge {
  const _StyleBadge(this.libelle, this.icone, this.fond, this.texte);

  final String libelle;
  final IconData icone;
  final Color fond;
  final Color texte;
}

_StyleBadge _styleType(ConversationModel c) {
  if (c.estAssociation) {
    return const _StyleBadge(
      'Cercle Reconnu',
      Icons.verified_rounded,
      Color(0xFFEDE9FE),
      Color(0xFF5B21B6),
    );
  }
  if (c.estPartenaire) {
    return const _StyleBadge(
      'Partenaire Certifié',
      Icons.workspace_premium_rounded,
      Color(0xFFFEF3C7),
      Color(0xFF92400E),
    );
  }
  return const _StyleBadge(
    'Repère Étudiant',
    Icons.explore_rounded,
    Color(0xFFCFFAFE),
    Color(0xFF155E75),
  );
}

/// Libellés du point de vue de l'étudiant qui découvre : la découverte ne
/// lui montre que des canaux qui le concernent.
_StyleBadge? _stylePortee(PorteeDiffusion? p) {
  switch (p) {
    case PorteeDiffusion.promotion:
      return const _StyleBadge(
        'Pour ta promotion',
        Icons.school_rounded,
        Color(0xFFDCFCE7),
        Color(0xFF14532D),
      );
    case PorteeDiffusion.parcours:
      return const _StyleBadge(
        'Pour ta filière',
        Icons.account_tree_rounded,
        Color(0xFFDBEAFE),
        Color(0xFF1E3A8A),
      );
    case PorteeDiffusion.faculte:
      return const _StyleBadge(
        'Pour ta faculté',
        Icons.apartment_rounded,
        Color(0xFFF3E8FF),
        Color(0xFF581C87),
      );
    case PorteeDiffusion.general:
      return const _StyleBadge(
        'Toute l\'université',
        Icons.location_city_rounded,
        Color(0xFFFFEDD5),
        Color(0xFF7C2D12),
      );
    case PorteeDiffusion.interUniversitaire:
      return const _StyleBadge(
        'Inter-universitaire',
        Icons.hub_rounded,
        Color(0xFFFCE7F3),
        Color(0xFF831843),
      );
    case null:
      return null;
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.style});

  final _StyleBadge style;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: style.fond,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: Icon(style.icone, size: 14, color: style.texte),
          ),
          const SizedBox(width: 4),
          Text(
            style.libelle,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: style.texte,
            ),
          ),
        ],
      ),
    );
  }
}

class _Statut extends StatelessWidget {
  const _Statut({
    required this.texte,
    required this.icone,
    required this.fond,
    required this.couleur,
  });

  final String texte;
  final IconData icone;
  final Color fond;
  final Color couleur;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: fond,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(child: Icon(icone, size: 18, color: couleur)),
          const SizedBox(width: 6),
          Text(
            texte,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: couleur,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── États annexes ───────────────────────────────────────────────────────

class _EnTeteDecouverte extends StatelessWidget {
  const _EnTeteDecouverte();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: const Text(
            'Découvre ta communauté',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: KademiColors.textePrincipal,
            ),
          ),
        ),
        const SizedBox(height: 2),
        const Text(
          'Des Cercles et des Repères choisis pour ton profil académique.',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 12.5,
            height: 1.45,
            color: KademiColors.texteSecondaire,
          ),
        ),
      ],
    );
  }
}

class _EtatVide extends StatelessWidget {
  const _EtatVide({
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
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 64, 28, 28),
      child: Column(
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
      ),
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
          Widget barre(double l, double h) => Container(
            width: l,
            height: h,
            decoration: BoxDecoration(
              color: teinte,
              borderRadius: BorderRadius.circular(6),
            ),
          );
          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: KademiColors.separateur, width: 0.8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: teinte,
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        barre(150, 13),
                        const SizedBox(height: 8),
                        barre(110, 10),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                barre(double.infinity, 12),
                const SizedBox(height: 6),
                barre(220, 12),
                const SizedBox(height: 14),
                Align(alignment: Alignment.centerRight, child: barre(128, 48)),
              ],
            ),
          );
        },
      ),
    );
  }
}
