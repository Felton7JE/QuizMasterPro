import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/api_config.dart';
import '../../config/cosmetics_config.dart';
import '../../services/api_service.dart';
import '../../services/asset_manager_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../economy/vip_badge_widget.dart';

/// Avatar emoldurado no estilo editorial sem sobreposição de selos no rosto.
class CosmeticAvatar extends StatelessWidget {
  final double radius;
  final String? avatarUrl;
  final String username;
  final int? activeFrameId;
  final int? activeAvatarId;
  final bool isVip;
  final String? semanticLabel;

  const CosmeticAvatar({
    super.key,
    this.radius = 20,
    required this.avatarUrl,
    required this.username,
    this.activeFrameId,
    this.activeAvatarId,
    this.isVip = false,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final resolvedUrl = ApiConfig.resolveAssetUrl(avatarUrl, isThumb: true);

    String? localPath;
    if (resolvedUrl != null) {
      try {
        final assetManager = context.read<AssetManagerService>();
        localPath = assetManager.getLocalPathSync(resolvedUrl);
      } catch (_) {}
    }

    final avatarColors = CosmeticsConfig.getAvatarColors(activeAvatarId);
    final frameColors =
        activeFrameId != null ? CosmeticsConfig.getFrameColors(activeFrameId) : null;
    final borderColor = frameColors != null
        ? frameColors.first
        : (isVip ? AppColors.accentGold : nb.border);
    final size = radius * 2;

    final innerAvatar = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius * 0.62),
        color: avatarColors.isNotEmpty ? avatarColors.first : AppColors.accentPink,
        border: Border.all(
          color: borderColor,
          width: isVip || frameColors != null ? 2.4 : 1.8,
        ),
        boxShadow: nb.pillShadow(),
        image: localPath != null
            ? DecorationImage(
                image: FileImage(File(localPath)),
                fit: BoxFit.cover,
              )
            : (resolvedUrl != null
                ? DecorationImage(
                    image: CachedNetworkImageProvider(
                      resolvedUrl,
                      maxWidth: (radius * 4).toInt(),
                      maxHeight: (radius * 4).toInt(),
                      headers: ApiService.token != null
                          ? {'Authorization': 'Bearer ${ApiService.token}'}
                          : null,
                    ),
                    fit: BoxFit.cover,
                  )
                : null),
      ),
      child: resolvedUrl == null
          ? Center(
              child: Text(
                username.isNotEmpty ? username.substring(0, 1).toUpperCase() : '?',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: radius * 0.85,
                ),
              ),
            )
          : null,
    );

    final defaultLabel = username.isNotEmpty
        ? 'Avatar de $username${isVip ? ', VIP' : ''}'
        : 'Avatar de jogador${isVip ? ', VIP' : ''}';

    final avatarWidget = !isVip
        ? innerAvatar
        : Stack(
            clipBehavior: Clip.none,
            children: [
              innerAvatar,
              Positioned(
                bottom: -3,
                right: -4,
                child: VipInlineBadge(scale: (radius / 22).clamp(0.75, 1.25)),
              ),
            ],
          );

    return Semantics(
      image: true,
      label: semanticLabel ?? defaultLabel,
      child: ExcludeSemantics(child: avatarWidget),
    );
  }
}
