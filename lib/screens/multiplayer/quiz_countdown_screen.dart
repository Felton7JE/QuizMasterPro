import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/room_model.dart';
import '../../providers/core/auth_provider.dart';
import '../../providers/game/room_provider.dart';
import '../../services/question_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../utils/format_utils.dart';
import '../../widgets/neo/neo_widgets.dart';

class QuizCountdownScreen extends StatefulWidget {
  const QuizCountdownScreen({super.key});

  @override
  State<QuizCountdownScreen> createState() => _QuizCountdownScreenState();
}

class _QuizCountdownScreenState extends State<QuizCountdownScreen>
    with TickerProviderStateMixin {
  int _countdown = 3;
  bool _prefetching = false;
  String? _prefetchError;
  String? _gameId;
  String? _playerCategory;
  Map<String, dynamic>? _prefetchedQuestion;
  Timer? _timer;
  late AnimationController _scaleController;
  late AnimationController _fadeController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    )..forward();

    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 260),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 0.72, end: 1.0).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.easeOutBack),
    );

    _fadeAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeOut),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final args =
          ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
      final startsAtIso = args != null ? args['startsAt'] as String? : null;

      _gameId = args?['gameId']?.toString();
      final argCategory = (args?['playerCategory'] as String?)?.trim();

      final auth = Provider.of<AuthProvider>(context, listen: false);
      final roomProv = Provider.of<RoomProvider>(context, listen: false);
      final userId = auth.currentUser?.id;

      if (argCategory != null && argCategory.isNotEmpty) {
        _playerCategory = argCategory;
      } else {
        final player = roomProv.currentRoom?.players.firstWhere(
          (p) => p.userId == userId,
          orElse: () => PlayerInRoom(
            userId: '',
            username: '',
            fullName: '',
            isReady: false,
            isHost: false,
          ),
        );
        if (player != null && player.userId.isNotEmpty) {
          _playerCategory = player.assignedCategory;
        }
      }

      if (startsAtIso != null) {
        final startsAt = DateTime.tryParse(startsAtIso)?.toLocal();
        if (startsAt != null) {
          final diffSecs = startsAt.difference(DateTime.now()).inSeconds;
          if (mounted) {
            setState(() => _countdown = diffSecs.clamp(0, 10));
          }
        }
      }

      if (_gameId != null &&
          _gameId!.isNotEmpty &&
          !_gameId!.startsWith('fallback')) {
        final userIdStr = auth.currentUser?.id;
        if (userIdStr != null && userIdStr.isNotEmpty) {
          _prefetchQuestions(_gameId!, _playerCategory ?? '');
        }
      }

      _startCountdown();
    });
  }

  Future<void> _prefetchQuestions(String gameId, String playerCategory) async {
    setState(() {
      _prefetching = true;
      _prefetchError = null;
    });

    try {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final questionService =
          Provider.of<QuestionService>(context, listen: false);
      final userIdStr = auth.currentUser?.id;
      if (userIdStr == null || userIdStr.isEmpty) {
        throw Exception('Usuário não autenticado');
      }

      final userId = int.tryParse(userIdStr);
      final gid = int.tryParse(gameId);
      if (userId == null || gid == null) {
        throw Exception('IDs inválidos para prefetch');
      }

      final resp = await questionService.getCurrentQuestionForPlayer(gid, userId);
      if (mounted) {
        setState(() {
          _prefetchedQuestion = Map<String, dynamic>.from(resp);
        });
      }
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('QuizCountdown prefetch error: $e\n$st');
      }
      if (mounted) {
        setState(() => _prefetchError = e.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _prefetching = false);
      }
    }
  }

  void _startCountdown() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_countdown > 0) {
        _scaleController.reset();
        _scaleController.forward();
        setState(() => _countdown--);
      } else {
        timer.cancel();
        _fadeController.forward().then((_) {
          if (!mounted) return;
          final args = ModalRoute.of(context)?.settings.arguments
                  as Map<String, dynamic>? ??
              {};
          final gameMode = args['gameMode']?.toString() ?? '';

          final targetRoute = switch (gameMode) {
            'KAHOOT' => '/kahoot-game',
            'SURVIVAL' => '/survival-game',
            'TIME_ATTACK' => '/time-attack-game',
            'SOLO_MAP' => '/solo-game',
            'BOSS_BATTLE' => '/boss-battle',
            _ => '/quiz-game',
          };

          Navigator.pushReplacementNamed(
            context,
            targetRoute,
            arguments: {
              ...args,
              'gameId': _gameId,
              'playerCategory': _playerCategory,
              'prefetched': true,
              'prefetchedQuestion': _prefetchedQuestion,
            },
          );
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _scaleController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  Color _getCountdownColor(int count) {
    switch (count) {
      case 3:
        return AppColors.accentMint;
      case 2:
        return AppColors.accentGold;
      case 1:
        return AppColors.accentPink;
      default:
        return AppColors.accentSky;
    }
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final args =
        ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>? ??
            {};
    final gameModeArg = args['gameMode']?.toString() ?? '';
    final room = Provider.of<RoomProvider>(context, listen: false).currentRoom;

    final (timeLabel, qLabel, modeLabel) = switch (gameModeArg) {
      'SURVIVAL' => ('Infinito', 'Infinitas', 'Sobrevivência'),
      'TIME_ATTACK' => ('45s Iniciais', 'Infinitas', 'Contra o Tempo'),
      'SOLO_MAP' => ('15s / quest.', 'Aventura', 'Jornada Solo'),
      'BOSS_BATTLE' => ('15s / quest.', 'Chefe', 'Boss Battle'),
      _ => (
          '${room?.questionTime ?? 15}s',
          '${room?.questionCount ?? 10} Qs',
          room != null ? FormatUtils.formatGameMode(room.gameMode) : 'Partida',
        ),
    };

    final countColor = _getCountdownColor(_countdown);

    return NeoScaffold(
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (_playerCategory != null && _playerCategory!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 18),
                      child: NeoPill(
                        label: FormatUtils.formatCategory(_playerCategory!),
                        backgroundColor: nb.pillPink,
                        fontSize: 13,
                      ),
                    ),
                  ScaleTransition(
                    scale: _scaleAnimation,
                    child: NeoCard(
                      backgroundColor:
                          _countdown > 0 ? countColor : AppColors.accentMint,
                      borderColor: AppColors.onBrightInk,
                      borderRadius: 32,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 38,
                        vertical: 28,
                      ),
                      child: Text(
                        _countdown > 0 ? '$_countdown' : 'VALENDO!',
                        style: TextStyle(
                          fontSize: _countdown > 0 ? 66 : 28,
                          fontWeight: FontWeight.w900,
                          color: _countdown == 1
                              ? Colors.white
                              : AppColors.onBrightInk,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  Text(
                    'Prepare os dedos!',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: nb.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Quanto mais rápido responder, maior o bônus.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: nb.mutedInk,
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (_prefetching)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: NeoPill(
                        label: 'A carregar primeira pergunta...',
                        backgroundColor: nb.surface,
                      ),
                    )
                  else if (_prefetchError != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        'Conectando ao servidor...',
                        style: TextStyle(
                          color: nb.mutedInk,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  NeoStatRow(
                    items: [
                      NeoStatItem(value: timeLabel, label: 'Tempo'),
                      NeoStatItem(value: qLabel, label: 'Perguntas'),
                      NeoStatItem(value: modeLabel, label: 'Modo'),
                    ],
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
