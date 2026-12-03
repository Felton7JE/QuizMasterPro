import 'package:flutter/material.dart';
import '../../models/game_model.dart';
import '../../models/room_model.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../utils/format_utils.dart';
import '../../widgets/economy/vip_badge_widget.dart';
import '../../widgets/neo/neo_widgets.dart';
import '../../widgets/profile/cosmetic_avatar.dart';

class TeamDetailsScreen extends StatelessWidget {
  final List<LeaderboardEntry> leaderboard;

  const TeamDetailsScreen({super.key, required this.leaderboard});

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final Map<TeamColor, int> teamScores = {};
    final Map<TeamColor, List<LeaderboardEntry>> teamPlayers = {
      TeamColor.RED: [],
      TeamColor.BLUE: [],
    };
    final Map<TeamColor, LeaderboardEntry?> teamMVPs = {};
    final Map<TeamColor, LeaderboardEntry?> teamFlashes = {};
    final Map<TeamColor, LeaderboardEntry?> teamSnipers = {};

    for (final entry in leaderboard) {
      if (entry.team != null) {
        final team = entry.team!;
        teamPlayers[team]?.add(entry);
        teamScores[team] = (teamScores[team] ?? 0) + entry.score;

        if (teamMVPs[team] == null || entry.score > teamMVPs[team]!.score) {
          teamMVPs[team] = entry;
        }
        if (entry.correctAnswers > 0) {
          if (teamFlashes[team] == null ||
              entry.averageTime < teamFlashes[team]!.averageTime) {
            teamFlashes[team] = entry;
          }
        }
        final acc = entry.totalAnswers > 0
            ? entry.correctAnswers / entry.totalAnswers
            : 0.0;
        final currentAcc = teamSnipers[team] != null &&
                teamSnipers[team]!.totalAnswers > 0
            ? teamSnipers[team]!.correctAnswers / teamSnipers[team]!.totalAnswers
            : 0.0;
        if (teamSnipers[team] == null ||
            acc > currentAcc ||
            (acc == currentAcc && entry.score > teamSnipers[team]!.score)) {
          teamSnipers[team] = entry;
        }
      }
    }

    teamPlayers[TeamColor.RED]?.sort((a, b) => b.score.compareTo(a.score));
    teamPlayers[TeamColor.BLUE]?.sort((a, b) => b.score.compareTo(a.score));

    final totalRedScore = teamScores[TeamColor.RED] ?? 0;
    final totalBlueScore = teamScores[TeamColor.BLUE] ?? 0;
    final globalScore = totalRedScore + totalBlueScore;
    final redPercentage = globalScore > 0 ? totalRedScore / globalScore : 0.5;

    return NeoScaffold(
      appBar: const NeoAppBar(title: 'Detalhes das Equipas'),
      body: SafeArea(
        child: leaderboard.isEmpty || (totalRedScore == 0 && totalBlueScore == 0)
            ? Center(
                child: Text(
                  'Modo Individual (Equipas não selecionadas)',
                  style: TextStyle(
                    color: nb.ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildTugOfWarBar(
                        nb, totalRedScore, totalBlueScore, redPercentage),
                    const SizedBox(height: 18),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _buildTeamAwards(
                            nb,
                            TeamColor.RED,
                            teamMVPs[TeamColor.RED],
                            teamFlashes[TeamColor.RED],
                            teamSnipers[TeamColor.RED],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildTeamAwards(
                            nb,
                            TeamColor.BLUE,
                            teamMVPs[TeamColor.BLUE],
                            teamFlashes[TeamColor.BLUE],
                            teamSnipers[TeamColor.BLUE],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Contribuição Individual',
                      style: TextStyle(
                        color: nb.ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _buildTeamPlayerList(
                            nb,
                            TeamColor.RED,
                            teamPlayers[TeamColor.RED] ?? [],
                            totalRedScore,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildTeamPlayerList(
                            nb,
                            TeamColor.BLUE,
                            teamPlayers[TeamColor.BLUE] ?? [],
                            totalBlueScore,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildTugOfWarBar(
    NeoBrutalTheme nb,
    int redScore,
    int blueScore,
    double redPercentage,
  ) {
    final redFlex = (redPercentage * 100).round().clamp(5, 95);
    final blueFlex = 100 - redFlex;

    return NeoCard(
      backgroundColor: nb.heroBg,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$redScore PTS',
                style: const TextStyle(
                  color: AppColors.accentCoral,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              NeoPill(
                label: 'VS',
                backgroundColor: AppColors.accentGold,
                textColor: AppColors.onBrightInk,
              ),
              Text(
                '$blueScore PTS',
                style: const TextStyle(
                  color: AppColors.accentSky,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            height: 20,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: nb.border, width: 1.8),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: Row(
                children: [
                  Expanded(
                    flex: redFlex,
                    child: Container(color: AppColors.accentCoral),
                  ),
                  Expanded(
                    flex: blueFlex,
                    child: Container(color: AppColors.accentSky),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTeamAwards(
    NeoBrutalTheme nb,
    TeamColor team,
    LeaderboardEntry? mvp,
    LeaderboardEntry? flash,
    LeaderboardEntry? sniper,
  ) {
    final teamColor =
        team == TeamColor.RED ? AppColors.accentCoral : AppColors.accentSky;
    final bg = team == TeamColor.RED ? nb.pillPink : nb.pillBlue;
    final teamName =
        team == TeamColor.RED ? 'Equipa Vermelha' : 'Equipa Azul';

    return NeoCard(
      backgroundColor: bg,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            teamName,
            style: TextStyle(
              color: nb.ink,
              fontWeight: FontWeight.w900,
              fontSize: 13.5,
            ),
          ),
          Divider(color: nb.divider, height: 16),
          _buildAwardItem(nb, '👑 MVP', mvp, '${mvp?.score ?? 0}', teamColor),
          _buildAwardItem(
            nb,
            '⚡ Rápido',
            flash,
            '${flash?.averageTime.toStringAsFixed(1) ?? 0}s',
            teamColor,
          ),
          _buildAwardItem(
            nb,
            '🎯 Precisão',
            sniper,
            '${sniper?.correctAnswers ?? 0}/${sniper?.totalAnswers ?? 0}',
            teamColor,
          ),
        ],
      ),
    );
  }

  Widget _buildAwardItem(
    NeoBrutalTheme nb,
    String title,
    LeaderboardEntry? player,
    String stat,
    Color color,
  ) {
    final display = player != null
        ? FormatUtils.formatPublicUsername(player.username)
        : '-';
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: nb.mutedInk,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              if (player != null) ...[
                CosmeticAvatar(
                  radius: 11,
                  avatarUrl: player.avatar,
                  username: display,
                  activeAvatarId: player.activeAvatarId,
                  activeFrameId: player.activeFrameId,
                  isVip: player.isVip,
                ),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: player != null
                    ? VipUsernameText(
                        username: display,
                        isVip: player.isVip,
                        showBadge: false,
                        style: TextStyle(
                          color: nb.ink,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      )
                    : Text('-', style: TextStyle(color: nb.ink)),
              ),
              Text(
                stat,
                style: TextStyle(
                  color: nb.ink,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w900,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTeamPlayerList(
    NeoBrutalTheme nb,
    TeamColor team,
    List<LeaderboardEntry> players,
    int teamTotalScore,
  ) {
    final teamColor =
        team == TeamColor.RED ? AppColors.accentCoral : AppColors.accentSky;

    return Column(
      children: players.map((p) {
        final contribution =
            teamTotalScore > 0 ? (p.score / teamTotalScore).clamp(0.0, 1.0) : 0.0;
        final display = FormatUtils.formatPublicUsername(p.username);
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: NeoCard(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CosmeticAvatar(
                      radius: 12,
                      avatarUrl: p.avatar,
                      username: display,
                      activeAvatarId: p.activeAvatarId,
                      activeFrameId: p.activeFrameId,
                      isVip: p.isVip,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: VipUsernameText(
                        username: display,
                        isVip: p.isVip,
                        showBadge: false,
                        style: TextStyle(
                          color: nb.ink,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      '${p.score}',
                      style: TextStyle(
                        color: nb.ink,
                        fontWeight: FontWeight.w900,
                        fontSize: 12.5,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: contribution,
                    backgroundColor: nb.surfaceAlt,
                    valueColor: AlwaysStoppedAnimation<Color>(teamColor),
                    minHeight: 7,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${(contribution * 100).toInt()}% da equipa',
                  style: TextStyle(
                    color: nb.mutedInk,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}
