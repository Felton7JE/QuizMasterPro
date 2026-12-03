import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/core/auth_provider.dart';
import '../../providers/game/room_provider.dart';
import '../../providers/game/category_provider.dart';
import '../../models/room_model.dart';
import '../../models/category_models.dart' as CategoryModels;
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../utils/format_utils.dart';
import '../../utils/snackbar_utils.dart';
import '../../widgets/core/responsive_chip.dart';
import '../../widgets/neo/neo_widgets.dart';
import 'package:quizmaster_pro/widgets/core/loading_logo.dart';

class SoloSetupScreen extends StatefulWidget {
  const SoloSetupScreen({super.key});

  @override
  State<SoloSetupScreen> createState() => _SoloSetupScreenState();
}

class _SoloSetupScreenState extends State<SoloSetupScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  Difficulty _difficulty = Difficulty.MEDIUM;
  int _questionCount = 10;
  int _questionTime = 20;
  CategoryModels.Category? _selectedCategory;
  bool _isStarting = false;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _animController.forward();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final catProv = context.read<CategoryProvider>();
      // Força o carregamento mesmo que já tenha categorias em cache
      await catProv.forceLoadCategories();
    });
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _startSoloGame() async {
    if (_isStarting) return;
    setState(() => _isStarting = true);

    final auth = context.read<AuthProvider>();
    final roomProv = context.read<RoomProvider>();

    final userId = auth.currentUser?.id;
    if (userId == null) {
      _showError('Utilizador nao autenticado. Por favor, inicia sessao.');
      setState(() => _isStarting = false);
      return;
    }

    final List<int> categoryIds =
        _selectedCategory != null ? [_selectedCategory!.id] : [];

    // 1. Criar sala CLASSIC
    final created = await roomProv.createRoom(
      roomName: 'Solo - ${auth.currentUser?.username ?? 'Jogador'}',
      gameMode: GameMode.CLASSIC,
      difficulty: _difficulty,
      maxPlayers: 1,
      questionTime: _questionTime,
      questionCount: _questionCount,
      categoryIds: categoryIds,
      assignmentType: 'CHOOSE',
      categoryAssignmentMode: 'AUTO',
      allowSpectators: false,
      enableChat: false,
      showRealTimeRanking: false,
      allowReconnection: false,
      hostId: int.parse(userId),
    );

    if (!created) {
      _showError(roomProv.error ?? 'Erro ao criar sala. Tente novamente.');
      setState(() => _isStarting = false);
      return;
    }

    // 2. Marcar como pronto
    await roomProv.setPlayerReady(userId);

    // 3. Iniciar o jogo
    final started = await roomProv.startGame(userId);
    if (!started) {
      _showError(roomProv.error ?? 'Erro ao iniciar jogo.');
      setState(() => _isStarting = false);
      return;
    }

    // 4. Obter gameId
    final gameId =
        roomProv.lastStartedGameId?.toString() ?? await roomProv.getGameId();
    if (gameId == null) {
      _showError('Nao foi possivel obter o ID do jogo.');
      setState(() => _isStarting = false);
      return;
    }

    if (!mounted) return;
    setState(() => _isStarting = false);

    // 5. Navegar para a tela de contagem (que depois vai para o quiz)
    Navigator.pushReplacementNamed(
      context,
      '/quiz-countdown',
      arguments: {
        'gameMode': 'CLASSIC',
        'gameId': gameId,
        'playerCategory': _selectedCategory?.name,
        'isSolo': true,
        'isPractice': true,
      },
    );
  }

  void _showError(String msg) {
    if (!mounted) return;
    AppSnackBar.showError(context, msg);
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    return NeoScaffold(
      appBar: const NeoAppBar(title: 'Treino Solo'),
      body: FadeTransition(
        opacity: _fadeAnim,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NeoCard(
                backgroundColor: nb.heroBg,
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    const NeoIconTile(
                      icon: Icons.person_rounded,
                      backgroundColor: AppColors.accentGold,
                      size: 52,
                      iconSize: 26,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Modo Solo',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: nb.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Treina ao teu ritmo, sem pressão',
                            style: TextStyle(
                              fontSize: 13,
                              color: nb.mutedInk,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              _buildSectionTitle('Categoria'),
              const SizedBox(height: 10),
              Consumer<CategoryProvider>(
                builder: (context, catProv, _) {
                  if (catProv.isLoading) {
                    return const Center(child: LoadingLogo(size: 48));
                  }
                  final cats = catProv.categories;
                  if (cats.isNotEmpty && _selectedCategory == null) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) setState(() => _selectedCategory = cats.first);
                    });
                  }
                  return Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      ...cats.map(
                        (c) => _buildCategoryChip(
                          c,
                          c.displayName.isNotEmpty
                              ? c.displayName
                              : FormatUtils.formatCategory(c.name),
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 24),
              _buildSectionTitle('Dificuldade'),
              const SizedBox(height: 10),
              NeoSegmentedControl<Difficulty>(
                selectedValue: _difficulty,
                activeColor: AppColors.accentGold,
                onChanged: (d) => setState(() => _difficulty = d),
                items: const [
                  NeoSegmentItem(
                    value: Difficulty.EASY,
                    label: 'Fácil',
                    icon: Icons.sentiment_satisfied_alt_rounded,
                  ),
                  NeoSegmentItem(
                    value: Difficulty.MEDIUM,
                    label: 'Médio',
                    icon: Icons.sentiment_neutral_rounded,
                  ),
                  NeoSegmentItem(
                    value: Difficulty.HARD,
                    label: 'Difícil',
                    icon: Icons.whatshot_rounded,
                  ),
                ],
              ),
              const SizedBox(height: 22),
              NeoCard(
                backgroundColor: nb.surface,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildSectionTitle('Perguntas'),
                        NeoPill(
                          label: '$_questionCount',
                          backgroundColor: AppColors.accentPink,
                          textColor: Colors.white,
                          tabularNumbers: true,
                        ),
                      ],
                    ),
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: AppColors.accentPink,
                        inactiveTrackColor: nb.divider,
                        thumbColor: AppColors.accentGold,
                        overlayColor: AppColors.accentPink.withValues(alpha: 0.2),
                        trackHeight: 6,
                      ),
                      child: Slider(
                        value: _questionCount.toDouble(),
                        min: 10,
                        max: 30,
                        divisions: 4,
                        onChanged: (v) => setState(() => _questionCount = v.round()),
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('10', style: TextStyle(color: nb.mutedInk, fontSize: 12, fontWeight: FontWeight.w700)),
                        Text('30', style: TextStyle(color: nb.mutedInk, fontSize: 12, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              NeoCard(
                backgroundColor: nb.surface,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildSectionTitle('Tempo por Pergunta'),
                        NeoPill(
                          label: '${_questionTime}s',
                          backgroundColor: AppColors.accentSky,
                          textColor: AppColors.onBrightInk,
                          tabularNumbers: true,
                        ),
                      ],
                    ),
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: AppColors.accentSky,
                        inactiveTrackColor: nb.divider,
                        thumbColor: AppColors.accentGold,
                        overlayColor: AppColors.accentSky.withValues(alpha: 0.2),
                        trackHeight: 6,
                      ),
                      child: Slider(
                        value: _questionTime.toDouble(),
                        min: 10,
                        max: 60,
                        divisions: 10,
                        onChanged: (v) => setState(() => _questionTime = v.round()),
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('10s', style: TextStyle(color: nb.mutedInk, fontSize: 12, fontWeight: FontWeight.w700)),
                        Text('60s', style: TextStyle(color: nb.mutedInk, fontSize: 12, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              NeoButton(
                label: _isStarting ? 'A preparar jogo...' : 'Jogar Agora',
                icon: Icons.play_arrow_rounded,
                variant: NeoButtonVariant.primary,
                fullWidth: true,
                height: 54,
                fontSize: 16,
                isLoading: _isStarting,
                onPressed: _isStarting ? null : _startSoloGame,
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String text) => Text(
        text,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w800,
          color: context.nb.ink,
        ),
      );

  IconData _getCategoryIcon(String? name) {
    if (name == null) return Icons.category_rounded;
    switch (name.toUpperCase()) {
      case 'MATH':
        return Icons.calculate_rounded;
      case 'PORTUGUESE':
        return Icons.language_rounded;
      case 'HISTORY':
        return Icons.history_edu_rounded;
      case 'GEOGRAPHY':
        return Icons.public_rounded;
      case 'SCIENCE':
        return Icons.science_rounded;
      case 'ENGLISH':
        return Icons.chat_rounded;
      case 'MIXED':
        return Icons.category_rounded;
      default:
        return Icons.category_rounded;
    }
  }

  Widget _buildCategoryChip(CategoryModels.Category? cat, String label) {
    final isSelected = cat == null ? _selectedCategory == null : _selectedCategory?.id == cat.id;
    return ResponsiveChip(
      icon: _getCategoryIcon(cat?.name),
      label: label,
      isSelected: isSelected,
      onTap: () => setState(() => _selectedCategory = cat),
    );
  }
}
