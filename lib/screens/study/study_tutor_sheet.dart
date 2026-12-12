import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/core/auth_provider.dart';
import '../../services/study_quiz_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../widgets/core/app_bottom_nav_bar.dart';
import '../../widgets/neo/neo_widgets.dart';

class StudyTutorSheet {
  static Future<void> show(
    BuildContext context, {
    required String topic,
    required String contextText,
    String? initialPrompt,
  }) {
    final nb = context.nb;
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final maxHeight = MediaQuery.of(ctx).size.height * 0.85;
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            height: maxHeight,
            decoration: BoxDecoration(
              color: nb.surface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              border: Border.all(color: nb.border, width: 2.2),
            ),
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: nb.divider,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 14, 8),
                  child: Row(
                    children: [
                      const NeoIconTile(
                        icon: Icons.psychology_rounded,
                        backgroundColor: AppColors.accentSky,
                        iconColor: AppColors.onBrightInk,
                        size: 38,
                        iconSize: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Tutor Guiado IA',
                              style: TextStyle(
                                color: nb.ink,
                                fontSize: 16.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              topic,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: nb.mutedInk,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      NeoIconTile(
                        icon: Icons.close_rounded,
                        semanticLabel: 'Fechar',
                        backgroundColor: nb.surfaceAlt,
                        iconColor: nb.ink,
                        size: 34,
                        iconSize: 18,
                        onTap: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: nb.divider),
                Expanded(
                  child: StudyTutorPanel(
                    topic: topic,
                    contextText: contextText,
                    initialPrompt: initialPrompt,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class StudyTutorScreen extends StatelessWidget {
  final String topic;
  final String contextText;
  final String? initialPrompt;

  const StudyTutorScreen({
    super.key,
    required this.topic,
    this.contextText = '',
    this.initialPrompt,
  });

  @override
  Widget build(BuildContext context) {
    return NeoScaffold(
      bottomNavigationBar: const AppBottomNavBar(),
      appBar: const NeoAppBar(title: 'Tutor Guiado IA'),
      body: SafeArea(
        child: StudyTutorPanel(
          topic: topic,
          contextText: contextText,
          initialPrompt: initialPrompt,
        ),
      ),
    );
  }
}

class StudyTutorPanel extends StatefulWidget {
  final String topic;
  final String contextText;
  final String? initialPrompt;

  const StudyTutorPanel({
    super.key,
    required this.topic,
    required this.contextText,
    this.initialPrompt,
  });

  @override
  State<StudyTutorPanel> createState() => _StudyTutorPanelState();
}

class _StudyTutorPanelState extends State<StudyTutorPanel> {
  static const List<Map<String, String>> _modes = [
    {'id': 'SOCRATIC', 'label': 'Socrático'},
    {'id': 'EXPLAIN_SIMPLE', 'label': 'Mais Simples'},
    {'id': 'EXAMPLE', 'label': 'Exemplos'},
    {'id': 'QUIZ_ME', 'label': 'Desafio'},
  ];

  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<TutorChatMessage> _messages = [];
  List<String> _suggestions = [
    'Explica de forma mais simples',
    'Dá um exemplo prático',
    'Faz-me uma pergunta-teste',
  ];
  String _selectedMode = 'SOCRATIC';
  bool _isSending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialPrompt?.trim();
    if (initial != null && initial.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _sendMessage(initial);
      });
    } else {
      _messages.add(
        TutorChatMessage(
          role: 'assistant',
          content:
              'Olá! Estou aqui para te guiar em "${widget.topic}". O que queres compreender melhor passo a passo?',
        ),
      );
    }
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  String? _tryReadUserId(BuildContext context) {
    try {
      return context.read<AuthProvider>().currentUser?.id;
    } on ProviderNotFoundException {
      return null;
    }
  }

  Future<void> _sendMessage(String text, {String? overrideMode}) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _isSending) return;

    final service = context.read<StudyQuizService>();
    final userId = _tryReadUserId(context);
    final modeToUse = overrideMode ?? _selectedMode;
    final historySnapshot = List<TutorChatMessage>.from(_messages);

    _inputController.clear();
    setState(() {
      _messages.add(TutorChatMessage(role: 'user', content: trimmed));
      _isSending = true;
      _error = null;
    });
    _scrollToBottom();

    try {
      final reply = await service.askTutor(
        topic: widget.topic,
        contextText: widget.contextText,
        userMessage: trimmed,
        mode: modeToUse,
        history: historySnapshot,
        userId: userId,
      );
      if (!mounted) return;
      setState(() {
        _messages.add(TutorChatMessage(role: 'assistant', content: reply.reply));
        if (reply.followUpPrompts.isNotEmpty) {
          _suggestions = reply.followUpPrompts;
        }
        _isSending = false;
      });
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSending = false;
        _error = e.toString().replaceAll('Exception: ', '');
      });
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    return Column(
      children: [
        // Seletor de modo pedagógico (LearnLM)
        SizedBox(
          height: 50,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            scrollDirection: Axis.horizontal,
            itemCount: _modes.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final m = _modes[index];
              final isSel = _selectedMode == m['id'];
              return NeoPill(
                label: m['label']!,
                backgroundColor: isSel ? AppColors.accentPink : nb.surfaceAlt,
                textColor: isSel ? Colors.white : nb.ink,
                onTap: () => setState(() => _selectedMode = m['id']!),
              );
            },
          ),
        ),

        // Mensagens da conversa
        Expanded(
          child: ListView.separated(
            controller: _scrollController,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            itemCount: _messages.length + (_isSending ? 1 : 0),
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              if (_isSending && index == _messages.length) {
                return Align(
                  alignment: Alignment.centerLeft,
                  child: NeoCard(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    backgroundColor: nb.pillBlue,
                    borderColor: AppColors.accentSky,
                    child: Text(
                      'Tutor IA a pensar...',
                      style: TextStyle(
                        color: nb.ink,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                );
              }

              final msg = _messages[index];
              final isUser = msg.role == 'user';
              return Align(
                alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: NeoCard(
                    padding: const EdgeInsets.all(13),
                    backgroundColor: isUser ? nb.pillGold : nb.pillBlue,
                    borderColor: isUser ? AppColors.accentGold : AppColors.accentSky,
                    child: Text(
                      msg.content,
                      style: TextStyle(
                        color: nb.ink,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        height: 1.42,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),

        if (_error != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Text(
              _error!,
              style: const TextStyle(
                color: AppColors.error,
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),

        // Sugestões rápidas de aprofundamento
        if (_suggestions.isNotEmpty && !_isSending)
          SizedBox(
            height: 44,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              scrollDirection: Axis.horizontal,
              itemCount: _suggestions.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final suggestion = _suggestions[index];
                return NeoPill(
                  label: suggestion,
                  backgroundColor: nb.surfaceAlt,
                  textColor: nb.ink,
                  fontSize: 11.5,
                  onTap: () => _sendMessage(suggestion),
                );
              },
            ),
          ),

        // Campo de pergunta
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _inputController,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (val) => _sendMessage(val),
                  style: TextStyle(
                    color: nb.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Pergunta ou tenta explicar o conceito...',
                    hintStyle: TextStyle(color: nb.mutedInk, fontSize: 13),
                    filled: true,
                    fillColor: nb.surfaceAlt,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: nb.border, width: 1.8),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: nb.border, width: 1.8),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.accentPink, width: 2),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              NeoIconTile(
                icon: Icons.send_rounded,
                semanticLabel:
                    _isSending ? 'A enviar mensagem' : 'Enviar mensagem',
                backgroundColor: AppColors.accentPink,
                iconColor: Colors.white,
                size: 46,
                iconSize: 20,
                onTap: _isSending ? null : () => _sendMessage(_inputController.text),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
