import 'dart:io';
import 'package:flutter/foundation.dart' show Uint8List, kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import '../../providers/core/auth_provider.dart';
import '../../providers/study/study_quiz_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../utils/snackbar_utils.dart';
import '../../widgets/core/app_bottom_nav_bar.dart';
import '../../widgets/core/loading_logo.dart';
import '../../widgets/neo/neo_widgets.dart';
import './study_guide_screen.dart';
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
  static const int _maxSelectionChars = 15000;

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
        final screenSize = MediaQuery.of(context).size;
        double top = details.globalSelectedRegion!.top - 64;
        if (top < kToolbarHeight + 20) {
          top = details.globalSelectedRegion!.bottom + 10;
        }
        final maxLeft = (screenSize.width - 250).clamp(12.0, double.infinity);

        return Positioned(
          top: top,
          left: details.globalSelectedRegion!.left.clamp(12.0, maxLeft),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: screenSize.width - 24),
            child: Material(
              color: Colors.transparent,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: nb.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: nb.border, width: 2),
                  boxShadow: nb.cardShadow(),
                ),
                child: Wrap(
                  spacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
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
                        _generateFromSelection(isSummary: false);
                      },
                    ),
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
                        _generateFromSelection(isSummary: true);
                      },
                    ),
                  ],
                ),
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

  Future<void> _generateFromSelection({required bool isSummary}) async {
    final text = _selectedText?.trim();
    if (text == null || text.isEmpty) return;

    if (text.length > _maxSelectionChars) {
      AppSnackBar.showWarning(
        context,
        'Seleciona um excerto até $_maxSelectionChars caracteres ou usa "Quiz IA" no topo para processar o PDF completo.',
      );
      return;
    }

    final auth = context.read<AuthProvider>();
    final study = context.read<StudyQuizProvider>();
    final cleanTopic = widget.fileName.replaceAll(RegExp(r'\.pdf$', caseSensitive: false), '');

    setState(() => _isLoading = true);

    try {
      final quiz = await study.generateQuiz(
        title: isSummary ? 'Resumo: $cleanTopic' : 'Quiz (Excerto): $cleanTopic',
        content: text,
        questionCount: 5,
        difficulty: isSummary ? 'FÁCIL' : 'MÉDIO',
        topic: cleanTopic,
        sourceFileName: widget.fileName,
        sourceType: 'PDF_SELECTION',
        authProvider: auth,
      );

      if (!mounted) return;
      setState(() => _isLoading = false);

      if (quiz == null) {
        AppSnackBar.showError(
          context,
          study.error ?? 'Não foi possível gerar conteúdo a partir do excerto.',
        );
        return;
      }

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => isSummary
              ? StudyGuideScreen(quiz: quiz)
              : StudyQuizGameScreen(quiz: quiz),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      AppSnackBar.showError(context, 'Erro ao processar excerto: $e');
    }
  }

  Future<void> _generateFromFullPdf() async {
    Uint8List? bytes = widget.pdfBytes;
    if (bytes == null && !kIsWeb && widget.pdfPath != null) {
      final file = File(widget.pdfPath!);
      if (await file.exists()) {
        bytes = await file.readAsBytes();
      }
    }

    if (bytes == null || bytes.isEmpty) {
      if (mounted) {
        AppSnackBar.showError(
          context,
          'Não foi possível ler o ficheiro PDF para envio.',
        );
      }
      return;
    }

    if (bytes.length > 25 * 1024 * 1024) {
      if (mounted) {
        AppSnackBar.showWarning(
          context,
          'O PDF ultrapassa o limite de 25 MB do servidor.',
        );
      }
      return;
    }

    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    final study = context.read<StudyQuizProvider>();
    final cleanTopic = widget.fileName.replaceAll(RegExp(r'\.pdf$', caseSensitive: false), '');

    setState(() => _isLoading = true);

    try {
      final quiz = await study.generateQuizFromPdf(
        fileBytes: bytes,
        fileName: widget.fileName,
        title: 'Estudo: $cleanTopic',
        questionCount: 10,
        difficulty: 'MÉDIO',
        topic: cleanTopic,
        authProvider: auth,
      );

      if (!mounted) return;
      setState(() => _isLoading = false);

      if (quiz == null) {
        AppSnackBar.showError(
          context,
          study.error ?? 'Não foi possível gerar o estudo do PDF.',
        );
        return;
      }

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => StudyGuideScreen(quiz: quiz),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      AppSnackBar.showError(context, 'Erro ao enviar PDF: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final canUploadFullPdf = widget.pdfBytes != null || (!kIsWeb && widget.pdfPath != null);

    return NeoScaffold(
      showGrid: false,
      bottomNavigationBar: const AppBottomNavBar(),
      appBar: NeoAppBar(
        title: widget.fileName,
        actions: [
          if (canUploadFullPdf)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: NeoPill(
                label: 'Quiz IA',
                icon: Icons.auto_awesome_rounded,
                backgroundColor: AppColors.accentPink,
                textColor: Colors.white,
                iconColor: Colors.white,
                onTap: _isLoading ? null : _generateFromFullPdf,
              ),
            ),
        ],
      ),
      body: Stack(
        children: [
          if (widget.pdfBytes != null)
            SfPdfViewer.memory(
              widget.pdfBytes!,
              controller: _pdfViewerController,
              onTextSelectionChanged: _showSelectionMenu,
              canShowScrollHead: false,
            )
          else if (!kIsWeb && widget.pdfPath != null)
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
                          'Preparando conteúdo do PDF...\nAguarde alguns segundos.',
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
