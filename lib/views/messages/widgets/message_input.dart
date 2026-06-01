// lib/views/messages/widgets/message_input.dart
import 'package:flutter/material.dart';
import 'package:kademi_app/core/constants/appli_couleurs.dart';
import 'package:kademi_app/data/modeles/message_model.dart';

class MessageInput extends StatefulWidget {
  final void Function(String contenu) onEnvoyer;
  final void Function() onEnvoyerImage;
  final MessageModel? replyMessage;
  final VoidCallback? onAnnulerReply;
  final void Function(bool frappe) onTyping;

  const MessageInput({
    super.key,
    required this.onEnvoyer,
    required this.onEnvoyerImage,
    required this.onTyping,
    this.replyMessage,
    this.onAnnulerReply,
  });

  @override
  State<MessageInput> createState() => _MessageInputState();
}

class _MessageInputState extends State<MessageInput> {
  final _ctrl = TextEditingController();
  final _focusNode = FocusNode();
  bool _aContenu = false;
  bool _estEnTrain = false;

  @override
  void initState() {
    super.initState();
    _ctrl.addListener(() {
      final contenu = _ctrl.text.trim().isNotEmpty;
      if (contenu != _aContenu) setState(() => _aContenu = contenu);

      // Typing indicator
      if (contenu && !_estEnTrain) {
        _estEnTrain = true;
        widget.onTyping(true);
      } else if (!contenu && _estEnTrain) {
        _estEnTrain = false;
        widget.onTyping(false);
      }
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _envoyer() {
    final texte = _ctrl.text.trim();
    if (texte.isEmpty) return;
    _ctrl.clear();
    _estEnTrain = false;
    widget.onTyping(false);
    widget.onEnvoyer(texte);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Color(0x10000000),
            blurRadius: 10,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Preview reply ─────────────────────────
            if (widget.replyMessage != null)
              _ReplyPreviewBar(
                message: widget.replyMessage!,
                onAnnuler: widget.onAnnulerReply ?? () {},
              ),

            // ── Barre de saisie ───────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // Bouton image
                  _BoutonOutil(
                    icon: Icons.image_rounded,
                    onTap: widget.onEnvoyerImage,
                  ),
                  const SizedBox(width: 6),

                  // Champ texte
                  Expanded(
                    child: Container(
                      constraints: const BoxConstraints(maxHeight: 120),
                      decoration: BoxDecoration(
                        color: KademiColors.fondChamp,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: _focusNode.hasFocus
                              ? KademiColors.bleuProfond.withOpacity(0.3)
                              : Colors.transparent,
                        ),
                      ),
                      child: TextField(
                        controller: _ctrl,
                        focusNode: _focusNode,
                        maxLines: null,
                        textCapitalization: TextCapitalization.sentences,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 14,
                          color: KademiColors.textePrincipal,
                        ),
                        decoration: const InputDecoration(
                          hintText: 'Message...',
                          hintStyle: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 14,
                            color: KademiColors.texteSecondaire,
                          ),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                        ),
                        onSubmitted: (_) => _envoyer(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),

                  // Bouton envoyer
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: _aContenu
                        ? _BoutonEnvoyer(onTap: _envoyer)
                        : _BoutonOutil(
                            icon: Icons.mic_rounded,
                            onTap: () {},
                            key: const ValueKey('mic'),
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Preview reply dans la barre ─────────────────────────────
class _ReplyPreviewBar extends StatelessWidget {
  final MessageModel message;
  final VoidCallback onAnnuler;

  const _ReplyPreviewBar({
    required this.message,
    required this.onAnnuler,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 4),
      decoration: BoxDecoration(
        color: KademiColors.bleuProfond.withOpacity(0.05),
        border: const Border(
          top: BorderSide(color: KademiColors.separateur),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 36,
            decoration: BoxDecoration(
              color: KademiColors.bleuProfond,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message.expediteurNom,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: KademiColors.bleuProfond,
                  ),
                ),
                Text(
                  message.estImage ? '📷 Image' : message.contenu ?? '',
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
          IconButton(
            onPressed: onAnnuler,
            icon: const Icon(
              Icons.close_rounded,
              size: 18,
              color: KademiColors.texteSecondaire,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Bouton outil (image, micro) ─────────────────────────────
class _BoutonOutil extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _BoutonOutil({
    super.key,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: KademiColors.fondChamp,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 20, color: KademiColors.bleuMoyen),
      ),
    );
  }
}

// ─── Bouton envoyer animé ─────────────────────────────────────
class _BoutonEnvoyer extends StatelessWidget {
  final VoidCallback onTap;

  const _BoutonEnvoyer({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: const BoxDecoration(
          color: KademiColors.bleuProfond,
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.send_rounded,
          size: 18,
          color: Colors.white,
        ),
      ),
    );
  }
}