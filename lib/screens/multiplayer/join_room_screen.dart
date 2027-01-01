import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../models/room_model.dart';
import '../../providers/core/auth_provider.dart';
import '../../providers/game/room_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../utils/format_utils.dart';
import '../../widgets/core/app_logo_text.dart';
import '../../widgets/neo/neo_widgets.dart';

class JoinRoomScreen extends StatefulWidget {
  const JoinRoomScreen({super.key});

  @override
  State<JoinRoomScreen> createState() => _JoinRoomScreenState();
}

class _JoinRoomScreenState extends State<JoinRoomScreen> {
  final _formKey = GlobalKey<FormState>();
  final _roomCodeController = TextEditingController();
  final _passwordController = TextEditingController();
  final _usernameController = TextEditingController();

  bool _isLoading = false;
  bool _showPassword = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.currentUser?.username != null) {
      _usernameController.text = authProvider.currentUser!.username;
    }
  }

  @override
  void dispose() {
    _roomCodeController.dispose();
    _passwordController.dispose();
    _usernameController.dispose();
    super.dispose();
  }

  Future<void> _joinRoom() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final roomProvider = Provider.of<RoomProvider>(context, listen: false);
      final roomCode = _roomCodeController.text.trim().toUpperCase();
      final roomPreview = await roomProvider.getRoomPreview(roomCode);

      if (!mounted) return;
      setState(() => _isLoading = false);

      if (roomPreview != null) {
        _showRoomPreviewDialog(roomPreview, roomCode);
      } else {
        setState(() {
          _error = 'Não foi possível carregar os detalhes da sala.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = _formatError(e.toString());
          _isLoading = false;
        });
      }
    }
  }

  void _showRoomPreviewDialog(RoomModel room, String roomCode) {
    final hasPassword = room.isPasswordProtected;
    final tempPasswordController =
        TextEditingController(text: _passwordController.text.trim());

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        final nb = ctx.nb;
        return Dialog(
          backgroundColor: Colors.transparent,
          child: NeoCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Detalhes da Sala',
                        style: TextStyle(
                          color: nb.ink,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (hasPassword)
                      const NeoPill(
                        label: 'Privada',
                        icon: Icons.lock_rounded,
                        backgroundColor: AppColors.accentGold,
                        textColor: AppColors.onBrightInk,
                        iconColor: AppColors.onBrightInk,
                        fontSize: 11,
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                NeoCard(
                  backgroundColor: nb.surfaceAlt,
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Anfitrião: ${FormatUtils.formatPublicUsername(room.hostName, fallback: 'Anfitrião')}',
                        style: TextStyle(
                          color: nb.ink,
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Modo: ${FormatUtils.formatGameMode(room.gameMode)} · ${room.questionCount} questões',
                        style: TextStyle(
                          color: nb.mutedInk,
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (hasPassword) ...[
                  NeoInputField(
                    controller: tempPasswordController,
                    obscureText: true,
                    labelText: 'Senha da Sala',
                    prefixIcon: Icons.lock_rounded,
                  ),
                  const SizedBox(height: 12),
                ],
                NeoCard(
                  backgroundColor: nb.pillGold,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.monetization_on_rounded,
                        color: AppColors.accentGold,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Entrada: ${room.entryFee ?? 0} moedas',
                          style: TextStyle(
                            color: nb.ink,
                            fontWeight: FontWeight.w900,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: NeoButton(
                        label: 'Cancelar',
                        variant: NeoButtonVariant.surface,
                        onPressed: () => Navigator.of(ctx).pop(),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: NeoButton(
                        label: 'Entrar →',
                        variant: NeoButtonVariant.primary,
                        onPressed: () {
                          final passToUse = tempPasswordController.text.trim();
                          _passwordController.text = passToUse;
                          Navigator.of(ctx).pop();
                          _executeJoinRoom(
                            roomCode,
                            password: passToUse.isNotEmpty ? passToUse : null,
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _executeJoinRoom(String roomCode, {String? password}) async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final roomProvider = Provider.of<RoomProvider>(context, listen: false);
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.currentUser?.id ??
          'guest_${DateTime.now().millisecondsSinceEpoch}';

      final pass = password ??
          (_passwordController.text.trim().isNotEmpty
              ? _passwordController.text.trim()
              : null);
      final success =
          await roomProvider.joinRoom(roomCode, userId, password: pass);

      if (success && mounted) {
        final gameMode = roomProvider.currentRoom?.gameMode;
        if (gameMode == GameMode.DUEL) {
          Navigator.pushReplacementNamed(context, '/duel-lobby');
        } else if (gameMode == GameMode.KAHOOT) {
          Navigator.pushReplacementNamed(context, '/kahoot-lobby');
        } else {
          Navigator.pushReplacementNamed(context, '/team-lobby');
        }
      } else if (!success && mounted) {
        setState(() {
          _error = roomProvider.error ?? 'Erro ao entrar na sala.';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = _formatError(e.toString());
          _isLoading = false;
        });
      }
    }
  }

  String _formatError(String error) {
    if (error.contains('Senha incorreta')) {
      return 'Senha incorreta! Verifique a senha com o criador da sala.';
    } else if (error.contains('Energia insuficiente')) {
      return 'Energia insuficiente para entrar na partida.';
    } else if (error.contains('404') || error.contains('não encontrada')) {
      return 'Sala não encontrada. Verifique o código.';
    } else if (error.contains('cheia')) {
      return 'A sala já está cheia.';
    } else if (error.contains('403')) {
      return 'Acesso negado. A sala pode ser privada ou estar cheia.';
    } else if (error.contains('400')) {
      return 'Código de sala inválido.';
    }
    return error
        .replaceAll('Exception:', '')
        .replaceAll('RuntimeException:', '')
        .trim();
  }

  Future<void> _pasteFromClipboard() async {
    try {
      final clipboardData = await Clipboard.getData(Clipboard.kTextPlain);
      if (clipboardData?.text != null) {
        setState(() {
          _roomCodeController.text =
              clipboardData!.text!.trim().toUpperCase();
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;

    return NeoScaffold(
      appBar: NeoAppBar(
        titleWidget: const AppLogoText(fontSize: 18),
        actions: [
          NeoPill(
            label: 'Início',
            icon: Icons.home_rounded,
            onTap: () => Navigator.pushNamedAndRemoveUntil(
              context,
              '/menu',
              (route) => false,
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              NeoCard(
                backgroundColor: nb.heroBg,
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const NeoIconTile(
                      icon: Icons.pin_rounded,
                      backgroundColor: AppColors.accentGold,
                      size: 48,
                      iconSize: 24,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Entrar numa Sala',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: nb.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Digite o código de 6 dígitos enviado pelo anfitrião',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: nb.mutedInk,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              NeoCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'CÓDIGO PIN DA SALA',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.7,
                            color: nb.mutedInk,
                          ),
                        ),
                        NeoPill(
                          label: 'Colar',
                          icon: Icons.paste_rounded,
                          backgroundColor: nb.pillGreen,
                          onTap: _pasteFromClipboard,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _roomCodeController,
                      textCapitalization: TextCapitalization.characters,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        color: nb.ink,
                        letterSpacing: 6,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                      decoration: InputDecoration(
                        hintText: 'SF1X7I',
                        hintStyle: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: nb.mutedInk.withValues(alpha: 0.4),
                          letterSpacing: 6,
                        ),
                        filled: true,
                        fillColor: nb.surfaceAlt,
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Digite o código da sala';
                        }
                        if (value.trim().length != 6) {
                          return 'O código deve ter 6 caracteres';
                        }
                        return null;
                      },
                      inputFormatters: [
                        LengthLimitingTextInputFormatter(6),
                        FilteringTextInputFormatter.allow(RegExp(r'[A-Z0-9]')),
                      ],
                      onChanged: (value) {
                        final upper = value.toUpperCase();
                        if (upper != value) {
                          _roomCodeController.value = TextEditingValue(
                            text: upper,
                            selection:
                                TextSelection.collapsed(offset: upper.length),
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              NeoCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SENHA (OPCIONAL)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.7,
                        color: nb.mutedInk,
                      ),
                    ),
                    const SizedBox(height: 8),
                    NeoInputField(
                      controller: _passwordController,
                      obscureText: !_showPassword,
                      hintText: 'Deixe vazio se a sala for pública',
                      prefixIcon: Icons.lock_outline_rounded,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _showPassword
                              ? Icons.visibility_rounded
                              : Icons.visibility_off_rounded,
                          color: nb.mutedInk,
                        ),
                        onPressed: () =>
                            setState(() => _showPassword = !_showPassword),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'SEU APELIDO NA SALA',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.7,
                        color: nb.mutedInk,
                      ),
                    ),
                    const SizedBox(height: 8),
                    NeoInputField(
                      controller: _usernameController,
                      hintText: 'Como você quer ser chamado?',
                      prefixIcon: Icons.person_rounded,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Digite seu nome';
                        }
                        if (value.trim().length < 2) {
                          return 'Mínimo 2 caracteres';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              NeoButton(
                fullWidth: true,
                height: 52,
                variant: NeoButtonVariant.primary,
                isLoading: _isLoading,
                label: 'ENTRAR NA SALA →',
                onPressed: _isLoading ? null : _joinRoom,
              ),
              if (_error != null) ...[
                const SizedBox(height: 14),
                NeoCard(
                  backgroundColor: nb.pillPink,
                  borderColor: AppColors.accentCoral,
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        color: AppColors.accentCoral,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _error!,
                          style: TextStyle(
                            color: nb.ink,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
