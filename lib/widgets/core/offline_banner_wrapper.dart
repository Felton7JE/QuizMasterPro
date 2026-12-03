import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/core/network_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';

/// Envolve o app exibindo faixa tátil de status offline/reconexão.
class OfflineBannerWrapper extends StatefulWidget {
  final Widget child;

  const OfflineBannerWrapper({super.key, required this.child});

  @override
  State<OfflineBannerWrapper> createState() => _OfflineBannerWrapperState();
}

class _OfflineBannerWrapperState extends State<OfflineBannerWrapper> {
  bool _wasOffline = false;
  bool _showReconnectedBanner = false;

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    return Consumer<NetworkProvider>(
      builder: (context, network, child) {
        if (network.isOffline) {
          _wasOffline = true;
          _showReconnectedBanner = false;
        } else if (_wasOffline && !network.isOffline) {
          _wasOffline = false;
          _showReconnectedBanner = true;

          Future.delayed(const Duration(seconds: 3), () {
            if (mounted) {
              setState(() => _showReconnectedBanner = false);
            }
          });
        }

        return Stack(
          children: [
            widget.child,
            _StatusStrip(
              visible: network.isOffline,
              backgroundColor: AppColors.accentGold,
              borderColor: nb.border,
              icon: Icons.wifi_off_rounded,
              text: 'Sem ligação · Modo Offline',
            ),
            _StatusStrip(
              visible: _showReconnectedBanner,
              backgroundColor: AppColors.accentMint,
              borderColor: nb.border,
              icon: Icons.wifi_rounded,
              text: 'Ligação restabelecida',
            ),
          ],
        );
      },
    );
  }
}

class _StatusStrip extends StatelessWidget {
  final bool visible;
  final Color backgroundColor;
  final Color borderColor;
  final IconData icon;
  final String text;

  const _StatusStrip({
    required this.visible,
    required this.backgroundColor,
    required this.borderColor,
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedPositioned(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      bottom: visible ? 12 : -72,
      left: 16,
      right: 16,
      child: SafeArea(
        top: false,
        child: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.onBrightInk, width: 2),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.onBrightInk,
                  offset: Offset(2, 3),
                  blurRadius: 0,
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: AppColors.onBrightInk, size: 18),
                const SizedBox(width: 8),
                Text(
                  text,
                  style: const TextStyle(
                    color: AppColors.onBrightInk,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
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
