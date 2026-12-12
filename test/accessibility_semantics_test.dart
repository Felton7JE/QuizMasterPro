import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:toastification/toastification.dart';
import 'package:quizmaster_pro/models/friend_model.dart';
import 'package:quizmaster_pro/models/store_item.dart';
import 'package:quizmaster_pro/models/study_quiz_model.dart';
import 'package:quizmaster_pro/models/user_model.dart';
import 'package:quizmaster_pro/providers/core/auth_provider.dart';
import 'package:quizmaster_pro/providers/economy/store_provider.dart';
import 'package:quizmaster_pro/providers/study/study_quiz_provider.dart';
import 'package:quizmaster_pro/screens/menu/widgets/user_gamification_header.dart';
import 'package:quizmaster_pro/screens/social/widgets/friend_card.dart';
import 'package:quizmaster_pro/screens/social/widgets/friend_request_card.dart';
import 'package:quizmaster_pro/screens/study/study_quiz_game_screen.dart';
import 'package:quizmaster_pro/services/ad_service.dart';
import 'package:quizmaster_pro/theme/app_colors.dart';
import 'package:quizmaster_pro/theme/app_theme.dart';
import 'package:quizmaster_pro/utils/accessibility_utils.dart';
import 'package:quizmaster_pro/utils/snackbar_utils.dart';
import 'package:quizmaster_pro/widgets/chat/in_game_chat_button.dart';
import 'package:quizmaster_pro/widgets/chat/in_game_quick_chat_bar.dart';
import 'package:quizmaster_pro/widgets/core/app_bottom_nav_bar.dart';
import 'package:quizmaster_pro/widgets/economy/vip_badge_widget.dart';
import 'package:quizmaster_pro/widgets/game/category_card.dart';
import 'package:quizmaster_pro/widgets/game/game_mode_card.dart';
import 'package:quizmaster_pro/widgets/neo/neo_widgets.dart';
import 'package:quizmaster_pro/widgets/profile/cosmetic_avatar.dart';

class _FakeAuthProvider extends ChangeNotifier implements AuthProvider {
  _FakeAuthProvider(this._user);

  final UserModel? _user;

  @override
  UserModel? get currentUser => _user;

  @override
  String? get token => _user?.id;

  @override
  bool get isAuthenticated => _user != null;

  @override
  bool get isLoading => false;

  @override
  String? get error => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeStoreProvider extends ChangeNotifier implements StoreProvider {
  _FakeStoreProvider({
    this.phrases = const [],
    this.emotes = const [],
  });

  final List<StoreItem> phrases;
  final List<StoreItem> emotes;

  @override
  List<StoreItem> get equippedPhrases => phrases;

  @override
  List<StoreItem> get equippedEmotes => emotes;

  @override
  List<StoreItem> get purchasedItems => [...phrases, ...emotes];

  @override
  bool isItemEquipped(int itemId) =>
      phrases.any((p) => p.id == itemId && p.isEquipped) ||
      emotes.any((e) => e.id == itemId && e.isEquipped);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeStudyQuizProvider extends ChangeNotifier
    implements StudyQuizProvider {
  int recordedScores = 0;

  @override
  List<CustomStudyQuiz> get quizzes => const [];

  @override
  bool get isLoading => false;

  @override
  bool get isGenerating => false;

  @override
  String? get error => null;

  @override
  Future<void> recordScore({
    required String quizId,
    required int score,
    required int correctCount,
    String? userId,
    AuthProvider? authProvider,
  }) async {
    recordedScores++;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAdService extends ChangeNotifier implements AdService {
  @override
  Future<void> showInterstitialAfterMatch({
    required bool isVip,
    VoidCallback? onDone,
  }) async {
    onDone?.call();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

UserModel _sampleUser({bool isVip = false}) => UserModel(
      id: '42',
      username: 'Maria',
      email: 'maria@example.com',
      totalPoints: 1200,
      gamesPlayed: 15,
      gamesWon: 9,
      accuracy: 78.5,
      bestStreak: 7,
      currentStreak: 5,
      coins: 250,
      crystals: 40,
      energy: 80,
      level: 7,
      isVip: isVip,
    );

Widget _wrapTestApp(
  Widget child, {
  Map<String, WidgetBuilder> routes = const {},
}) {
  return MaterialApp(
    theme: AppTheme.light(),
    routes: routes,
    home: child,
  );
}

void main() {
  group('Android TalkBack Semantics - Widgets Base Neo', () {
    testWidgets(
        'NeoButton expõe botão, estado e responde a SemanticsAction.tap',
        (WidgetTester tester) async {
      final handle = tester.ensureSemantics();
      var tapCount = 0;

      try {
        await tester.pumpWidget(
          _wrapTestApp(
            NeoScaffold(
              body: Column(
                children: [
                  NeoButton(
                    label: 'Jogar Agora',
                    onPressed: () => tapCount++,
                  ),
                  NeoButton(
                    label: 'Enviar',
                    isLoading: true,
                    onPressed: () => tapCount++,
                  ),
                  const NeoButton(
                    label: 'Bloqueado',
                    onPressed: null,
                  ),
                ],
              ),
            ),
          ),
        );

        expect(
          tester.getSemantics(find.bySemanticsLabel('Jogar Agora')),
          matchesSemantics(
            label: 'Jogar Agora',
            isButton: true,
            isEnabled: true,
            hasEnabledState: true,
            hasTapAction: true,
          ),
        );

        tester.semantics.tap(find.semantics.byLabel('Jogar Agora'));
        await tester.pump();
        expect(tapCount, 1);

        expect(
          tester.getSemantics(find.bySemanticsLabel('Enviar, a carregar')),
          matchesSemantics(
            label: 'Enviar, a carregar',
            isButton: true,
            isEnabled: false,
            hasEnabledState: true,
            hasTapAction: false,
          ),
        );

        expect(
          tester.getSemantics(find.bySemanticsLabel('Bloqueado')),
          matchesSemantics(
            label: 'Bloqueado',
            isButton: true,
            isEnabled: false,
            hasEnabledState: true,
            hasTapAction: false,
          ),
        );

        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      } finally {
        handle.dispose();
      }
    });

    testWidgets(
        'NeoAnswerOption mapeia estados, trailingText e aciona resposta via TalkBack',
        (WidgetTester tester) async {
      final handle = tester.ensureSemantics();
      String? picked;

      try {
        await tester.pumpWidget(
          _wrapTestApp(
            NeoScaffold(
              body: Column(
                children: [
                  NeoAnswerOption(
                    letter: 'A',
                    text: 'Lisboa',
                    onTap: () => picked = 'A',
                  ),
                  NeoAnswerOption(
                    letter: 'B',
                    text: 'Porto',
                    state: NeoAnswerState.selected,
                    onTap: () => picked = 'B',
                  ),
                  const NeoAnswerOption(
                    letter: 'C',
                    text: 'Coimbra',
                    state: NeoAnswerState.wrong,
                    trailingText: '0%',
                  ),
                ],
              ),
            ),
          ),
        );

        expect(
          tester.getSemantics(find.bySemanticsLabel('Opção A: Lisboa')),
          matchesSemantics(
            label: 'Opção A: Lisboa',
            isButton: true,
            isEnabled: true,
            hasEnabledState: true,
            hasTapAction: true,
          ),
        );

        expect(
          tester.getSemantics(
            find.bySemanticsLabel('Opção B: Porto, selecionada'),
          ),
          matchesSemantics(
            label: 'Opção B: Porto, selecionada',
            isButton: true,
            isEnabled: true,
            hasEnabledState: true,
            isSelected: true,
            hasSelectedState: true,
            hasTapAction: true,
          ),
        );

        expect(
          tester.getSemantics(
            find.bySemanticsLabel('Opção C: Coimbra, incorreta, 0%'),
          ),
          matchesSemantics(
            label: 'Opção C: Coimbra, incorreta, 0%',
            isButton: false,
            isEnabled: false,
            hasEnabledState: true,
            hasTapAction: false,
          ),
        );

        tester.semantics.tap(find.semantics.byLabel('Opção A: Lisboa'));
        await tester.pump();
        expect(picked, 'A');

        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      } finally {
        handle.dispose();
      }
    });

    testWidgets(
        'NeoCard, NeoSegmentedControl, NeoIconTile e NeoAppBar preservam árvore semântica',
        (WidgetTester tester) async {
      final handle = tester.ensureSemantics();
      var selectedSegment = 'solo';
      var modeTapped = false;
      var categoryTapped = false;
      var iconTapped = false;
      var backPopped = false;

      try {
        await tester.pumpWidget(
          _wrapTestApp(
            Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: NeoButton(
                    label: 'Abrir',
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => StatefulBuilder(
                            builder: (ctx, setState) => NeoScaffold(
                              appBar: NeoAppBar(
                                title: 'Selecionar Modo',
                                onBack: () {
                                  backPopped = true;
                                  Navigator.pop(ctx);
                                },
                              ),
                              body: SingleChildScrollView(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  children: [
                                    NeoSegmentedControl<String>(
                                      selectedValue: selectedSegment,
                                      items: const [
                                        NeoSegmentItem(
                                            value: 'solo', label: 'Solo'),
                                        NeoSegmentItem(
                                            value: 'online', label: 'Online'),
                                      ],
                                      onChanged: (v) => setState(
                                          () => selectedSegment = v),
                                    ),
                                    const SizedBox(height: 12),
                                    CategoryCard(
                                      title: 'História',
                                      subtitle: 'Descobrimentos e reis',
                                      icon: Icons.public_rounded,
                                      gradient: const [AppColors.accentGold],
                                      onTap: () => categoryTapped = true,
                                    ),
                                    const SizedBox(height: 12),
                                    GameModeCard(
                                      icon: Icons.bolt_rounded,
                                      title: 'Relâmpago',
                                      description: 'Responde rápido',
                                      players: '2-8 jogadores',
                                      duration: '60s',
                                      categories: 'Todas',
                                      onTap: () => modeTapped = true,
                                    ),
                                    const SizedBox(height: 12),
                                    NeoIconTile(
                                      icon: Icons.settings_rounded,
                                      semanticLabel: 'Definições',
                                      backgroundColor: AppColors.accentSky,
                                      size: 48,
                                      onTap: () => iconTapped = true,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        );

        tester.semantics.tap(find.semantics.byLabel('Abrir'));
        await tester.pumpAndSettle();

        expect(
          tester.getSemantics(find.text('Selecionar Modo')),
          matchesSemantics(
            label: 'Selecionar Modo',
            isHeader: true,
          ),
        );

        expect(
          tester.getSemantics(find.bySemanticsLabel('Solo')),
          matchesSemantics(
            label: 'Solo',
            isButton: true,
            isSelected: true,
            hasSelectedState: true,
          ),
        );
        tester.semantics.tap(find.semantics.byLabel('Online'));
        await tester.pump();
        expect(selectedSegment, 'online');

        tester.semantics
            .tap(find.semantics.byLabel('História. Descobrimentos e reis'));
        expect(categoryTapped, isTrue);

        // NeoCard sem semanticLabel (usado por GameModeCard) mantém o NeoButton filho acessível.
        tester.semantics.tap(find.semantics.byLabel('Criar Sala'));
        expect(modeTapped, isTrue);

        tester.semantics.tap(find.semantics.byLabel('Definições'));
        expect(iconTapped, isTrue);

        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

        tester.semantics.tap(find.semantics.byLabel('Voltar'));
        await tester.pumpAndSettle();
        expect(backPopped, isTrue);
      } finally {
        handle.dispose();
      }
    });
  });

  group('Android TalkBack Semantics - Navegação, Avatares, Chat e Toasts', () {
    testWidgets(
        'AppBottomNavBar, CosmeticAvatar e VipUsernameText expõem rótulos acessíveis',
        (WidgetTester tester) async {
      final handle = tester.ensureSemantics();
      var openedStore = false;

      try {
        await tester.pumpWidget(
          _wrapTestApp(
            NeoScaffold(
              body: const Column(
                children: [
                  CosmeticAvatar(
                    avatarUrl: null,
                    username: 'Maria',
                    isVip: true,
                  ),
                  CosmeticAvatar(
                    avatarUrl: null,
                    username: 'Maria',
                    semanticLabel: 'Avatar personalizado',
                  ),
                  VipUsernameText(
                    username: 'Maria',
                    isVip: true,
                  ),
                ],
              ),
              bottomNavigationBar: AppBottomNavBar(
                activeIndex: 0,
                onOpenStore: () => openedStore = true,
              ),
            ),
          ),
        );

        expect(
          tester.getSemantics(find.bySemanticsLabel('Avatar de Maria, VIP')),
          matchesSemantics(
            label: 'Avatar de Maria, VIP',
            isImage: true,
          ),
        );
        expect(
          tester.getSemantics(find.bySemanticsLabel('Avatar personalizado')),
          matchesSemantics(
            label: 'Avatar personalizado',
            isImage: true,
          ),
        );
        expect(find.bySemanticsLabel('Maria\nVIP'), findsOneWidget);

        expect(
          tester.getSemantics(find.bySemanticsLabel('Início')),
          matchesSemantics(
            label: 'Início',
            isButton: true,
            isSelected: true,
            hasSelectedState: true,
            hasTapAction: true,
          ),
        );
        expect(
          tester.getSemantics(find.bySemanticsLabel('Ranking')),
          matchesSemantics(
            label: 'Ranking',
            isButton: true,
            isSelected: false,
            hasSelectedState: true,
            hasTapAction: true,
          ),
        );

        tester.semantics.tap(find.semantics.byLabel('Loja'));
        expect(openedStore, isTrue);
      } finally {
        handle.dispose();
      }
    });

    testWidgets(
        'InGameChatButton e InGameQuickChatBar comunicam cooldown e reações',
        (WidgetTester tester) async {
      final handle = tester.ensureSemantics();
      var chatOpened = 0;
      String? sentReaction;

      try {
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(
                value: _FakeAuthProvider(_sampleUser()),
              ),
              ChangeNotifierProvider<StoreProvider>.value(
                value: _FakeStoreProvider(),
              ),
            ],
            child: _wrapTestApp(
              NeoScaffold(
                body: Column(
                  children: [
                    InGameChatButton(
                      onTap: () => chatOpened++,
                    ),
                    InGameChatButton(
                      cooldownSecondsRemaining: 4,
                      onTap: () => chatOpened++,
                    ),
                    InGameQuickChatBar(
                      onSelect: (text, _) => sentReaction = text,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        expect(
          tester.getSemantics(find.bySemanticsLabel('Abrir chat rápido')),
          matchesSemantics(
            label: 'Abrir chat rápido',
            isButton: true,
            isEnabled: true,
            hasEnabledState: true,
            hasTapAction: true,
          ),
        );
        tester.semantics.tap(find.semantics.byLabel('Abrir chat rápido'));
        expect(chatOpened, 1);

        expect(
          tester.getSemantics(
            find.bySemanticsLabel(
                'Chat rápido indisponível, aguarda 4 segundos'),
          ),
          matchesSemantics(
            label: 'Chat rápido indisponível, aguarda 4 segundos',
            isButton: false,
            isEnabled: false,
            hasEnabledState: true,
            hasTapAction: false,
          ),
        );

        tester.semantics.tap(find.semantics.byLabel('Reagir'));
        await tester.pumpAndSettle();

        tester.semantics.tap(find.semantics.byLabel('Enviar reação ⚡'));
        expect(sentReaction, '⚡');
      } finally {
        handle.dispose();
      }
    });

    testWidgets(
        'NeoToastBanner anuncia via liveRegion e aciona botão de ação',
        (WidgetTester tester) async {
      final handle = tester.ensureSemantics();
      var actionClicked = false;

      try {
        await tester.pumpWidget(
          ToastificationWrapper(
            child: MaterialApp(
              theme: AppTheme.light(),
              home: Scaffold(
                body: Builder(
                  builder: (context) => NeoButton(
                    label: 'Mostrar Aviso',
                    onPressed: () => AppSnackBar.showSuccess(
                      context,
                      'Conquista desbloqueada!',
                      actionLabel: 'Abrir',
                      onAction: () => actionClicked = true,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        tester.semantics.tap(find.semantics.byLabel('Mostrar Aviso'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pump(const Duration(milliseconds: 300));

        final toastNode =
            tester.getSemantics(find.bySemanticsLabel('Conquista desbloqueada!'));
        expect(toastNode.flagsCollection.isLiveRegion, isTrue);

        tester.semantics.tap(find.semantics.byLabel('Abrir'));
        expect(actionClicked, isTrue);

        toastification.dismissAll(delayForAnimation: false);
        await tester.pump();
        await tester.pump(const Duration(seconds: 5));
      } finally {
        handle.dispose();
      }
    });

    testWidgets(
        'AccessibilityUtils.announce envia mensagem tratada ao canal TalkBack e ignora vazia ou desativado',
        (WidgetTester tester) async {
      final sentEvents = <Map<dynamic, dynamic>>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockDecodedMessageHandler<Object?>(SystemChannels.accessibility,
              (Object? message) async {
        if (message is Map<dynamic, dynamic>) {
          sentEvents.add(message);
        }
        return null;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockDecodedMessageHandler<Object?>(
                SystemChannels.accessibility, null);
      });

      late BuildContext enabledCtx;
      late BuildContext disabledCtx;

      await tester.pumpWidget(
        MaterialApp(
          home: Column(
            children: [
              MediaQuery(
                data: const MediaQueryData(supportsAnnounce: true),
                child: Builder(
                  builder: (context) {
                    enabledCtx = context;
                    return const SizedBox.shrink();
                  },
                ),
              ),
              MediaQuery(
                data: const MediaQueryData(supportsAnnounce: false),
                child: Builder(
                  builder: (context) {
                    disabledCtx = context;
                    return const SizedBox.shrink();
                  },
                ),
              ),
            ],
          ),
        ),
      );

      AccessibilityUtils.announce(enabledCtx, '   ');
      expect(sentEvents, isEmpty);

      AccessibilityUtils.announce(disabledCtx, 'Não deve anunciar');
      expect(sentEvents, isEmpty);

      AccessibilityUtils.announce(enabledCtx, '  Resposta correta!  ');
      await tester.pump();

      final announcements =
          sentEvents.where((e) => e['type'] == 'announce').toList();
      expect(announcements, hasLength(1));
      final data = announcements.first['data'] as Map<dynamic, dynamic>;
      expect(data['message'], 'Resposta correta!');
    });
  });

  group('Android TalkBack Semantics - Telas e Cartões de Funcionalidades', () {
    testWidgets(
        'UserGamificationHeader rotula ofensiva, moedas, cristais, energia e nível',
        (WidgetTester tester) async {
      final handle = tester.ensureSemantics();

      try {
        await tester.pumpWidget(
          ChangeNotifierProvider<AuthProvider>.value(
            value: _FakeAuthProvider(_sampleUser()),
            child: _wrapTestApp(
              const NeoScaffold(
                body: Padding(
                  padding: EdgeInsets.all(12),
                  child: UserGamificationHeader(),
                ),
              ),
              routes: {
                '/store': (_) => const Scaffold(body: Text('Loja Destino')),
              },
            ),
          ),
        );

        expect(find.bySemanticsLabel('Ofensiva: 5 dias'), findsOneWidget);
        expect(find.bySemanticsLabel('250 moedas'), findsOneWidget);
        expect(
            find.bySemanticsLabel('40 cristais, abrir loja'), findsOneWidget);
        expect(
            find.bySemanticsLabel('80 de energia, recarregar'), findsOneWidget);
        expect(find.bySemanticsLabel('Nível 7'), findsOneWidget);

        tester.semantics
            .tap(find.semantics.byLabel('40 cristais, abrir loja'));
        await tester.pumpAndSettle();
        expect(find.text('Loja Destino'), findsOneWidget);
      } finally {
        handle.dispose();
      }
    });

    testWidgets(
        'FriendCard e FriendRequestCard executam ações via SemanticsAction.tap',
        (WidgetTester tester) async {
      final handle = tester.ensureSemantics();
      var accepted = false;
      var rejected = false;

      try {
        await tester.pumpWidget(
          _wrapTestApp(
            NeoScaffold(
              body: Column(
                children: [
                  FriendCard(
                    friend: FriendModel(
                      id: 10,
                      username: 'bob_quiz',
                      level: 4,
                      currentLeague: 'OURO',
                      isOnline: true,
                    ),
                    onRemove: () {},
                  ),
                  FriendRequestCard(
                    request: FriendModel(
                      id: 11,
                      username: 'alice_quiz',
                      level: 6,
                      currentLeague: 'PRATA',
                      isOnline: false,
                    ),
                    onAccept: () => accepted = true,
                    onReject: () => rejected = true,
                  ),
                ],
              ),
            ),
          ),
        );

        tester.semantics
            .tap(find.semantics.byLabel('Aceitar pedido de alice_quiz'));
        expect(accepted, isTrue);

        tester.semantics
            .tap(find.semantics.byLabel('Recusar pedido de alice_quiz'));
        expect(rejected, isTrue);

        tester.semantics
            .tap(find.semantics.byLabel('Remover bob_quiz dos amigos'));
        await tester.pumpAndSettle();
        expect(find.text('Remover Amigo'), findsOneWidget);
      } finally {
        handle.dispose();
      }
    });

    testWidgets(
        'StudyQuizGameScreen expõe pergunta liveRegion, alterna modo sem tempo e anuncia feedback',
        (WidgetTester tester) async {
      final handle = tester.ensureSemantics();
      final announcements = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockDecodedMessageHandler<Object?>(SystemChannels.accessibility,
              (Object? message) async {
        if (message is Map<dynamic, dynamic> && message['type'] == 'announce') {
          final data = message['data'] as Map<dynamic, dynamic>;
          announcements.add(data['message'] as String);
        }
        return null;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockDecodedMessageHandler<Object?>(
                SystemChannels.accessibility, null);
      });

      final quiz = CustomStudyQuiz.fromJson({
        'id': 'study_a11y_1',
        'title': 'Descobrimentos',
        'description': 'Quiz de teste TalkBack',
        'sourceType': 'TEXT',
        'createdAt': '2026-12-09T12:00:00Z',
        'questionCount': 2,
        'crystalsCost': 5,
        'isShared': false,
        'questions': [
          {
            'id': 'q1',
            'questionText': 'Em que ano chegou Vasco da Gama à Índia?',
            'options': ['1498', '1500', '1492', '1512'],
            'correctAnswer': 0,
            'explanation': 'Alcançou Calecute em 1498.',
            'topic': 'História',
          },
          {
            'id': 'q2',
            'questionText': 'Em que ano Cabral chegou ao Brasil?',
            'options': ['1498', '1499', '1500', '1502'],
            'correctAnswer': 2,
            'explanation': 'Chegou em abril de 1500.',
            'topic': 'História',
          },
        ],
      });

      try {
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(
                value: _FakeAuthProvider(_sampleUser()),
              ),
              ChangeNotifierProvider<StudyQuizProvider>.value(
                value: _FakeStudyQuizProvider(),
              ),
              ChangeNotifierProvider<AdService>.value(
                value: _FakeAdService(),
              ),
            ],
            child: _wrapTestApp(StudyQuizGameScreen(quiz: quiz)),
          ),
        );

        final questionLabel =
            'Pergunta 1 de 2: Em que ano chegou Vasco da Gama à Índia?';
        final questionNode =
            tester.getSemantics(find.bySemanticsLabel(questionLabel));
        expect(questionNode.flagsCollection.isHeader, isTrue);
        expect(questionNode.flagsCollection.isLiveRegion, isTrue);

        expect(find.bySemanticsLabel('Tempo restante: 20 segundos'),
            findsOneWidget);

        tester.semantics
            .tap(find.semantics.byLabel('Ativar modo sem tempo'));
        await tester.pump();

        expect(find.bySemanticsLabel('Ativar cronômetro'), findsOneWidget);
        expect(find.bySemanticsLabel('Modo Focado'), findsOneWidget);

        tester.semantics.tap(find.semantics.byLabel('Opção A: 1498'));
        await tester.pump();

        expect(announcements, contains('Resposta correta!'));
        expect(find.bySemanticsLabel('Opção A: 1498, correta'), findsOneWidget);
        expect(find.bySemanticsLabel('Guardar dúvida'), findsOneWidget);

        final explanationFinder = find.text('Explicação do Tutor IA');
        expect(explanationFinder, findsOneWidget);

        tester.semantics.tap(find.semantics.byLabel('Próxima Questão'));
        await tester.pump();

        expect(
          find.bySemanticsLabel(
              'Pergunta 2 de 2: Em que ano Cabral chegou ao Brasil?'),
          findsOneWidget,
        );

        tester.semantics.tap(find.semantics.byLabel('Opção C: 1500'));
        await tester.pump();

        tester.semantics
            .tap(find.semantics.byLabel('Ver Resultado Final'));
        await tester.pump();
      } finally {
        handle.dispose();
      }
    });
  });
}
