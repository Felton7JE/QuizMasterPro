import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/asset_manager_service.dart';
import '../../services/store_service.dart';
import '../../services/season_service.dart';
import '../../services/api_service.dart';
import '../../providers/core/auth_provider.dart';
import '../../config/api_config.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../widgets/neo/neo_widgets.dart';

class ResourceDownloadScreen extends StatefulWidget {
  final VoidCallback onDownloadComplete;

  const ResourceDownloadScreen({super.key, required this.onDownloadComplete});

  @override
  _ResourceDownloadScreenState createState() => _ResourceDownloadScreenState();
}

class _ResourceDownloadScreenState extends State<ResourceDownloadScreen> {
  bool _checking = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startDownloadProcess();
    });
  }

  Future<void> _startDownloadProcess() async {
    if (mounted) setState(() { _checking = true; _failed = false; });
    try {
      final authProvider = context.read<AuthProvider>();
      final storeService = context.read<StoreService>();
      final userIdStr = authProvider.currentUser?.id;
      final userId = userIdStr != null ? int.tryParse(userIdStr) : null;
      
      if (userId == null) {
        widget.onDownloadComplete();
        return;
      }

      // Fetch all items from the store to extract image URLs
      final seasonFuture = () async {
        try {
          return await context.read<SeasonService>().getSeasonProgress(userIdStr!).timeout(const Duration(seconds: 20));
        } catch (e) {
          debugPrint('Error fetching season assets: $e');
          return null;
        }
      }();
      final items = await storeService.getAvailableItems(userId).timeout(const Duration(seconds: 25));
      
      // Filter out items that are images (Avatares, Banners e Molduras)
      final urlsSet = items
          .where((item) =>
              item.type == 'AVATAR' ||
              item.type == 'BANNER' ||
              item.type == 'PROFILE_FRAME')
          .map((item) => ApiConfig.resolveAssetUrl(item.value))
          .where((url) => url != null && url.startsWith('http'))
          .cast<String>()
          .toSet();

      // Fetch season progress to get season pass and season map assets
      try {
        if (!mounted) return;
        final season = await seasonFuture;
        if (season != null) {
          final bannerUrl = ApiService.resolveImageUrl(season.bannerUrl);
          if (bannerUrl != null && bannerUrl.startsWith('http')) {
            urlsSet.add(bannerUrl);
          }
          final mapBgUrl = ApiService.resolveImageUrl(season.mapBackgroundUrl);
          if (mapBgUrl != null && mapBgUrl.startsWith('http')) {
            urlsSet.add(mapBgUrl);
          }
          final lockedUrl = ApiService.resolveImageUrl(season.lockedNodeIconUrl);
          if (lockedUrl != null && lockedUrl.startsWith('http')) {
            urlsSet.add(lockedUrl);
          }
          final currentUrl = ApiService.resolveImageUrl(season.currentNodeIconUrl);
          if (currentUrl != null && currentUrl.startsWith('http')) {
            urlsSet.add(currentUrl);
          }
          final completedUrl = ApiService.resolveImageUrl(season.completedNodeIconUrl);
          if (completedUrl != null && completedUrl.startsWith('http')) {
            urlsSet.add(completedUrl);
          }
          for (final reward in season.rewards) {
            final freeUrl = ApiService.resolveImageUrl(reward.freeRewardImageUrl);
            if (freeUrl != null && freeUrl.startsWith('http')) {
              urlsSet.add(freeUrl);
            }
            final premiumUrl = ApiService.resolveImageUrl(reward.premiumRewardImageUrl);
            if (premiumUrl != null && premiumUrl.startsWith('http')) {
              urlsSet.add(premiumUrl);
            }
            final bossUrl = ApiService.resolveImageUrl(reward.bossImageUrl);
            if (bossUrl != null && bossUrl.startsWith('http')) {
              urlsSet.add(bossUrl);
            }
          }
        }
      } catch (e) {
        debugPrint("Error fetching season assets: $e");
      }

      if (!mounted) return;
      final assetManager = context.read<AssetManagerService>();
      final missingUrls = await assetManager.getMissingUrls(urlsSet.toList());

      if (mounted) setState(() => _checking = false);
      if (missingUrls.isNotEmpty) {
        final proceed = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) {
            final nb = ctx.nb;
            return AlertDialog(
              backgroundColor: nb.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: nb.border, width: 2.5),
              ),
              title: Text(
                'Baixar Recursos',
                style: TextStyle(color: nb.ink, fontWeight: FontWeight.w800),
              ),
              content: Text(
                'Foram encontrados ${missingUrls.length} recursos da loja/temporada que precisam ser baixados.\nDesejas baixar agora? (Pode consumir dados móveis)',
                style: TextStyle(color: nb.mutedInk, fontWeight: FontWeight.w600),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text(
                    'Mais Tarde',
                    style: TextStyle(color: nb.mutedInk, fontWeight: FontWeight.w700),
                  ),
                ),
                NeoButton(
                  label: 'Baixar',
                  icon: Icons.download_rounded,
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  onPressed: () => Navigator.pop(ctx, true),
                ),
              ],
            );
          },
        );

        if (proceed != true) {
          if (mounted) widget.onDownloadComplete();
          return;
        }

        await assetManager.startDownload(missingUrls);
      } else {
        widget.onDownloadComplete();
      }
    } catch (e) {
      debugPrint("Error fetching assets: $e");
      if (mounted) setState(() { _checking = false; _failed = true; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    return NeoScaffold(
      body: Consumer<AssetManagerService>(
        builder: (context, assetManager, child) {
          if (_checking || _failed) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: NeoCard(
                  backgroundColor: nb.surface,
                  padding: const EdgeInsets.all(26),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_checking) const CircularProgressIndicator(),
                      if (_failed) const Icon(Icons.wifi_off_rounded, size: 48),
                      const SizedBox(height: 18),
                      Text(_checking ? 'A verificar recursos...' : 'Sem ligação ou servidor lento.', textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: nb.ink)),
                      if (_failed) ...[
                        const SizedBox(height: 18),
                        NeoButton(label: 'Tentar de novo', icon: Icons.refresh_rounded, fullWidth: true, onPressed: _startDownloadProcess),
                        const SizedBox(height: 10),
                        TextButton(onPressed: widget.onDownloadComplete, child: Text('Continuar mesmo assim', style: TextStyle(color: nb.mutedInk, fontWeight: FontWeight.w700))),
                      ],
                    ],
                  ),
                ),
              ),
            );
          }
          if (!assetManager.isDownloading && assetManager.progress == 1.0) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              widget.onDownloadComplete();
            });
          }

          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: NeoCard(
                  backgroundColor: nb.surface,
                  padding: const EdgeInsets.all(26),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const NeoIconTile(
                        icon: Icons.download_rounded,
                        backgroundColor: AppColors.accentSky,
                        size: 64,
                        iconSize: 32,
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Baixando Recursos...',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: nb.ink,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${assetManager.downloadedAssets} / ${assetManager.totalAssets} arquivos',
                        style: TextStyle(
                          fontSize: 15,
                          color: nb.mutedInk,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 22),
                      Container(
                        height: 14,
                        decoration: BoxDecoration(
                          color: nb.background,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: nb.border, width: 2),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: (assetManager.totalAssets == 0 ? 0.0 : assetManager.progress).clamp(0.0, 1.0),
                            child: Container(color: AppColors.accentMint),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      NeoPill(
                        label: '${(assetManager.progress * 100).toStringAsFixed(1)}%',
                        backgroundColor: AppColors.accentGold,
                        textColor: AppColors.onBrightInk,
                        tabularNumbers: true,
                      ),
                      const SizedBox(height: 24),
                      NeoButton(
                        label: assetManager.isPaused ? 'Continuar' : 'Pausar',
                        icon: assetManager.isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                        variant: NeoButtonVariant.primary,
                        fullWidth: true,
                        onPressed: assetManager.isDownloading
                            ? (assetManager.isPaused
                                ? assetManager.resumeDownload
                                : assetManager.pauseDownload)
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
