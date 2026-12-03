import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/core/auth_provider.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/neo_brutal_theme.dart';
import '../../../widgets/core/loading_logo.dart';
import '../../../widgets/neo/neo_card.dart';
import '../../../widgets/neo/neo_icon_tile.dart';
import '../../../widgets/neo/neo_pill.dart';

/// Secção de atividade recente no Hub Inicial.
class RecentActivitySection extends StatefulWidget {
  const RecentActivitySection({super.key});

  @override
  State<RecentActivitySection> createState() => _RecentActivitySectionState();
}

class _RecentActivitySectionState extends State<RecentActivitySection> {
  Future<List<Map<String, dynamic>>>? _activityFuture;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          _activityFuture = context.read<AuthProvider>().getRecentActivity();
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Atividade Recente',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w900,
            color: nb.ink,
          ),
        ),
        const SizedBox(height: 12),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: _activityFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: LoadingLogo(size: 48),
                ),
              );
            }
            if (snapshot.hasError) {
              return Text(
                'Erro ao carregar atividade.',
                style: TextStyle(
                  color: AppColors.accentCoral,
                  fontWeight: FontWeight.w700,
                ),
              );
            }
            final activities = snapshot.data ?? [];
            if (activities.isEmpty) {
              return NeoCard(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Icon(Icons.history_rounded, color: nb.mutedInk, size: 20),
                    const SizedBox(width: 10),
                    Text(
                      'Nenhuma atividade recente ainda.',
                      style: TextStyle(
                        color: nb.mutedInk,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              );
            }

            final recent = activities.take(3).toList();
            return Column(
              children: recent.map((activity) {
                final type = (activity['type'] ?? 'GAME').toString();
                final title = (activity['title'] ?? '').toString();
                final description = (activity['description'] ?? '').toString();
                final points = (activity['points'] ?? '').toString();

                final (icon, color) = switch (type) {
                  'GLOBAL' => (Icons.campaign_rounded, AppColors.accentGold),
                  'LEVEL_UP' => (Icons.star_rounded, AppColors.accentPink),
                  'ACHIEVEMENT' =>
                    (Icons.military_tech_rounded, AppColors.accentSky),
                  _ => (Icons.videogame_asset_rounded, AppColors.accentMint),
                };

                String time = 'Recentemente';
                if (activity['createdAt'] != null) {
                  try {
                    final date =
                        DateTime.parse(activity['createdAt'].toString())
                            .toLocal();
                    final diff = DateTime.now().difference(date);
                    if (diff.inMinutes < 60) {
                      time = diff.inMinutes <= 1
                          ? 'Agora mesmo'
                          : '${diff.inMinutes}m atrás';
                    } else if (diff.inHours < 24) {
                      time = '${diff.inHours}h atrás';
                    } else {
                      time = '${diff.inDays}d atrás';
                    }
                  } catch (_) {}
                }

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: NeoCard(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        NeoIconTile(
                          icon: icon,
                          backgroundColor: color,
                          size: 38,
                          iconSize: 19,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w900,
                                  color: nb.ink,
                                ),
                              ),
                              if (description.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  description,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: nb.mutedInk,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 2),
                              Text(
                                time,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: nb.mutedInk,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (points.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          NeoPill(
                            label: points,
                            backgroundColor: nb.surfaceAlt,
                            fontSize: 11,
                            tabularNumbers: true,
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}
