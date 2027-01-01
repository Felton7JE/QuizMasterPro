import 'dart:async';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import '../../widgets/core/app_bottom_nav_bar.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:quizmaster_pro/widgets/core/loading_logo.dart';
import '../../models/room_model.dart';
import '../../models/study_quiz_model.dart';
import '../../models/user_model.dart';
import '../../providers/core/auth_provider.dart';
import '../../providers/game/category_provider.dart';
import '../../providers/game/room_provider.dart';
import '../../providers/study/study_quiz_provider.dart';
import '../../services/ad_service.dart';
import '../../services/study_quiz_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../utils/format_utils.dart';
import '../../utils/snackbar_utils.dart';
import '../../widgets/economy/crystal_balance_chip.dart';
import '../../widgets/economy/energy_recharge_modal.dart';
import '../../widgets/neo/neo_widgets.dart';
import '../economy/store_screen.dart';
import './study_doubts_screen.dart';
import './study_flashcards_screen.dart';
import './study_guide_screen.dart';
import './study_pdf_screen.dart';
import './study_plans_list_screen.dart';
import './study_quiz_game_screen.dart';
import './study_tutor_sheet.dart';

class StudyModeScreen extends StatefulWidget {
  const StudyModeScreen({super.key});

  @override
  State<StudyModeScreen> createState() => _StudyModeScreenState();
}

class _StudyModeScreenState extends State<StudyModeScreen>
    with SingleTickerProviderStateMixin {
  static const int _maxTextChars = 15000;
  static const int _maxPdfBytes = 25 * 1024 * 1024;

  late TabController _tabController;
  Timer? _cooldownTicker;

  List<StudyManualItem> _myManuals = [];
  final Map<String, Uint8List> _manualBytesCache = {};
  Uint8List? _selectedPdfBytes;
  String? _selectedPdfName;

  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _contentController = TextEditingController();
  final TextEditingController _topicController = TextEditingController();
  final TextEditingController _shareCodeController = TextEditingController();

  int _selectedQuestionCount = 10;
  String _selectedDifficulty = 'MÉDIO';

  static const List<Map<String, String>> studyPresets = [
    {
      'name': '🧬 Biologia & Genética',
      'topic': 'Biologia',
      'title': 'Revisão: Genética, Meiose e DNA',
      'sample':
          'A molécula de DNA contém as instruções genéticas usadas no desenvolvimento e funcionamento de todos os organismos vivos. A transcrição é o processo pelo qual a informação de uma fita de DNA é copiada para uma nova molécula de RNA mensageiro. Os ribossomos realizam a tradução do código genético em cadeias de polipeptídeos formando proteínas essenciais. As mutações genéticas podem ser benéficas, neutras ou deletérias dependendo do contexto ambiental.',
    },
    {
      'name': '🏛️ História & Geopolítica',
      'topic': 'História',
      'title': 'Exame: Revolução Industrial & Guerras',
      'sample':
          'A Revolução Industrial teve início na Grã-Bretanha no século XVIII, impulsionada pela invenção da máquina a vapor. Este período provocou uma transição massiva do trabalho artesanal para a produção mecanizada em fábricas, provocando intenso êxodo rural e rápido crescimento urbano. Mais tarde, as tensões imperialistas e alianças culminaram na Primeira Guerra Mundial em 1914.',
    },
    {
      'name': '📐 Matemática & Cálculo',
      'topic': 'Matemática',
      'title': 'Preparatório: Funções, Limites e Derivadas',
      'sample':
          'A derivada de uma função representa a taxa de variação instantânea em relação a uma variável independente. Geometricamente, a derivada corresponde ao declive da reta tangente à curva num determinado ponto. O Teorema Fundamental do Cálculo conecta a derivação com a integração definida, mostrando que são operações inversas essenciais.',
    },
    {
      'name': '💻 Programação & Tecnologia',
      'topic': 'Tecnologia',
      'title': 'Teste: Estruturas de Dados & Algoritmos',
      'sample':
          'A complexidade de tempo de um algoritmo é expressa na notação Big O para medir o desempenho à medida que a entrada cresce. Uma tabela hash oferece tempo de busca médio O(1), enquanto uma busca binária em vetor ordenado requer tempo O(log n). Árvores binárias balanceadas mantêm a altura logarítmica para inserções eficientes.',
    },
    {
      'name': '⚖️ Direito & Legislação',
      'topic': 'Direito',
      'title': 'Concurso: Princípios Constitucionais',
      'sample':
          'A Constituição Federal consagra os direitos e garantias fundamentais como cláusulas pétreas que não podem ser abolidas por emendas. O princípio da legalidade estabelece que ninguém será obrigado a fazer ou deixar de fazer algo senão em virtude de lei. O devido processo legal e o contraditório asseguram julgamentos justos.',
    },
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadSavedManuals();
    _cooldownTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        final auth = context.read<AuthProvider>();
        final study = context.read<StudyQuizProvider>();
        if (study.isCooldownActive(auth.currentUser)) {
          setState(() {});
        }
      }
    });
  }

  Future<void> _loadSavedManuals() async {
    final service = context.read<StudyQuizService>();
    final saved = await service.getSavedManuals();
    if (mounted) {
      setState(() => _myManuals = saved);
    }
  }

  @override
  void dispose() {
    _cooldownTicker?.cancel();
    _tabController.dispose();
    _titleController.dispose();
    _contentController.dispose();
    _topicController.dispose();
    _shareCodeController.dispose();
    super.dispose();
  }

  void _applyPreset(Map<String, String> preset) {
    setState(() {
      _titleController.text = preset['title']!;
      _contentController.text = preset['sample']!;
      _topicController.text = preset['topic']!;
    });
  }

  Future<Uint8List?> _readPlatformFileBytes(PlatformFile file) async {
    if (file.bytes != null && file.bytes!.isNotEmpty) {
      return file.bytes;
    }
    if (!kIsWeb && file.path != null) {
      final ioFile = File(file.path!);
      if (await ioFile.exists()) {
        return ioFile.readAsBytes();
      }
    }
    return null;
  }

  Future<void> _pickManualFile() async {
    final service = context.read<StudyQuizService>();
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        allowMultiple: true,
        withData: kIsWeb,
      );

      if (result != null && result.files.isNotEmpty) {
        for (final file in result.files) {
          final id = 'manual_${DateTime.now().millisecondsSinceEpoch}_${file.name.hashCode}';
          final item = StudyManualItem(
            id: id,
            name: file.name,
            path: file.path,
            sizeBytes: file.size,
            addedAt: DateTime.now(),
          );
          if (file.bytes != null) {
            _manualBytesCache[id] = file.bytes!;
          }
          await service.saveManual(item);
        }
        await _loadSavedManuals();

        if (mounted) {
          AppSnackBar.showSuccess(
            context,
            '${result.files.length} manuais adicionados!',
          );
        }
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(context, 'Erro ao carregar PDF: $e');
      }
    }
  }

  Future<void> _removeManual(int index) async {
    final manual = _myManuals[index];
    final service = context.read<StudyQuizService>();
    _manualBytesCache.remove(manual.id);
    await service.deleteManual(manual.id);
    await _loadSavedManuals();
  }

  Future<void> _pickPdfForCreation() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;

      final file = result.files.first;
      final bytes = await _readPlatformFileBytes(file);
      if (bytes == null || bytes.isEmpty) {
        if (mounted) {
          AppSnackBar.showError(context, 'Não foi possível ler o arquivo PDF selecionado.');
        }
        return;
      }

      if (bytes.length > _maxPdfBytes) {
        if (mounted) {
          AppSnackBar.showWarning(
            context,
            'O PDF excede o limite de 25 MB do servidor.',
          );
        }
        return;
      }

      if (mounted) {
        setState(() {
          _selectedPdfBytes = bytes;
          _selectedPdfName = file.name;
          if (_topicController.text.trim().isEmpty) {
            _topicController.text = file.name.replaceAll(RegExp(r'\.pdf$', caseSensitive: false), '');
          }
        });
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(context, 'Erro ao anexar PDF: $e');
      }
    }
  }

  Future<void> _generateQuizFromManual(StudyManualItem manual) async {
    final auth = context.read<AuthProvider>();
    final study = context.read<StudyQuizProvider>();
    final user = auth.currentUser;
    final hasFreeTicket = user != null &&
        user.freeAiQuizTickets > 0 &&
        user.dailyAiAdQuizzesUsed < user.dailyAiAdQuizzesLimit;

    if (user != null &&
        !user.isVip &&
        !hasFreeTicket &&
        user.crystals < StudyQuizProvider.generationCostCrystals) {
      _showNotEnoughCrystalsDialog();
      return;
    }

    Uint8List? bytes = _manualBytesCache[manual.id];
    if (bytes == null && !kIsWeb && manual.path != null) {
      final ioFile = File(manual.path!);
      if (await ioFile.exists()) {
        bytes = await ioFile.readAsBytes();
      }
    }

    if (bytes == null || bytes.isEmpty) {
      if (mounted) {
        AppSnackBar.showError(
          context,
          'PDF indisponível localmente. Selecione o arquivo novamente na aba Manuais.',
        );
      }
      return;
    }

    if (bytes.length > _maxPdfBytes) {
      if (mounted) {
        AppSnackBar.showWarning(context, 'O PDF ultrapassa o limite de 25 MB.');
      }
      return;
    }

    final cleanName = manual.name.replaceAll(RegExp(r'\.pdf$', caseSensitive: false), '');
    final quiz = await study.generateQuizFromPdf(
      fileBytes: bytes,
      fileName: manual.name,
      title: 'Estudo: $cleanName',
      questionCount: _selectedQuestionCount,
      difficulty: _selectedDifficulty,
      topic: cleanName,
      authProvider: auth,
    );

    if (!mounted) return;
    if (quiz != null) {
      AppSnackBar.showSuccess(
        context,
        'Quiz "${quiz.title}" gerado com ${quiz.questionCount} perguntas!',
      );
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => StudyGuideScreen(quiz: quiz)),
      );
    } else if (study.error != null) {
      AppSnackBar.showError(context, study.error!);
    }
  }

  Future<void> _handleGenerate() async {
    final auth = context.read<AuthProvider>();
    final study = context.read<StudyQuizProvider>();

    final user = auth.currentUser;
    final hasFreeTicket = user != null &&
        user.freeAiQuizTickets > 0 &&
        user.dailyAiAdQuizzesUsed < user.dailyAiAdQuizzesLimit;

    if (user != null &&
        !user.isVip &&
        !hasFreeTicket &&
        user.crystals < StudyQuizProvider.generationCostCrystals) {
      _showNotEnoughCrystalsDialog();
      return;
    }

    final title = _titleController.text.trim();
    final topic = _topicController.text.trim();
    final content = _contentController.text.trim();

    if (_selectedPdfBytes != null && _selectedPdfName != null) {
      final cleanPdfTopic = topic.isNotEmpty
          ? topic
          : _selectedPdfName!.replaceAll(RegExp(r'\.pdf$', caseSensitive: false), '');
      final generatedQuiz = await study.generateQuizFromPdf(
        fileBytes: _selectedPdfBytes!,
        fileName: _selectedPdfName!,
        title: title.isEmpty ? 'Estudo: $cleanPdfTopic' : title,
        questionCount: _selectedQuestionCount,
        difficulty: _selectedDifficulty,
        topic: cleanPdfTopic,
        authProvider: auth,
      );

      if (generatedQuiz != null && mounted) {
        setState(() {
          _selectedPdfBytes = null;
          _selectedPdfName = null;
        });
        AppSnackBar.showSuccess(
          context,
          'PDF processado! "${generatedQuiz.title}" pronto com ${generatedQuiz.questionCount} perguntas.',
        );
        _tabController.animateTo(1);
      } else if (study.error != null && mounted) {
        AppSnackBar.showError(context, study.error!);
      }
      return;
    }

    if (content.isEmpty && topic.isEmpty) {
      AppSnackBar.showWarning(
        context,
        'Anexe um PDF, informe um tema ou cole suas anotações.',
      );
      return;
    }

    if (content.length > _maxTextChars) {
      AppSnackBar.showWarning(
        context,
        'Cole um texto menor (máx. $_maxTextChars caracteres). Para materiais grandes, anexe o PDF.',
      );
      return;
    }

    final generatedQuiz = await study.generateQuiz(
      title: title.isEmpty
          ? (topic.isNotEmpty ? 'Quiz: $topic' : 'Quiz de Estudo')
          : title,
      content: content,
      questionCount: _selectedQuestionCount,
      difficulty: _selectedDifficulty,
      topic: topic.isNotEmpty ? topic : 'Geral',
      authProvider: auth,
    );

    if (generatedQuiz != null && mounted) {
      AppSnackBar.showSuccess(
        context,
        'Quiz "${generatedQuiz.title}" gerado com ${generatedQuiz.questionCount} perguntas!',
      );
      _tabController.animateTo(1);
    } else if (study.error != null && mounted) {
      AppSnackBar.showError(context, study.error!);
    }
  }

  Future<void> _handleImportShared() async {
    final code = _shareCodeController.text.trim();
    if (code.isEmpty) {
      AppSnackBar.showWarning(
        context,
        'Digite o código do quiz (ex: STUDY-12345).',
      );
      return;
    }

    final study = context.read<StudyQuizProvider>();
    final quiz = await study.importSharedQuiz(code);

    if (quiz != null && mounted) {
      _shareCodeController.clear();
      AppSnackBar.showSuccess(
        context,
        'Quiz "${quiz.title}" importado com sucesso!',
      );
      _tabController.animateTo(1);
    } else if (study.error != null && mounted) {
      AppSnackBar.showError(context, study.error!);
    }
  }

  Future<void> _watchAdForAiQuizTicket() async {
    final auth = context.read<AuthProvider>();
    final adService = context.read<AdService>();
    final user = auth.currentUser;
    if (user == null) return;

    if (user.dailyAiAdQuizzesUsed + user.freeAiQuizTickets >=
        user.dailyAiAdQuizzesLimit) {
      AppSnackBar.showWarning(
        context,
        'Limite diário de ${user.dailyAiAdQuizzesLimit} quizzes IA por anúncio atingido hoje!',
      );
      return;
    }

    await adService.showRewardedAd(
      onUserEarnedReward: () async {
        final res = await auth.claimStudyAiAdReward();
        if (!mounted) return;
        final msg = res['message']?.toString() ?? 'Progresso atualizado!';
        if (res['success'] == true) {
          AppSnackBar.showSuccess(context, msg);
        } else {
          AppSnackBar.showError(context, msg);
        }
      },
      onError: (msg) {
        if (!mounted) return;
        AppSnackBar.showError(context, msg);
      },
    );
  }

  void _showNotEnoughCrystalsDialog() {
    final nb = context.nb;
    final user = context.read<AuthProvider>().currentUser;
    final progress = user?.aiAdProgress ?? 0;
    final requiredAds = user?.aiAdRequired ?? 2;
    final canWatchMore = user != null &&
        (user.dailyAiAdQuizzesUsed + user.freeAiQuizTickets) <
            user.dailyAiAdQuizzesLimit;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: nb.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: nb.border, width: 2.2),
        ),
        title: Row(
          children: [
            const NeoIconTile(
              icon: Icons.diamond_rounded,
              backgroundColor: AppColors.accentSky,
              iconColor: AppColors.onBrightInk,
              size: 36,
              iconSize: 19,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Cristais Insuficientes',
                style: TextStyle(
                  color: nb.ink,
                  fontSize: 17.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          canWatchMore
              ? 'Você precisa de 5 cristais para gerar com IA.\n\nTambém pode assistir a $requiredAds anúncios para ganhar 1 quiz grátis (progresso: $progress/$requiredAds • máx. 2 por dia).'
              : 'Você precisa de 5 cristais para gerar quizzes com IA.\nRecarregue ou ative o VIP na loja.',
          style: TextStyle(
            color: nb.mutedInk,
            fontWeight: FontWeight.w600,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Fechar',
              style: TextStyle(color: nb.mutedInk, fontWeight: FontWeight.w700),
            ),
          ),
          if (canWatchMore)
            NeoButton(
              label: 'Ver Anúncio ($progress/$requiredAds)',
              icon: Icons.play_circle_fill_rounded,
              variant: NeoButtonVariant.mint,
              height: 40,
              fontSize: 12.5,
              onPressed: () {
                Navigator.pop(ctx);
                _watchAdForAiQuizTicket();
              },
            ),
          NeoButton(
            label: 'Ir à Loja',
            variant: NeoButtonVariant.primary,
            height: 40,
            fontSize: 12.5,
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const StoreScreen()));
            },
          ),
        ],
      ),
    );
  }

  Future<void> _playQuiz(CustomStudyQuiz quiz) async {
    final auth = context.read<AuthProvider>();
    final study = context.read<StudyQuizProvider>();
    final user = auth.currentUser;

    if (user != null && user.energy < 10) {
      EnergyRechargeModal.show(context);
      return;
    }

    await study.consumeEnergy(auth);

    if (mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => StudyQuizGameScreen(quiz: quiz),
        ),
      );
    }
  }

  Widget _buildQuotaAndCooldownCard(
    BuildContext context,
    UserModel? user,
    StudyQuizProvider study,
  ) {
    final nb = context.nb;
    final isVip = user?.isVip ?? false;
    final maxQuizzes = study.getMaxDailyQuizzes(user);
    final usedQuizzes = study.getDailyQuizzesUsed(user);
    final isCooldown = study.isCooldownActive(user);
    final cooldownText = study.getFormattedCooldown(user);
    final hasReachedLimit = study.hasReachedDailyLimit(user);

    return NeoCard(
      padding: const EdgeInsets.all(16),
      backgroundColor: nb.surface,
      borderColor: isVip
          ? AppColors.accentGold
          : isCooldown
              ? AppColors.accentGold
              : nb.border,
      borderWidth: isVip ? 2.4 : 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    NeoPill(
                      label: isVip ? 'VIP Ilimitado' : 'Conta Padrão',
                      icon: isVip
                          ? Icons.workspace_premium_rounded
                          : Icons.star_rounded,
                      backgroundColor:
                          isVip ? AppColors.accentGold : nb.surfaceAlt,
                      textColor: isVip ? AppColors.onBrightInk : nb.ink,
                      iconColor: isVip ? AppColors.onBrightInk : nb.mutedInk,
                    ),
                    if (!isVip)
                      NeoPill(
                        label: 'Ser VIP',
                        backgroundColor: AppColors.accentGold,
                        textColor: AppColors.onBrightInk,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const StoreScreen()),
                        ),
                      ),
                  ],
                ),
                Text(
                  'Quizzes hoje: $usedQuizzes / $maxQuizzes',
                  style: TextStyle(
                    color: nb.ink,
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Container(
            height: 10,
            decoration: BoxDecoration(
              color: nb.surfaceAlt,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: nb.border, width: 1.4),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: maxQuizzes > 0
                    ? (usedQuizzes / maxQuizzes).clamp(0.0, 1.0)
                    : 0.0,
                minHeight: 10,
                backgroundColor: Colors.transparent,
                valueColor: AlwaysStoppedAnimation<Color>(
                  hasReachedLimit
                      ? AppColors.error
                      : (isVip ? AppColors.accentGold : AppColors.accentPink),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (hasReachedLimit)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.error, width: 1.5),
              ),
              child: const Row(
                children: [
                  Icon(Icons.block_rounded, color: AppColors.error, size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Limite de hoje atingido. Volte amanhã às 00:00!',
                      style: TextStyle(
                        color: AppColors.error,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else if (isCooldown)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: nb.pillGold,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.accentGold, width: 1.5),
              ),
              child: Row(
                children: [
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: LoadingLogo(size: 18),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Aguarde $cooldownText min para gerar o próximo quiz.',
                      style: TextStyle(
                        color: nb.ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Row(
              children: [
                const Icon(Icons.bolt_rounded,
                    color: AppColors.accentMint, size: 17),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    isVip
                        ? 'Pronto para gerar (grátis com VIP) • Espera: 3 min'
                        : 'Pronto para gerar (5 cristais) • Espera: 6 min',
                    style: TextStyle(
                      color: nb.mutedInk,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final studyProvider = context.watch<StudyQuizProvider>();

    return NeoScaffold(
      bottomNavigationBar: const AppBottomNavBar(),
      appBar: NeoAppBar(
        titleWidget: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const NeoIconTile(
              icon: Icons.auto_awesome_rounded,
              backgroundColor: AppColors.accentPink,
              iconColor: Colors.white,
              size: 32,
              iconSize: 18,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                'Modo Estudo',
                style: TextStyle(
                  fontSize: 17.5,
                  fontWeight: FontWeight.w900,
                  color: nb.ink,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          NeoIconTile(
            icon: Icons.bookmarks_rounded,
            semanticLabel: 'Minhas dúvidas guardadas',
            backgroundColor: AppColors.accentGold,
            iconColor: AppColors.onBrightInk,
            size: 36,
            iconSize: 18,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const StudyDoubtsScreen()),
              );
            },
          ),
          const SizedBox(width: 8),
          const CrystalBalanceChip(),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.accentPink,
          indicatorWeight: 3,
          labelColor: nb.ink,
          unselectedLabelColor: nb.mutedInk,
          labelStyle:
              const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5),
          unselectedLabelStyle:
              const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
          isScrollable: true,
          tabs: const [
            Tab(icon: Icon(Icons.psychology_rounded), text: 'Criar com IA'),
            Tab(icon: Icon(Icons.folder_special_rounded), text: 'Meus Quizzes'),
            Tab(icon: Icon(Icons.calendar_month_rounded), text: 'Planos'),
            Tab(icon: Icon(Icons.menu_book_rounded), text: 'Manuais'),
          ],
        ),
      ),
      body: Stack(
        children: [
          TabBarView(
            controller: _tabController,
            children: [
              _buildCreateTab(context),
              _buildMyQuizzesTab(context, studyProvider),
              const StudyPlansListScreen(),
              _buildMyManualsTab(context),
            ],
          ),
          if (studyProvider.isGenerating) _buildGeneratingOverlay(context),
        ],
      ),
    );
  }

  Widget _buildCreateTab(BuildContext context) {
    final nb = context.nb;
    final auth = context.watch<AuthProvider>();
    final study = context.watch<StudyQuizProvider>();
    final user = auth.currentUser;
    final isVip = user?.isVip ?? false;
    final isCooldown = study.isCooldownActive(user);
    final hasReachedLimit = study.hasReachedDailyLimit(user);

    final bool hasFreeTicket = user != null &&
        user.freeAiQuizTickets > 0 &&
        user.dailyAiAdQuizzesUsed < user.dailyAiAdQuizzesLimit;

    final String generateLabel = hasReachedLimit
        ? 'Limite de Hoje Atingido'
        : isCooldown
            ? 'Aguarde (${study.getFormattedCooldown(user)})'
            : isVip
                ? 'Gerar Quiz (Grátis VIP)'
                : hasFreeTicket
                    ? 'Gerar Quiz (Ticket Grátis)'
                    : 'Gerar Quiz (5 Cristais)';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildQuotaAndCooldownCard(context, user, study),
          const SizedBox(height: 14),
          NeoCard(
            padding: const EdgeInsets.all(16),
            backgroundColor: nb.pillBlue,
            child: Row(
              children: [
                const NeoIconTile(
                  icon: Icons.school_rounded,
                  backgroundColor: AppColors.accentSky,
                  iconColor: AppColors.onBrightInk,
                  size: 46,
                  iconSize: 24,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tutor IA',
                        style: TextStyle(
                          color: nb.ink,
                          fontWeight: FontWeight.w900,
                          fontSize: 14.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Tire dúvidas sobre o tema ou PDF no chat.',
                        style: TextStyle(
                          color: nb.mutedInk,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                NeoPill(
                  label: 'Abrir Chat',
                  icon: Icons.chat_bubble_outline_rounded,
                  backgroundColor: AppColors.accentSky,
                  textColor: AppColors.onBrightInk,
                  iconColor: AppColors.onBrightInk,
                  onTap: () {
                    final topic = _topicController.text.trim().isNotEmpty
                        ? _topicController.text.trim()
                        : 'Qualquer Matéria';
                    final notes = _contentController.text.trim();
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => StudyTutorScreen(
                          topic: topic,
                          contextText: notes,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _buildTextTopicSection(context),
          const SizedBox(height: 18),
          _buildQuizSettingsSection(context),
          const SizedBox(height: 22),
          NeoButton(
            label: generateLabel,
            icon: hasReachedLimit
                ? Icons.block_rounded
                : isCooldown
                    ? Icons.timer_rounded
                    : Icons.auto_awesome_rounded,
            variant: hasReachedLimit
                ? NeoButtonVariant.danger
                : isCooldown
                    ? NeoButtonVariant.gold
                    : NeoButtonVariant.primary,
            fullWidth: true,
            height: 54,
            onPressed: _handleGenerate,
          ),
          if (!isVip && user != null) ...[
            const SizedBox(height: 12),
            NeoButton(
              label: user.freeAiQuizTickets > 0
                  ? 'Usar Quiz Grátis (${user.dailyAiAdQuizzesUsed}/${user.dailyAiAdQuizzesLimit})'
                  : (user.dailyAiAdQuizzesUsed >= user.dailyAiAdQuizzesLimit)
                      ? 'Limite por anúncio atingido hoje (${user.dailyAiAdQuizzesUsed}/${user.dailyAiAdQuizzesLimit})'
                      : 'Ver anúncio (${user.aiAdProgress}/${user.aiAdRequired}) • Quiz grátis (${user.dailyAiAdQuizzesUsed}/${user.dailyAiAdQuizzesLimit})',
              icon: Icons.play_circle_fill_rounded,
              variant: NeoButtonVariant.mint,
              fullWidth: true,
              height: 46,
              fontSize: 12.5,
              onPressed: (user.dailyAiAdQuizzesUsed + user.freeAiQuizTickets >=
                      user.dailyAiAdQuizzesLimit)
                  ? null
                  : _watchAdForAiQuizTicket,
            ),
          ],
          const SizedBox(height: 28),
        ],
      ),
    );
  }

  Widget _buildTextTopicSection(BuildContext context) {
    final nb = context.nb;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        NeoCard(
          padding: EdgeInsets.zero,
          backgroundColor: nb.surface,
          child: Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
              childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              title: Text(
                'Exemplos rápidos',
                style: TextStyle(
                  color: nb.ink,
                  fontWeight: FontWeight.w800,
                  fontSize: 13.5,
                ),
              ),
              children: [
                SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: studyPresets.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final p = studyPresets[index];
                      return NeoPill(
                        label: p['name']!,
                        backgroundColor: nb.surfaceAlt,
                        textColor: nb.ink,
                        onTap: () => _applyPreset(p),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        NeoCard(
          padding: const EdgeInsets.all(14),
          backgroundColor: _selectedPdfBytes != null ? nb.pillGreen : nb.surface,
          borderColor: _selectedPdfBytes != null ? AppColors.accentMint : nb.border,
          child: Row(
            children: [
              NeoIconTile(
                icon: Icons.picture_as_pdf_rounded,
                backgroundColor: _selectedPdfBytes != null
                    ? AppColors.accentMint
                    : AppColors.accentCoral,
                iconColor: AppColors.onBrightInk,
                size: 40,
                iconSize: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _selectedPdfName ?? 'Gerar direto de um PDF (opcional)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: nb.ink,
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _selectedPdfBytes != null
                          ? '${(_selectedPdfBytes!.length / 1024).toStringAsFixed(1)} KB anexado • Pronto para gerar'
                          : 'PDFs, apostilas ou slides até 25 MB',
                      style: TextStyle(
                        color: nb.mutedInk,
                        fontWeight: FontWeight.w600,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (_selectedPdfBytes != null)
                NeoIconTile(
                  icon: Icons.close_rounded,
                  semanticLabel: 'Remover PDF selecionado',
                  backgroundColor: nb.surface,
                  iconColor: AppColors.error,
                  size: 34,
                  iconSize: 18,
                  onTap: () => setState(() {
                    _selectedPdfBytes = null;
                    _selectedPdfName = null;
                  }),
                )
              else
                NeoPill(
                  label: 'Anexar PDF',
                  backgroundColor: AppColors.accentSky,
                  textColor: AppColors.onBrightInk,
                  onTap: _pickPdfForCreation,
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        NeoInputField(
          controller: _topicController,
          labelText: 'Tema ou Matéria',
          hintText: 'Ex: Fisiologia Humana, Mitologia Grega...',
          prefixIcon: Icons.topic_rounded,
        ),
        const SizedBox(height: 12),
        NeoInputField(
          controller: _contentController,
          maxLines: 4,
          labelText: 'Texto / Anotações (opcional)',
          hintText:
              'Cole resumos ou anotações da aula (até $_maxTextChars caracteres)...',
        ),
      ],
    );
  }

  Widget _buildQuizSettingsSection(BuildContext context) {
    final nb = context.nb;
    return NeoCard(
      padding: const EdgeInsets.all(16),
      backgroundColor: nb.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Número de Questões',
                  style: TextStyle(
                    color: nb.ink,
                    fontWeight: FontWeight.w900,
                    fontSize: 13.5,
                  ),
                ),
                NeoPill(
                  label: '15–30 recomendadas',
                  backgroundColor: nb.pillGold,
                  textColor: nb.ink,
                  fontSize: 10.5,
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [10, 15, 20, 25, 30].map((count) {
              final isSel = _selectedQuestionCount == count;
              return Semantics(
                button: true,
                selected: isSel,
                label: '$count perguntas',
                onTap: () => setState(() => _selectedQuestionCount = count),
                child: ExcludeSemantics(
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedQuestionCount = count),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: isSel ? AppColors.accentPink : nb.surfaceAlt,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: nb.border,
                          width: isSel ? 2 : 1.5,
                        ),
                        boxShadow: isSel ? nb.pillShadow() : null,
                      ),
                      child: Text(
                        '$count',
                        style: TextStyle(
                          fontSize: 13,
                          color: isSel ? Colors.white : nb.ink,
                          fontWeight: FontWeight.w900,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          Text(
            'Nível de Dificuldade',
            style: TextStyle(
              color: nb.ink,
              fontWeight: FontWeight.w900,
              fontSize: 13.5,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ['FÁCIL', 'MÉDIO', 'DIFÍCIL', 'CONCURSO'].map((diff) {
              final isSel = _selectedDifficulty == diff;
              return Semantics(
                button: true,
                selected: isSel,
                label: 'Dificuldade $diff',
                onTap: () => setState(() => _selectedDifficulty = diff),
                child: ExcludeSemantics(
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedDifficulty = diff),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: isSel ? AppColors.accentSky : nb.surfaceAlt,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: nb.border,
                          width: isSel ? 2 : 1.5,
                        ),
                        boxShadow: isSel ? nb.pillShadow() : null,
                      ),
                      child: Text(
                        diff,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: isSel ? AppColors.onBrightInk : nb.ink,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildMyQuizzesTab(
    BuildContext context,
    StudyQuizProvider provider,
  ) {
    final nb = context.nb;
    if (provider.isLoading) {
      return const Center(child: LoadingLogo(size: 60));
    }

    if (provider.quizzes.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildDoubtsShortcutCard(context),
          _buildImportSection(context),
          NeoCard(
            padding: const EdgeInsets.all(28),
            backgroundColor: nb.surface,
            child: Column(
              children: [
                NeoIconTile(
                  icon: Icons.school_outlined,
                  backgroundColor: nb.surfaceAlt,
                  iconColor: nb.mutedInk,
                  size: 60,
                  iconSize: 30,
                ),
                const SizedBox(height: 14),
                Text(
                  'Nenhum quiz de estudo salvo',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: nb.ink,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Gere seu primeiro quiz na aba "Criar com IA" usando um PDF ou qualquer matéria.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: nb.mutedInk,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: provider.quizzes.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Column(
            children: [
              _buildDoubtsShortcutCard(context),
              _buildImportSection(context),
            ],
          );
        }

        final quiz = provider.quizzes[index - 1];
        final isPdf = quiz.sourceType == 'PDF';

        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: NeoCard(
            padding: const EdgeInsets.all(16),
            backgroundColor: nb.surface,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    NeoIconTile(
                      icon: isPdf
                          ? Icons.picture_as_pdf_rounded
                          : Icons.auto_awesome_rounded,
                      backgroundColor:
                          isPdf ? AppColors.accentCoral : AppColors.accentPink,
                      iconColor: isPdf ? AppColors.onBrightInk : Colors.white,
                      size: 46,
                      iconSize: 22,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            quiz.title,
                            style: TextStyle(
                              color: nb.ink,
                              fontWeight: FontWeight.w900,
                              fontSize: 15.5,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${quiz.questionCount} Questões • ${quiz.flashcards.length} Flashcards',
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
                      icon: Icons.menu_book_rounded,
                      semanticLabel: 'Guia de estudo de ${quiz.title}',
                      backgroundColor: AppColors.accentSky,
                      iconColor: AppColors.onBrightInk,
                      size: 36,
                      iconSize: 18,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => StudyGuideScreen(quiz: quiz),
                          ),
                        );
                      },
                    ),
                    const SizedBox(width: 6),
                    if (quiz.shareCode != null) ...[
                      NeoIconTile(
                        icon: Icons.share_rounded,
                        semanticLabel: 'Partilhar ${quiz.title}',
                        backgroundColor: AppColors.accentGold,
                        iconColor: AppColors.onBrightInk,
                        size: 36,
                        iconSize: 18,
                        onTap: () => _showShareModal(context, quiz),
                      ),
                      const SizedBox(width: 6),
                    ],
                    NeoIconTile(
                      icon: Icons.delete_outline_rounded,
                      semanticLabel: 'Eliminar ${quiz.title}',
                      backgroundColor: nb.surfaceAlt,
                      iconColor: AppColors.error,
                      size: 36,
                      iconSize: 18,
                      onTap: () => provider.deleteQuiz(quiz.id),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: NeoButton(
                        label: 'Flashcards',
                        icon: Icons.style_rounded,
                        variant: NeoButtonVariant.surface,
                        fullWidth: true,
                        height: 42,
                        fontSize: 12.5,
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => StudyFlashcardsScreen(quiz: quiz),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: NeoButton(
                        label: 'Jogar Quiz',
                        icon: Icons.play_arrow_rounded,
                        variant: NeoButtonVariant.primary,
                        fullWidth: true,
                        height: 42,
                        fontSize: 12.5,
                        onPressed: () => _playQuiz(quiz),
                      ),
                    ),
                  ],
                ),
                if (quiz.shareCode != null) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: NeoButton(
                          label: 'Jogar em Sala',
                          icon: Icons.groups_rounded,
                          variant: NeoButtonVariant.gold,
                          fullWidth: true,
                          height: 38,
                          fontSize: 12,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          onPressed: () => _showPlayInRoomModal(context, quiz),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: NeoButton(
                          label: 'Ranking',
                          icon: Icons.leaderboard_rounded,
                          variant: NeoButtonVariant.sky,
                          fullWidth: true,
                          height: 38,
                          fontSize: 12,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          onPressed: () =>
                              _showSharedRankingModal(context, quiz),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDoubtsShortcutCard(BuildContext context) {
    final nb = context.nb;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: NeoCard(
        padding: const EdgeInsets.all(14),
        backgroundColor: nb.pillGold,
        borderColor: AppColors.accentGold,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const StudyDoubtsScreen()),
          );
        },
        child: Row(
          children: [
            const NeoIconTile(
              icon: Icons.bookmarks_rounded,
              backgroundColor: AppColors.accentGold,
              iconColor: AppColors.onBrightInk,
              size: 40,
              iconSize: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Caderno de Dúvidas',
                    style: TextStyle(
                      color: nb.ink,
                      fontWeight: FontWeight.w900,
                      fontSize: 14.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Revise questões difíceis que você salvou',
                    style: TextStyle(
                      color: nb.mutedInk,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: nb.ink),
          ],
        ),
      ),
    );
  }

  Widget _buildImportSection(BuildContext context) {
    final nb = context.nb;
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: NeoCard(
        padding: const EdgeInsets.all(16),
        backgroundColor: nb.surfaceAlt,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const NeoIconTile(
                  icon: Icons.qr_code_rounded,
                  backgroundColor: AppColors.accentSky,
                  iconColor: AppColors.onBrightInk,
                  size: 36,
                  iconSize: 18,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Importar Quiz de Colega',
                    style: TextStyle(
                      color: nb.ink,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: NeoInputField(
                    controller: _shareCodeController,
                    hintText: 'Cód. STUDY-12345',
                    textCapitalization: TextCapitalization.characters,
                  ),
                ),
                const SizedBox(width: 10),
                NeoButton(
                  label: 'Carregar',
                  variant: NeoButtonVariant.primary,
                  height: 48,
                  onPressed: _handleImportShared,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGeneratingOverlay(BuildContext context) {
    final nb = context.nb;
    return Container(
      color: Colors.black.withValues(alpha: 0.7),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: NeoCard(
            padding: const EdgeInsets.all(26),
            backgroundColor: nb.surface,
            borderColor: AppColors.accentPink,
            borderWidth: 2.5,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const LoadingLogo(size: 56),
                const SizedBox(height: 18),
                Text(
                  'Montando seu quiz...',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: nb.ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Organizando perguntas, alternativas e flashcards do material.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: nb.mutedInk,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showPlayInRoomModal(BuildContext context, CustomStudyQuiz quiz) {
    final nb = context.nb;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: nb.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(color: nb.border, width: 2.2),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Jogar Quiz em Sala',
              style: TextStyle(
                color: nb.ink,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              quiz.title,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.accentPink,
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 18),
            NeoButton(
              label: 'Criar Sala Duelo 1v1',
              icon: Icons.flash_on_rounded,
              variant: NeoButtonVariant.primary,
              fullWidth: true,
              height: 48,
              onPressed: () {
                Navigator.pop(ctx);
                _createStudyRoom(quiz, GameMode.DUEL, 2, '/duel-lobby');
              },
            ),
            const SizedBox(height: 10),
            NeoButton(
              label: 'Criar Sala Arena (Kahoot)',
              icon: Icons.groups_rounded,
              variant: NeoButtonVariant.gold,
              fullWidth: true,
              height: 48,
              onPressed: () {
                Navigator.pop(ctx);
                _createStudyRoom(quiz, GameMode.KAHOOT, 10, '/kahoot-lobby');
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _createStudyRoom(
    CustomStudyQuiz quiz,
    GameMode mode,
    int maxPlayers,
    String lobbyRoute,
  ) async {
    final auth = context.read<AuthProvider>();
    final roomProv = context.read<RoomProvider>();
    final catProv = context.read<CategoryProvider>();
    final user = auth.currentUser;
    if (user == null) {
      AppSnackBar.showError(context, 'Faça login para criar uma sala.');
      return;
    }

    if (catProv.categories.isEmpty) {
      await catProv.loadCategories();
    }
    final catIds = catProv.categories.isNotEmpty
        ? [catProv.categories.first.id]
        : <int>[1];

    final ok = await roomProv.createRoom(
      roomName: quiz.title,
      gameMode: mode,
      difficulty: Difficulty.MEDIUM,
      maxPlayers: maxPlayers,
      questionTime: 20,
      questionCount: quiz.questions.length.clamp(1, 30),
      categoryIds: catIds,
      assignmentType: 'CHOOSE',
      categoryAssignmentMode: 'AUTO',
      allowSpectators: true,
      enableChat: true,
      showRealTimeRanking: true,
      allowReconnection: true,
      hostId: int.tryParse(user.id) ?? 0,
      studyShareCode: quiz.shareCode,
    );

    if (!mounted) return;
    if (ok) {
      Navigator.pushNamed(context, lobbyRoute);
    } else {
      AppSnackBar.showError(
        context,
        roomProv.error ?? 'Não foi possível criar a sala.',
      );
    }
  }

  void _showSharedRankingModal(BuildContext context, CustomStudyQuiz quiz) {
    final nb = context.nb;
    final study = context.read<StudyQuizProvider>();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: nb.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(color: nb.border, width: 2.2),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Ranking do Quiz',
              style: TextStyle(
                color: nb.ink,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${quiz.title} • ${quiz.shareCode}',
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: nb.mutedInk,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            FutureBuilder<List<Map<String, dynamic>>>(
              future: study.getSharedQuizRanking(quiz.shareCode ?? ''),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.all(24),
                    child: LoadingLogo(size: 44),
                  );
                }
                final list = snapshot.data ?? [];
                if (list.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Text(
                      'Nenhuma pontuação registrada ainda neste quiz.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: nb.mutedInk,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  );
                }
                return ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 280),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final entry = list[i];
                      final name = FormatUtils.formatPublicUsername(
                        entry['username']?.toString(),
                      );
                      final score = entry['score'] ?? 0;
                      final correct = entry['correctCount'] ?? 0;
                      final total = entry['totalQuestions'] ?? 0;
                      return NeoCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        backgroundColor: nb.surfaceAlt,
                        child: Row(
                          children: [
                            NeoPill(
                              label: '#${i + 1}',
                              backgroundColor: i == 0
                                  ? AppColors.accentGold
                                  : nb.surface,
                              textColor:
                                  i == 0 ? AppColors.onBrightInk : nb.ink,
                              tabularNumbers: true,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: nb.ink,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            if (total > 0) ...[
                              Text(
                                '$correct/$total',
                                style: TextStyle(
                                  color: nb.mutedInk,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            Text(
                              '$score pts',
                              style: const TextStyle(
                                color: AppColors.accentPink,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showShareModal(BuildContext context, CustomStudyQuiz quiz) {
    final nb = context.nb;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: nb.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.all(color: nb.border, width: 2.2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 5,
                decoration: BoxDecoration(
                  color: nb.divider,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Partilhar Quiz de Estudo',
                style: TextStyle(
                  color: nb.ink,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                quiz.title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.accentPink,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 18),
              NeoCard(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                backgroundColor: nb.surfaceAlt,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Código de Acesso:',
                            style: TextStyle(
                              color: nb.mutedInk,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            quiz.shareCode ?? 'N/A',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: nb.ink,
                              fontWeight: FontWeight.w900,
                              fontSize: 17,
                              letterSpacing: 1,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    NeoButton(
                      label: 'Copiar',
                      icon: Icons.copy_rounded,
                      variant: NeoButtonVariant.mint,
                      height: 40,
                      onPressed: () {
                        Clipboard.setData(
                            ClipboardData(text: quiz.shareCode ?? ''));
                        Navigator.pop(ctx);
                        AppSnackBar.showSuccess(
                          context,
                          'Código ${quiz.shareCode} copiado! Envie para seu amigo.',
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Seus amigos podem colar este código em "Meus Quizzes" para estudar a mesma matéria.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: nb.mutedInk,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMyManualsTab(BuildContext context) {
    final nb = context.nb;
    final isVerySmall = MediaQuery.of(context).size.width < 360;
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Meus Manuais',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: nb.ink,
                    fontSize: isVerySmall ? 19 : 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              NeoButton(
                label: 'Adicionar',
                icon: Icons.add_rounded,
                variant: NeoButtonVariant.mint,
                height: 40,
                fontSize: 13,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                onPressed: _pickManualFile,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Envie seus PDFs, leia aqui e gere quizzes direto do texto.',
            style: TextStyle(
              color: nb.mutedInk,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: _myManuals.isEmpty
                ? Center(
                    child: NeoCard(
                      padding: const EdgeInsets.all(28),
                      backgroundColor: nb.surface,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const NeoIconTile(
                            icon: Icons.library_books_rounded,
                            backgroundColor: AppColors.accentSky,
                            iconColor: AppColors.onBrightInk,
                            size: 62,
                            iconSize: 30,
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Nenhum manual salvo ainda.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: nb.ink,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 14),
                          NeoButton(
                            label: 'Enviar Primeiro Manual',
                            icon: Icons.upload_file_rounded,
                            variant: NeoButtonVariant.primary,
                            onPressed: _pickManualFile,
                          ),
                        ],
                      ),
                    ),
                  )
                : GridView.builder(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                      childAspectRatio: isVerySmall ? 0.62 : 0.68,
                    ),
                    itemCount: _myManuals.length,
                    itemBuilder: (context, index) {
                      final manual = _myManuals[index];
                      return NeoCard(
                        padding: EdgeInsets.zero,
                        backgroundColor: nb.surface,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: Stack(
                                children: [
                                  Container(
                                    decoration: BoxDecoration(
                                      color: nb.pillBlue,
                                      borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(16),
                                      ),
                                      border: Border(
                                        bottom: BorderSide(
                                          color: nb.border,
                                          width: 1.5,
                                        ),
                                      ),
                                    ),
                                    child: const Center(
                                      child: NeoIconTile(
                                        icon: Icons.menu_book_rounded,
                                        backgroundColor: AppColors.accentSky,
                                        iconColor: AppColors.onBrightInk,
                                        size: 54,
                                        iconSize: 28,
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    top: 8,
                                    right: 8,
                                    child: NeoIconTile(
                                      icon: Icons.delete_rounded,
                                      semanticLabel: 'Remover ${manual.name}',
                                      backgroundColor: AppColors.error,
                                      iconColor: Colors.white,
                                      size: 32,
                                      iconSize: 17,
                                      onTap: () => _removeManual(index),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(10),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    manual.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: nb.ink,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${(manual.sizeBytes / 1024).toStringAsFixed(1)} KB',
                                    style: TextStyle(
                                      color: nb.mutedInk,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: NeoButton(
                                          label: 'Ler',
                                          variant: NeoButtonVariant.mint,
                                          fullWidth: true,
                                          height: 34,
                                          fontSize: 11.5,
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 6),
                                          onPressed: () {
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (context) => StudyPdfScreen(
                                                  pdfBytes: _manualBytesCache[manual.id],
                                                  pdfPath: manual.path,
                                                  fileName: manual.name,
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: NeoButton(
                                          label: 'Quiz IA',
                                          variant: NeoButtonVariant.primary,
                                          fullWidth: true,
                                          height: 34,
                                          fontSize: 11.5,
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 6),
                                          onPressed: () => _generateQuizFromManual(manual),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
