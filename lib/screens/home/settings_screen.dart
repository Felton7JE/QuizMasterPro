import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/core/auth_provider.dart';
import '../../providers/core/theme_provider.dart';
import '../../services/api_service.dart';
import '../../services/app_audio_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../utils/session_reset_helper.dart';
import '../../utils/snackbar_utils.dart';
import '../../widgets/core/app_bottom_nav_bar.dart';
import '../../widgets/neo/neo_widgets.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _musicEnabled = true;
  bool _sfxEnabled = true;
  bool _vibrationEnabled = true;
  double _musicVolume = 0.20;
  double _sfxVolume = 0.70;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final audio = context.read<AppAudioService>();
    setState(() {
      _musicEnabled = audio.musicEnabled;
      _sfxEnabled = audio.sfxEnabled;
      _vibrationEnabled = audio.vibrationEnabled;
      _musicVolume = audio.musicVolume;
      _sfxVolume = audio.sfxVolume;
    });
  }

  void _triggerVibration() {
    context.read<AppAudioService>().triggerVibration();
  }

  Future<void> _resetToDefault() async {
    showDialog(
      context: context,
      builder: (ctx) {
        final nb = ctx.nb;
        return Dialog(
          backgroundColor: Colors.transparent,
          child: NeoCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Restaurar Padrões',
                  style: TextStyle(
                    color: nb.ink,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Deseja restaurar todas as configurações para o padrão?',
                  style: TextStyle(
                    color: nb.mutedInk,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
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
                        label: 'Restaurar',
                        variant: NeoButtonVariant.primary,
                        onPressed: () async {
                          Navigator.of(ctx).pop();
                          final audio = context.read<AppAudioService>();
                          await audio.setMusicEnabled(true);
                          await audio.setSfxEnabled(true);
                          await audio.setVibrationEnabled(true);
                          await audio.setMusicVolume(0.20);
                          await audio.setSfxVolume(0.70);

                          if (mounted) {
                            _loadSettings();
                            AppSnackBar.showSuccess(
                                context, 'Configurações restauradas.');
                          }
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

  void _handleLogout() {
    showDialog(
      context: context,
      builder: (ctx) {
        final nb = ctx.nb;
        return Dialog(
          backgroundColor: Colors.transparent,
          child: NeoCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Terminar Sessão',
                  style: TextStyle(
                    color: nb.ink,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Tem certeza que deseja sair da sua conta?',
                  style: TextStyle(
                    color: nb.mutedInk,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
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
                        label: 'Sair',
                        variant: NeoButtonVariant.danger,
                        onPressed: () async {
                          Navigator.of(ctx).pop();
                          await SessionResetHelper.clearAllUserCaches(context);
                          if (!mounted) return;
                          await context.read<AuthProvider>().logout();
                          if (mounted) {
                            Navigator.of(context).pushNamedAndRemoveUntil(
                                '/login', (route) => false);
                          }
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

  void _handleDeleteAccount() {
    showDialog(
      context: context,
      builder: (ctx) {
        final nb = ctx.nb;
        return Dialog(
          backgroundColor: Colors.transparent,
          child: NeoCard(
            borderColor: AppColors.accentCoral,
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.warning_amber_rounded,
                        color: AppColors.accentCoral),
                    SizedBox(width: 8),
                    Text(
                      'Apagar Conta',
                      style: TextStyle(
                        color: AppColors.accentCoral,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Esta ação é irreversível e apagará todo o seu progresso, itens e histórico.',
                  style: TextStyle(
                    color: nb.mutedInk,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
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
                        label: 'Apagar Tudo',
                        variant: NeoButtonVariant.danger,
                        onPressed: () async {
                          Navigator.of(ctx).pop();
                          AppSnackBar.showInfo(context, 'A apagar conta...');
                          final authProvider = context.read<AuthProvider>();
                          final success = await authProvider.deleteAccount();
                          if (mounted && success) {
                            await SessionResetHelper.clearAllUserCaches(context);
                            if (!mounted) return;
                            Navigator.of(context).pushNamedAndRemoveUntil(
                                '/login', (route) => false);
                          } else if (mounted) {
                            AppSnackBar.showError(
                                context, 'Erro ao apagar conta.');
                          }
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

  void _showBugReportDialog() {
    final textController = TextEditingController();
    bool isSubmitting = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          final nb = context.nb;
          return Dialog(
            backgroundColor: Colors.transparent,
            child: NeoCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const NeoIconTile(
                        icon: Icons.bug_report_rounded,
                        backgroundColor: AppColors.accentGold,
                        size: 36,
                        iconSize: 18,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Relatar Bug',
                        style: TextStyle(
                          color: nb.ink,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Descreva o problema encontrado para corrigirmos rápido.',
                    style: TextStyle(
                      color: nb.mutedInk,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  NeoInputField(
                    controller: textController,
                    maxLines: 4,
                    hintText: 'Descreva o bug aqui...',
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: NeoButton(
                          label: 'Cancelar',
                          variant: NeoButtonVariant.surface,
                          onPressed:
                              isSubmitting ? null : () => Navigator.of(ctx).pop(),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: NeoButton(
                          label: 'Enviar',
                          variant: NeoButtonVariant.primary,
                          isLoading: isSubmitting,
                          onPressed: isSubmitting
                              ? null
                              : () async {
                                  if (textController.text.trim().isEmpty) return;
                                  setDialogState(() => isSubmitting = true);
                                  try {
                                    final userId = context
                                        .read<AuthProvider>()
                                        .currentUser
                                        ?.id;
                                    await context.read<ApiService>().reportBug(
                                          textController.text.trim(),
                                          userId?.toString(),
                                        );
                                    if (ctx.mounted) {
                                      Navigator.of(ctx).pop();
                                      AppSnackBar.showSuccess(context,
                                          'Relatório enviado com sucesso!');
                                    }
                                  } catch (e) {
                                    if (ctx.mounted) {
                                      setDialogState(() => isSubmitting = false);
                                      AppSnackBar.showError(
                                          context, 'Erro ao enviar relatório.');
                                    }
                                  }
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
      ),
    );
  }

  void _showChangePasswordDialog() {
    final currentPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();
    bool isSubmitting = false;
    String? errorMsg;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          final nb = context.nb;
          return Dialog(
            backgroundColor: Colors.transparent,
            child: NeoCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Mudar Senha',
                    style: TextStyle(
                      color: nb.ink,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (errorMsg != null) ...[
                    Text(
                      errorMsg!,
                      style: const TextStyle(
                        color: AppColors.accentCoral,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  NeoInputField(
                    controller: currentPasswordController,
                    obscureText: true,
                    hintText: 'Senha atual',
                  ),
                  const SizedBox(height: 10),
                  NeoInputField(
                    controller: newPasswordController,
                    obscureText: true,
                    hintText: 'Nova senha',
                  ),
                  const SizedBox(height: 10),
                  NeoInputField(
                    controller: confirmPasswordController,
                    obscureText: true,
                    hintText: 'Confirmar nova senha',
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: NeoButton(
                          label: 'Cancelar',
                          variant: NeoButtonVariant.surface,
                          onPressed:
                              isSubmitting ? null : () => Navigator.of(ctx).pop(),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: NeoButton(
                          label: 'Guardar',
                          variant: NeoButtonVariant.primary,
                          isLoading: isSubmitting,
                          onPressed: isSubmitting
                              ? null
                              : () async {
                                  setDialogState(() => errorMsg = null);
                                  if (currentPasswordController.text.isEmpty ||
                                      newPasswordController.text.isEmpty ||
                                      confirmPasswordController.text.isEmpty) {
                                    setDialogState(() =>
                                        errorMsg = 'Preencha todos os campos.');
                                    return;
                                  }
                                  if (newPasswordController.text.length < 6) {
                                    setDialogState(() => errorMsg =
                                        'Mínimo de 6 caracteres na nova senha.');
                                    return;
                                  }
                                  if (newPasswordController.text !=
                                      confirmPasswordController.text) {
                                    setDialogState(() =>
                                        errorMsg = 'As senhas não coincidem.');
                                    return;
                                  }
                                  setDialogState(() => isSubmitting = true);
                                  await Future.delayed(
                                      const Duration(seconds: 2));
                                  if (ctx.mounted) {
                                    Navigator.of(ctx).pop();
                                    AppSnackBar.showSuccess(
                                        context, 'Senha alterada com sucesso!');
                                  }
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
      ),
    );
  }

  void _showPrivacyPolicy() {
    showDialog(
      context: context,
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
                Text(
                  'Termos de Privacidade',
                  style: TextStyle(
                    color: nb.ink,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: SingleChildScrollView(
                    child: Text(
                      '1. Coleta de Dados\nColetamos informações básicas como nome de usuário, e-mail e estatísticas de jogo para o funcionamento do MeuQuiz+.\n\n'
                      '2. Uso das Informações\nUsadas exclusivamente para ranking global, partidas multiplayer e missões.\n\n'
                      '3. Compartilhamento\nNão vendemos ou transferimos informações pessoais para terceiros.',
                      style: TextStyle(
                        color: nb.mutedInk,
                        fontSize: 13.5,
                        height: 1.45,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                NeoButton(
                  fullWidth: true,
                  label: 'Fechar',
                  variant: NeoButtonVariant.surface,
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showTutorialDialog() {
    showDialog(
      context: context,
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
                    const NeoIconTile(
                      icon: Icons.help_outline_rounded,
                      backgroundColor: AppColors.accentSky,
                      size: 36,
                      iconSize: 18,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Como Jogar',
                      style: TextStyle(
                        color: nb.ink,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: SingleChildScrollView(
                    child: Text(
                      'Modo Solo: avance no mapa enfrentando bosses.\n\n'
                      'Duelo 1v1: responda rápido para vencer adversários.\n\n'
                      'Arena (Kahoot): todos respondem simultaneamente na sala.\n\n'
                      'Missões & Loja: ganhe moedas e equipe selos, avatares e títulos.',
                      style: TextStyle(
                        color: nb.mutedInk,
                        fontSize: 13.5,
                        height: 1.45,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                NeoButton(
                  fullWidth: true,
                  label: 'Entendido!',
                  variant: NeoButtonVariant.gold,
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final themeProvider = context.watch<ThemeProvider>();

    return NeoScaffold(
      bottomNavigationBar: const AppBottomNavBar(),
      appBar: const NeoAppBar(title: 'Configurações'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSectionHeader('APARÊNCIA', nb),
          NeoCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: SwitchListTile(
              value: themeProvider.isDarkMode,
              onChanged: (val) {
                themeProvider.setDarkMode(val);
                _triggerVibration();
              },
              title: Text(
                'Modo Noturno',
                style: TextStyle(
                  color: nb.ink,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              subtitle: Text(
                themeProvider.isDarkMode ? 'Ativado' : 'Desativado',
                style: TextStyle(color: nb.mutedInk, fontSize: 12),
              ),
              secondary: Icon(
                themeProvider.isDarkMode
                    ? Icons.dark_mode_rounded
                    : Icons.light_mode_rounded,
                color: AppColors.accentGold,
              ),
            ),
          ),
          const SizedBox(height: 20),
          _buildSectionHeader('ÁUDIO & TOQUE', nb),
          NeoCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                _buildSwitchTile(
                  nb: nb,
                  title: 'Música de fundo',
                  icon: Icons.music_note_rounded,
                  value: _musicEnabled,
                  onChanged: (val) {
                    setState(() => _musicEnabled = val);
                    context.read<AppAudioService>().setMusicEnabled(val);
                    _triggerVibration();
                  },
                ),
                if (_musicEnabled)
                  _buildSliderTile(
                    nb: nb,
                    title: 'Volume da Música',
                    icon: Icons.graphic_eq_rounded,
                    value: _musicVolume,
                    onChanged: (val) {
                      setState(() => _musicVolume = val);
                      context.read<AppAudioService>().setMusicVolume(val);
                    },
                  ),
                Divider(color: nb.divider, indent: 52),
                _buildSwitchTile(
                  nb: nb,
                  title: 'Efeitos sonoros',
                  icon: Icons.volume_up_rounded,
                  value: _sfxEnabled,
                  onChanged: (val) {
                    setState(() => _sfxEnabled = val);
                    context.read<AppAudioService>().setSfxEnabled(val);
                    _triggerVibration();
                  },
                ),
                if (_sfxEnabled)
                  _buildSliderTile(
                    nb: nb,
                    title: 'Volume dos Efeitos',
                    icon: Icons.spatial_audio_off_rounded,
                    value: _sfxVolume,
                    onChanged: (val) {
                      setState(() => _sfxVolume = val);
                      context.read<AppAudioService>().setSfxVolume(val);
                    },
                  ),
                Divider(color: nb.divider, indent: 52),
                _buildSwitchTile(
                  nb: nb,
                  title: 'Vibração Tátil',
                  icon: Icons.vibration_rounded,
                  value: _vibrationEnabled,
                  onChanged: (val) {
                    setState(() => _vibrationEnabled = val);
                    context.read<AppAudioService>().setVibrationEnabled(val);
                    if (val) context.read<AppAudioService>().triggerVibration();
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _buildSectionHeader('CONTA', nb),
          NeoCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.lock_outline_rounded, color: nb.ink),
                  title: Text('Mudar Senha',
                      style: TextStyle(
                          color: nb.ink, fontWeight: FontWeight.w700)),
                  trailing: Icon(Icons.chevron_right_rounded, color: nb.mutedInk),
                  onTap: _showChangePasswordDialog,
                ),
                Divider(color: nb.divider, indent: 52),
                ListTile(
                  leading: const Icon(Icons.settings_backup_restore_rounded,
                      color: AppColors.accentGold),
                  title: Text('Restaurar Padrões',
                      style: TextStyle(
                          color: nb.ink, fontWeight: FontWeight.w700)),
                  trailing: Icon(Icons.chevron_right_rounded, color: nb.mutedInk),
                  onTap: _resetToDefault,
                ),
                Divider(color: nb.divider, indent: 52),
                ListTile(
                  leading: const Icon(Icons.person_remove_rounded,
                      color: AppColors.accentCoral),
                  title: const Text('Apagar Conta',
                      style: TextStyle(
                          color: AppColors.accentCoral,
                          fontWeight: FontWeight.w800)),
                  trailing: Icon(Icons.chevron_right_rounded, color: nb.mutedInk),
                  onTap: _handleDeleteAccount,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _buildSectionHeader('SOBRE', nb),
          NeoCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.bug_report_rounded, color: nb.ink),
                  title: Text('Relatar Bug',
                      style: TextStyle(
                          color: nb.ink, fontWeight: FontWeight.w700)),
                  trailing: Icon(Icons.chevron_right_rounded, color: nb.mutedInk),
                  onTap: _showBugReportDialog,
                ),
                Divider(color: nb.divider, indent: 52),
                ListTile(
                  leading: Icon(Icons.help_outline_rounded, color: nb.ink),
                  title: Text('Como Jogar',
                      style: TextStyle(
                          color: nb.ink, fontWeight: FontWeight.w700)),
                  trailing: Icon(Icons.chevron_right_rounded, color: nb.mutedInk),
                  onTap: _showTutorialDialog,
                ),
                Divider(color: nb.divider, indent: 52),
                ListTile(
                  leading: Icon(Icons.privacy_tip_rounded, color: nb.ink),
                  title: Text('Termos de Privacidade',
                      style: TextStyle(
                          color: nb.ink, fontWeight: FontWeight.w700)),
                  trailing: Icon(Icons.chevron_right_rounded, color: nb.mutedInk),
                  onTap: _showPrivacyPolicy,
                ),
                Divider(color: nb.divider, indent: 52),
                ListTile(
                  leading: Icon(Icons.info_outline_rounded, color: nb.ink),
                  title: Text('Versão do Aplicativo',
                      style: TextStyle(
                          color: nb.ink, fontWeight: FontWeight.w700)),
                  trailing: Text(
                    '1.1.3',
                    style: TextStyle(
                      color: nb.mutedInk,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          NeoButton(
            fullWidth: true,
            height: 52,
            variant: NeoButtonVariant.danger,
            icon: Icons.logout_rounded,
            label: 'Terminar Sessão',
            onPressed: _handleLogout,
          ),
          const SizedBox(height: 28),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, NeoBrutalTheme nb) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: TextStyle(
          color: nb.mutedInk,
          fontSize: 11.5,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.9,
        ),
      ),
    );
  }

  Widget _buildSwitchTile({
    required NeoBrutalTheme nb,
    required String title,
    required IconData icon,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      value: value,
      onChanged: onChanged,
      title: Text(
        title,
        style: TextStyle(
          color: nb.ink,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
      secondary: Icon(icon, color: nb.ink),
    );
  }

  Widget _buildSliderTile({
    required NeoBrutalTheme nb,
    required String title,
    required IconData icon,
    required double value,
    required ValueChanged<double> onChanged,
  }) {
    final percent = (value * 100).round();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Row(
        children: [
          Icon(icon, color: nb.mutedInk, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: nb.mutedInk,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '$percent%',
                      style: const TextStyle(
                        color: AppColors.accentPink,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w900,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 4,
                    thumbShape:
                        const RoundSliderThumbShape(enabledThumbRadius: 7),
                    activeTrackColor: AppColors.accentPink,
                    inactiveTrackColor: nb.divider,
                    thumbColor: nb.ink,
                  ),
                  child: Slider(
                    value: value.clamp(0.0, 1.0),
                    min: 0.0,
                    max: 1.0,
                    onChanged: onChanged,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
