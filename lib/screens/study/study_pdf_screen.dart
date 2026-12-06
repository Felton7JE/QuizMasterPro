import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../widgets/core/app_bottom_nav_bar.dart';
import 'package:provider/provider.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import '../../services/study_quiz_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../utils/snackbar_utils.dart';
import '../../widgets/core/loading_logo.dart';
import '../../widgets/neo/neo_widgets.dart';
import './study_quiz_game_screen.dart';

class StudyPdfScreen extends StatefulWidget {
  final Uint8List? pdfBytes;
  final String? pdfPath;
  final String fileName;

  const StudyPdfScreen({
    super.key,
    this.pdfBytes,
    this.pdfPath,
    required this.fileName,
  });

  @override
  State<StudyPdfScreen> createState() => _StudyPdfScreenState();
}

class _StudyPdfScreenState extends State<StudyPdfScreen> {
  final PdfViewerController _pdfViewerController = PdfViewerController();
  OverlayEntry? _overlayEntry;
  String? _selectedText;
  bool _isLoading = false;

  @override
  void dispose() {
    _hideSelectionMenu();
    _pdfViewerController.dispose();
    super.dispose();
  }

  void _showSelectionMenu(PdfTextSelectionChangedDetails details) {
    if (details.selectedText == null || details.selectedText!.isEmpty) {
      _hideSelectionMenu();
      return;
    }
    _selectedText = details.selectedText;

    _hideSelectionMenu();

    final nb = context.nb;
    final overlayState = Overlay.of(context);
    _overlayEntry = OverlayEntry(
      builder: (context) {
        double top = details.globalSelectedRegion!.top - 64;
        if (top < kToolbarHeight + 20) {
          top = details.globalSelectedRegion!.bottom + 10;
        }

        return Positioned(
          top: top,
          left: details.globalSelectedRegion!.left.clamp(12.0, 220.0),
          child: Material(
            color: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: nb.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: nb.border, width: 2),
                boxShadow: nb.cardShadow(),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton.icon(
                    icon: const Icon(Icons.quiz_rounded,
                        color: AppColors.accentPink, size: 19),
                    label: Text(
                      'Gerar Quiz',
                      style: TextStyle(
                        color: nb.ink,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    onPressed: () {
                      _hideSelectionMenu();
                      _pdfViewerController.clearSelection();
                      _generateQuizFromSelection();
                    },
                  ),
                  Container(width: 1.5, height: 22, color: nb.border),
                  TextButton.icon(
                    icon: const Icon(Icons.menu_book_rounded,
                        color: AppColors.accentMint, size: 19),
                    label: Text(
                      'Resumir',
                      style: TextStyle(
                        color: nb.ink,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    onPressed: () {
                      _hideSelectionMenu();
                      _pdfViewerController.clearSelection();
                      _generateSummaryFromSelection();
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
    overlayState.insert(_overlayEntry!);
  }

  void _hideSelectionMenu() {
    if (_overlayEntry != null) {
      _overlayEntry!.remove();
      _overlayEntry = null;
    }
  }

  Future<void> _generateQuizFromSelection() async {
    if (_selectedText == null) return;

    if (_selectedText!.length > 4000) {
      AppSnackBar.showWarning(
        context,
        'Por favor, seleciona um texto menor (máx. 4000 caracteres) para não gastar muitos créditos.',
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final studyService =
          Provider.of<StudyQuizService>(context, listen: false);
      final quiz = await studyService.generateQuiz(
        title: 'Quiz de Estudo (Excerto)',
        content: _selectedText!,
        questionCount: 5,
        difficulty: 'MEDIO',
        sourceFileName: widget.fileName,
        sourceType: 'PDF_SELECTION',
      );

      if (!mounted) return;
      setState(() => _isLoading = false);

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => StudyQuizGameScreen(quiz: quiz),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      AppSnackBar.showError(context, 'Erro ao gerar quiz: $e');
    }
  }

  Future<void> _generateSummaryFromSelection() async {
    if (_selectedText == null) return;

    if (_selectedText!.length > 4000) {
      AppSnackBar.showWarning(
        context,
        'Por favor, seleciona um texto menor (máx. 4000 caracteres) para não gastar muitos créditos.',
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final studyService =
          Provider.of<StudyQuizService>(context, listen: false);
      final quiz = await studyService.generateQuiz(
        title: 'Resumo (Excerto)',
        content: _selectedText!,
        questionCount: 3,
        difficulty: 'FACIL',
        sourceFileName: widget.fileName,
        sourceType: 'PDF_SELECTION',
      );

      if (!mounted) return;
      setState(() => _isLoading = false);

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => StudyQuizGameScreen(quiz: quiz),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      AppSnackBar.showError(context, 'Erro ao gerar resumo: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    return NeoScaffold(
      showGrid: false,
      bottomNavigationBar: const AppBottomNavBar(),
      appBar: NeoAppBar(title: widget.fileName),
      body: Stack(
        children: [
          if (widget.pdfBytes != null)
            SfPdfViewer.memory(
              widget.pdfBytes!,
              controller: _pdfViewerController,
              onTextSelectionChanged: _showSelectionMenu,
              canShowScrollHead: false,
            )
          else if (widget.pdfPath != null)
            SfPdfViewer.file(
              File(widget.pdfPath!),
              controller: _pdfViewerController,
              onTextSelectionChanged: _showSelectionMenu,
              canShowScrollHead: false,
            )
          else
            Center(
              child: Text(
                'Nenhum PDF selecionado.',
                style: TextStyle(color: nb.ink, fontWeight: FontWeight.w700),
              ),
            ),
          if (_isLoading)
            Container(
              color: Colors.black.withValues(alpha: 0.65),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: NeoCard(
                    padding: const EdgeInsets.all(28),
                    backgroundColor: nb.surface,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const LoadingLogo(size: 72),
                        const SizedBox(height: 18),
                        Text(
                          'A IA está a ler e a preparar o conteúdo...\nIsto pode demorar alguns segundos.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: nb.ink,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
