import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/room_model.dart';
import '../../providers/core/auth_provider.dart';
import '../../providers/game/category_provider.dart';
import '../../providers/game/room_provider.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../utils/snackbar_utils.dart';
import '../../widgets/core/app_logo_text.dart';
import '../../widgets/neo/neo_widgets.dart';
import '../create_room/widgets/advanced_settings_section.dart';
import '../create_room/widgets/basic_info_section.dart';
import '../create_room/widgets/game_config_section.dart';
import '../create_room/widgets/mode_selection_section.dart';

class CreateRoomScreen extends StatefulWidget {
  final String? initialMode;
  final String? invitedFriendId;

  const CreateRoomScreen({super.key, this.initialMode, this.invitedFriendId});

  @override
  State<CreateRoomScreen> createState() => _CreateRoomScreenState();
}

class _CreateRoomScreenState extends State<CreateRoomScreen> {
  final _formKey = GlobalKey<FormState>();
  final _roomNameController = TextEditingController();
  final _passwordController = TextEditingController();

  late String _selectedMode;
  String _selectedCategory = '';
  String _selectedDifficulty = 'medium';
  String _selectedConnection = 'online';
  int _maxPlayers = 8;
  int _teamCount = 2;
  int _questionTime = 15;
  int _questionCount = 10;
  bool _allowSpectators = true;
  bool _enableChat = true;
  bool _showRealTimeRanking = true;
  bool _allowReconnection = true;
  int _entryFee = 0;
  bool _showAdvanced = false;
  bool _isCreatingRoom = false;

  List<String> _selectedTeamCategories = [];
  String _teamAssignmentType = 'CHOOSE';
  String _categoryAssignmentMode = 'MANUAL';

  @override
  void initState() {
    super.initState();
    _selectedMode = widget.initialMode ?? 'team';
    if (widget.initialMode == 'duel') {
      _maxPlayers = 2;
    }
    _roomNameController.text = _selectedMode == 'duel'
        ? 'Duelo 1v1'
        : (_selectedMode == 'kahoot' ? 'Arena Quiz' : 'Sala em Equipe');

    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<CategoryProvider>(context, listen: false).loadCategories();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final catProvider = Provider.of<CategoryProvider>(context);
    if (!catProvider.isLoading && catProvider.categories.isNotEmpty) {
      if (_selectedCategory.isEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            setState(() => _selectedCategory =
                catProvider.categories.first.name.toLowerCase());
          }
        });
      }
      if (_selectedTeamCategories.isEmpty &&
          catProvider.categories.length >= 2) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            setState(() {
              _selectedTeamCategories = [
                catProvider.categories[0].name.toLowerCase(),
                catProvider.categories[1].name.toLowerCase(),
              ];
            });
          }
        });
      }
    }
    final args =
        ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    if (args != null && args['gameMode'] != null) {
      _selectedMode = args['gameMode'];
    }
  }

  Future<void> _createRoom() async {
    if (!_formKey.currentState!.validate()) return;

    final authProvider = context.read<AuthProvider>();
    final roomProvider = context.read<RoomProvider>();

    if (authProvider.currentUser == null) {
      AppSnackBar.showError(
          context, 'Você precisa estar logado para criar uma sala');
      return;
    }

    setState(() => _isCreatingRoom = true);

    try {
      final categoryProvider =
          Provider.of<CategoryProvider>(context, listen: false);
      final List<int> categoryIds = [];

      if (_selectedMode == 'team') {
        for (final catName in _selectedTeamCategories) {
          final category = categoryProvider.getCategoryByName(catName) ??
              categoryProvider.getCategoryByDisplayName(catName);
          if (category != null) categoryIds.add(category.id);
        }
      } else if (_selectedCategory.toLowerCase() == 'mixed') {
        final mixedCat = categoryProvider.getCategoryByName('MIXED');
        if (mixedCat != null) {
          categoryIds.add(mixedCat.id);
        } else if (categoryProvider.categories.isNotEmpty) {
          categoryIds.addAll(categoryProvider.categories.map((c) => c.id));
        }
      } else {
        final category = categoryProvider.getCategoryByName(_selectedCategory) ??
            categoryProvider.getCategoryByDisplayName(_selectedCategory);
        if (category != null) categoryIds.add(category.id);
      }

      if (categoryIds.isEmpty && categoryProvider.categories.isNotEmpty) {
        categoryIds.add(categoryProvider.categories.first.id);
      }

      if (categoryIds.isEmpty) {
        if (mounted) {
          setState(() => _isCreatingRoom = false);
          AppSnackBar.showError(
              context, 'Nenhuma categoria carregada do servidor.');
        }
        return;
      }

      final roomName = _roomNameController.text.trim();
      final hostId = int.parse(authProvider.currentUser!.id.toString());

      final success = await roomProvider.createRoom(
        roomName: roomName,
        password: _passwordController.text.trim().isEmpty
            ? null
            : _passwordController.text.trim(),
        gameMode: _selectedMode == 'team'
            ? GameMode.TEAM
            : (_selectedMode == 'duel'
                ? GameMode.DUEL
                : (_selectedMode == 'kahoot'
                    ? GameMode.KAHOOT
                    : GameMode.CLASSIC)),
        difficulty: _mapDifficultyToApi(_selectedDifficulty),
        maxPlayers: _selectedMode == 'duel' ? 2 : _maxPlayers,
        teamCount: _selectedMode == 'team' ? _teamCount : 2,
        questionTime: _questionTime,
        questionCount: _questionCount,
        categoryIds: categoryIds,
        assignmentType: _teamAssignmentType,
        categoryAssignmentMode: _categoryAssignmentMode,
        allowSpectators: _allowSpectators,
        enableChat: _enableChat,
        showRealTimeRanking: _showRealTimeRanking,
        allowReconnection: _allowReconnection,
        entryFee: _entryFee > 0 ? _entryFee : null,
        hostId: hostId,
      );

      if (!mounted) return;
      if (success && roomProvider.currentRoom != null) {
        AppSnackBar.showSuccess(context, 'Sala criada com sucesso!');
        final lobbyRoute = switch (_selectedMode) {
          'duel' => '/duel-lobby',
          'kahoot' => '/kahoot-lobby',
          _ => '/team-lobby',
        };
        Navigator.pushReplacementNamed(context, lobbyRoute);
      } else {
        AppSnackBar.showError(
            context, roomProvider.error ?? 'Erro ao criar sala');
      }
    } catch (e) {
      if (mounted) AppSnackBar.showError(context, e.toString());
    } finally {
      if (mounted) setState(() => _isCreatingRoom = false);
    }
  }

  Difficulty _mapDifficultyToApi(String localDifficulty) {
    switch (localDifficulty) {
      case 'easy':
        return Difficulty.EASY;
      case 'hard':
        return Difficulty.HARD;
      case 'medium':
      default:
        return Difficulty.MEDIUM;
    }
  }

  @override
  void dispose() {
    _roomNameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    return NeoScaffold(
      appBar: NeoAppBar(
        titleWidget: const AppLogoText(fontSize: 18),
        actions: [
          NeoPill(
            label: 'Menu',
            icon: Icons.home_rounded,
            onTap: () => Navigator.pushNamed(context, '/menu'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Criar Nova Sala',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: nb.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Configure sua sala e convide amigos para jogar',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: nb.mutedInk,
                ),
              ),
              const SizedBox(height: 18),
              BasicInfoSection(
                roomNameController: _roomNameController,
                passwordController: _passwordController,
                maxPlayers: _maxPlayers,
                teamCount: _teamCount,
                selectedMode: _selectedMode,
                onTeamCountChanged: (val) {
                  if (val != null) {
                    setState(() {
                      _teamCount = val;
                      final opts = BasicInfoSection.playerOptionsFor(_selectedMode, _teamCount);
                      if (!opts.contains(_maxPlayers)) {
                        _maxPlayers = opts.first;
                      }
                    });
                  }
                },
                onMaxPlayersChanged: (val) {
                  if (val != null) setState(() => _maxPlayers = val);
                },
              ),
              const SizedBox(height: 18),
              ModeSelectionSection(
                selectedMode: _selectedMode,
                onEditMode: () => Navigator.pop(context),
              ),
              const SizedBox(height: 18),
              GameConfigSection(
                selectedMode: _selectedMode,
                selectedTeamCategories: _selectedTeamCategories,
                selectedCategory: _selectedCategory,
                teamAssignmentType: _teamAssignmentType,
                categoryAssignmentMode: _categoryAssignmentMode,
                maxPlayers: _maxPlayers,
                selectedDifficulty: _selectedDifficulty,
                questionTime: _questionTime,
                questionCount: _questionCount,
                selectedConnection: _selectedConnection,
                entryFee: _entryFee,
                onEntryFeeChanged: (val) =>
                    setState(() => _entryFee = val ?? 0),
                onTeamCategoryToggled: (cat) {
                  setState(() {
                    if (_selectedTeamCategories.contains(cat)) {
                      if (_selectedTeamCategories.length > 2) {
                        _selectedTeamCategories.remove(cat);
                      }
                    } else {
                      if (_selectedTeamCategories.length < 4) {
                        _selectedTeamCategories.add(cat);
                      }
                    }
                  });
                },
                onCategoryChanged: (cat) =>
                    setState(() => _selectedCategory = cat),
                onTeamAssignmentTypeChanged: (type) =>
                    setState(() => _teamAssignmentType = type),
                onCategoryAssignmentModeChanged: (mode) =>
                    setState(() => _categoryAssignmentMode = mode),
                onMaxPlayersChanged: (val) {
                  if (val != null) setState(() => _maxPlayers = val);
                },
                onDifficultyChanged: (diff) =>
                    setState(() => _selectedDifficulty = diff),
                onQuestionTimeChanged: (val) {
                  if (val != null) setState(() => _questionTime = val);
                },
                onQuestionCountChanged: (val) {
                  if (val != null) setState(() => _questionCount = val);
                },
                onConnectionChanged: (conn) =>
                    setState(() => _selectedConnection = conn),
              ),
              const SizedBox(height: 18),
              AdvancedSettingsSection(
                showAdvanced: _showAdvanced,
                allowSpectators: _allowSpectators,
                enableChat: _enableChat,
                showRealTimeRanking: _showRealTimeRanking,
                allowReconnection: _allowReconnection,
                onToggleShowAdvanced: () =>
                    setState(() => _showAdvanced = !_showAdvanced),
                onAllowSpectatorsChanged: (val) =>
                    setState(() => _allowSpectators = val),
                onEnableChatChanged: (val) => setState(() => _enableChat = val),
                onShowRealTimeRankingChanged: (val) =>
                    setState(() => _showRealTimeRanking = val),
                onAllowReconnectionChanged: (val) =>
                    setState(() => _allowReconnection = val),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: NeoButton(
                      label: 'Cancelar',
                      variant: NeoButtonVariant.surface,
                      height: 50,
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: NeoButton(
                      label: 'CRIAR SALA →',
                      variant: NeoButtonVariant.gold,
                      height: 50,
                      isLoading: _isCreatingRoom,
                      onPressed: _isCreatingRoom ? null : _createRoom,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
