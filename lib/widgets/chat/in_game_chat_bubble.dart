import 'dart:async';
import 'package:flutter/material.dart';
import '../../services/websocket_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../economy/vip_badge_widget.dart';
import '../profile/cosmetic_avatar.dart';

/// Bolha flutuante de reação/frase durante a partida.
class InGameChatOverlay extends StatefulWidget {
  final InGameChatMessageEvent? latestMessage;
  final VoidCallback? onDismiss;

  const InGameChatOverlay({
    super.key,
    this.latestMessage,
    this.onDismiss,
  });

  @override
  State<InGameChatOverlay> createState() => _InGameChatOverlayState();
}

class _InGameChatOverlayState extends State<InGameChatOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _fadeAnimation;
  Timer? _autoDismissTimer;
  InGameChatMessageEvent? _currentMessage;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _scaleAnimation =
        CurvedAnimation(parent: _animController, curve: Curves.easeOutBack);
    _fadeAnimation =
        CurvedAnimation(parent: _animController, curve: Curves.easeOut);

    if (widget.latestMessage != null) {
      _showMessage(widget.latestMessage!);
    }
  }

  @override
  void didUpdateWidget(covariant InGameChatOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.latestMessage != null &&
        widget.latestMessage != oldWidget.latestMessage) {
      _showMessage(widget.latestMessage!);
    }
  }

  void _showMessage(InGameChatMessageEvent message) {
    _autoDismissTimer?.cancel();
    setState(() => _currentMessage = message);
    _animController.forward(from: 0.0);

    _autoDismissTimer = Timer(const Duration(milliseconds: 3000), () {
      if (!mounted) return;
      _animController.reverse().then((_) {
        if (!mounted) return;
        setState(() => _currentMessage = null);
        widget.onDismiss?.call();
      });
    });
  }

  @override
  void dispose() {
    _autoDismissTimer?.cancel();
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_currentMessage == null) return const SizedBox.shrink();
    final nb = context.nb;
    final isVip = _currentMessage!.isVip;
    final text = _currentMessage!.phraseText;
    final isEmoji = text.characters.length <= 2;

    return Align(
      alignment: Alignment.bottomCenter,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: GestureDetector(
            onTap: () {
              _autoDismissTimer?.cancel();
              setState(() => _currentMessage = null);
              widget.onDismiss?.call();
            },
            child: Container(
              constraints: const BoxConstraints(maxWidth: 340),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: isVip ? nb.heroBg : nb.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isVip ? AppColors.accentGold : nb.border,
                  width: 2,
                ),
                boxShadow: nb.cardShadow(),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CosmeticAvatar(
                    avatarUrl: _currentMessage!.avatar,
                    username: _currentMessage!.username,
                    activeFrameId: _currentMessage!.activeFrameId,
                    radius: 18,
                    isVip: isVip,
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        VipUsernameText(
                          username: _currentMessage!.username,
                          isVip: isVip,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            color: nb.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          text,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: nb.ink,
                            fontSize: isEmoji ? 24 : 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
