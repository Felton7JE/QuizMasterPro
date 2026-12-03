import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../providers/core/auth_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../utils/snackbar_utils.dart';
import '../../widgets/neo/neo_widgets.dart';

class NicknameScreen extends StatefulWidget {
  const NicknameScreen({super.key});

  @override
  State<NicknameScreen> createState() => _NicknameScreenState();
}

class _NicknameScreenState extends State<NicknameScreen> {
  final TextEditingController _nicknameController = TextEditingController();
  Timer? _debounce;
  bool _isChecking = false;
  bool? _isAvailable;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _nicknameController.addListener(_onNicknameChanged);
  }

  @override
  void dispose() {
    _nicknameController.removeListener(_onNicknameChanged);
    _nicknameController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onNicknameChanged() {
    if (_debounce?.isActive ?? false) _debounce!.cancel();

    final nickname = _nicknameController.text.trim();
    if (nickname.isEmpty) {
      setState(() {
        _isAvailable = null;
        _errorMessage = '';
      });
      return;
    }

    if (nickname.length < 3) {
      setState(() {
        _isAvailable = false;
        _errorMessage = 'Mínimo de 3 caracteres';
      });
      return;
    }

    if (nickname.contains('@')) {
      setState(() {
        _isAvailable = false;
        _errorMessage = 'Caractere @ não permitido';
      });
      return;
    }

    setState(() {
      _isChecking = true;
      _errorMessage = '';
    });

    _debounce = Timer(const Duration(milliseconds: 500), () async {
      final authProvider = context.read<AuthProvider>();
      final isAvailable = await authProvider.checkUsername(nickname);

      if (mounted) {
        setState(() {
          _isChecking = false;
          _isAvailable = isAvailable;
          if (!isAvailable) {
            _errorMessage = 'Este apelido já está em uso';
          }
        });
      }
    });
  }

  Future<void> _handleConfirm() async {
    final nickname = _nicknameController.text.trim();
    if (_isAvailable != true || nickname.isEmpty) return;

    final authProvider = context.read<AuthProvider>();
    final success = await authProvider.updateUsername(nickname);

    if (!mounted) return;
    if (success) {
      final prefs = await SharedPreferences.getInstance();
      final hasSeenTutorial = prefs.getBool('has_seen_tutorial') ?? false;
      if (!mounted) return;

      AppSnackBar.showSuccess(context, 'Bem-vindo, $nickname!');
      if (!hasSeenTutorial) {
        Navigator.pushReplacementNamed(context, '/onboarding');
      } else {
        Navigator.pushReplacementNamed(context, '/menu');
      }
    } else {
      AppSnackBar.showError(
          context, authProvider.error ?? 'Erro ao atualizar apelido.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final authProvider = context.watch<AuthProvider>();

    return NeoScaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(
                    child: NeoIconTile(
                      icon: Icons.face_rounded,
                      backgroundColor: AppColors.accentGold,
                      size: 72,
                      iconSize: 38,
                      borderRadius: 20,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Escolha seu Apelido',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      color: nb.ink,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Esse será o seu nome público no ranking global e nas salas de duelo.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: nb.mutedInk,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 28),
                  NeoCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'APELIDO PÚBLICO',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.7,
                            color: nb.mutedInk,
                          ),
                        ),
                        const SizedBox(height: 8),
                        NeoInputField(
                          controller: _nicknameController,
                          hintText: 'Ex: GumballPro',
                          prefixIcon: Icons.alternate_email_rounded,
                          suffixIcon: _buildSuffixIcon(nb),
                        ),
                        if (_errorMessage.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            _errorMessage,
                            style: const TextStyle(
                              color: AppColors.accentCoral,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ] else if (_isAvailable == true) ...[
                          const SizedBox(height: 8),
                          const Text(
                            'Apelido disponível!',
                            style: TextStyle(
                              color: AppColors.accentMint,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                        const SizedBox(height: 18),
                        NeoButton(
                          fullWidth: true,
                          height: 52,
                          variant: NeoButtonVariant.mint,
                          label: 'ENTRAR NA ARENA →',
                          isLoading: authProvider.isLoading,
                          onPressed:
                              (_isAvailable == true && !authProvider.isLoading)
                                  ? _handleConfirm
                                  : null,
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

  Widget? _buildSuffixIcon(NeoBrutalTheme nb) {
    if (_isChecking) {
      return const Padding(
        padding: EdgeInsets.all(14),
        child: SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(
            strokeWidth: 2.2,
            color: AppColors.accentPink,
          ),
        ),
      );
    }
    if (_isAvailable == true) {
      return const Icon(Icons.check_circle_rounded, color: AppColors.accentMint);
    }
    if (_isAvailable == false) {
      return const Icon(Icons.cancel_rounded, color: AppColors.accentCoral);
    }
    return null;
  }
}
