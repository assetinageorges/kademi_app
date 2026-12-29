// lib/views/messages/widgets/nouvelle_conversation_sheet.dart
import 'package:flutter/material.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/modeles/user_model.dart';
import 'package:kademi_app/data/providers/auth_provider.dart';
import 'package:kademi_app/data/providers/message_provider.dart';
import 'package:kademi_app/data/services/message_service.dart';
import 'package:provider/provider.dart';

import '../conversation_screen.dart';
import 'creer_groupe_sheet.dart';
import '../creer_communaute_screen.dart';

// ─── Point d'entrée : choix Direct / Groupe ───────────────────
void afficherChoixNouvelleConversation(
  BuildContext context,
  String userId,
  String userName,
) {
  final user = context.read<AuthProvider>().currentUser;
  final peutCreerCercle =
      user != null &&
      (user.role == RoleUtilisateur.association ||
          user.role == RoleUtilisateur.admin);
  final peutCreerRepere =
      user != null && (user.estAnnonceur || user.role == RoleUtilisateur.admin);

  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (_) => Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: KademiColors.separateur,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Nouvelle discussion',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: KademiColors.textePrincipal,
              ),
            ),
            const SizedBox(height: 16),
            _ChoixTypeItem(
              icon: Icons.person_rounded,
              couleur: KademiColors.bleuCyan,
              titre: 'Message direct',
              sousTitre: 'Discuter avec un étudiant',
              onTap: () {
                Navigator.pop(context);
                afficherRechercheUtilisateur(context, userId, userName);
              },
            ),
            const SizedBox(height: 10),
            _ChoixTypeItem(
              icon: Icons.group_rounded,
              couleur: const Color(0xFF7C3AED),
              titre: 'Nouveau groupe',
              sousTitre: 'Créer une discussion de groupe',
              onTap: () {
                Navigator.pop(context);
                CreerGroupeSheet.afficher(context);
              },
            ),
            const SizedBox(height: 10),
            _ChoixTypeItem(
              icon: Icons.diversity_3_rounded,
              couleur: const Color(0xFF7C3AED),
              titre: 'Créer un Cercle Reconnu',
              sousTitre: peutCreerCercle
                  ? 'Réservé aux associations'
                  : 'Réservé aux comptes association',
              verrouille: !peutCreerCercle,
              onTap: () {
                if (!peutCreerCercle) return;
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CreerCommunauteScreen(
                      type: 'association',
                      monId: userId,
                      monNom: userName,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 10),
            _ChoixTypeItem(
              icon: Icons.explore_rounded,
              couleur: KademiColors.bleuCyan,
              titre: 'Créer un Repère Étudiant',
              sousTitre: peutCreerRepere
                  ? 'Accompagne d\'autres étudiants'
                  : 'Deviens Annonceur pour en créer un',
              verrouille: !peutCreerRepere,
              onTap: () {
                if (!peutCreerRepere) return;
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CreerCommunauteScreen(
                      type: 'communautaire',
                      monId: userId,
                      monNom: userName,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    ),
  );
}

// ─── Point d'entrée : recherche pour message direct ───────────
void afficherRechercheUtilisateur(
  BuildContext context,
  String userId,
  String userName,
) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _RechercheUtilisateur(monId: userId, monNom: userName),
  );
}

// ─── Item de choix (Direct / Groupe) ──────────────────────────
class _ChoixTypeItem extends StatelessWidget {
  final IconData icon;
  final Color couleur;
  final String titre;
  final String sousTitre;
  final VoidCallback onTap;
  final bool verrouille;

  const _ChoixTypeItem({
    required this.icon,
    required this.couleur,
    required this.titre,
    required this.sousTitre,
    required this.onTap,
    this.verrouille = false,
  });

  @override
  Widget build(BuildContext context) {
    final couleurEffective = verrouille
        ? KademiColors.texteSecondaire
        : couleur;
    return Opacity(
      opacity: verrouille ? 0.55 : 1,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: couleurEffective.withOpacity(0.05),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: couleurEffective.withOpacity(0.2)),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: couleurEffective.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: couleurEffective, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titre,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: verrouille
                            ? KademiColors.texteSecondaire
                            : KademiColors.textePrincipal,
                      ),
                    ),
                    Text(
                      sousTitre,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12,
                        color: KademiColors.texteSecondaire,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                verrouille
                    ? Icons.lock_outline_rounded
                    : Icons.arrow_forward_ios_rounded,
                size: 14,
                color: couleurEffective.withOpacity(0.6),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Sheet de recherche utilisateur ───────────────────────────
class _RechercheUtilisateur extends StatefulWidget {
  final String monId;
  final String monNom;

  const _RechercheUtilisateur({required this.monId, required this.monNom});

  @override
  State<_RechercheUtilisateur> createState() => _RechercheUtilisateurState();
}

class _RechercheUtilisateurState extends State<_RechercheUtilisateur> {
  final _searchCtrl = TextEditingController();
  final _service = MessageService();
  List<Map<String, dynamic>> _resultats = [];
  bool _chargement = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _chercher(String query) async {
    if (query.trim().isEmpty) {
      setState(() => _resultats = []);
      return;
    }
    setState(() => _chargement = true);
    final res = await _service.chercherUtilisateurs(query);
    setState(() {
      _resultats = res.where((u) => u['id'] != widget.monId).toList();
      _chargement = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.75,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 16, 12),
              child: Row(
                children: [
                  const Text(
                    'Nouvelle conversation',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: KademiColors.textePrincipal,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: KademiColors.texteSecondaire,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _searchCtrl,
                autofocus: true,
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
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: KademiColors.bleuProfond,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _resultats.isEmpty
                  ? Center(
                      child: Text(
                        _searchCtrl.text.isEmpty
                            ? 'Tape un nom pour rechercher'
                            : 'Aucun étudiant trouvé',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 13,
                          color: KademiColors.texteSecondaire,
                        ),
                      ),
                    )
                  : ListView.builder(
                      itemCount: _resultats.length,
                      itemBuilder: (_, i) {
                        final u = _resultats[i];
                        return ListTile(
                          onTap: () async {
                            Navigator.pop(context);
                            final conv = await context
                                .read<MessageProvider>()
                                .creerDirect(
                                  monId: widget.monId,
                                  monNom: widget.monNom,
                                  autreId: u['id'],
                                  autreNom: u['name'],
                                );
                            if (context.mounted) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ConversationScreen(
                                    conversation: conv,
                                    monId: widget.monId,
                                    monNom: widget.monNom,
                                  ),
                                ),
                              );
                            }
                          },
                          leading: CircleAvatar(
                            backgroundColor: KademiColors.bleuProfond,
                            backgroundImage: u['photo_url'] != null
                                ? NetworkImage(u['photo_url'])
                                : null,
                            child: u['photo_url'] == null
                                ? Text(
                                    (u['name'] as String)
                                        .substring(0, 1)
                                        .toUpperCase(),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  )
                                : null,
                          ),
                          title: Text(
                            u['name'] ?? '',
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: KademiColors.textePrincipal,
                            ),
                          ),
                          subtitle: u['niveau'] != null
                              ? Text(
                                  u['niveau'],
                                  style: const TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 12,
                                    color: KademiColors.texteSecondaire,
                                  ),
                                )
                              : null,
                          trailing: const Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 14,
                            color: KademiColors.texteSecondaire,
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
