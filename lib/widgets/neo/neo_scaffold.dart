import 'package:flutter/material.dart';
import '../../theme/neo_brutal_theme.dart';

/// Fundo quadriculado sutil característico do estilo Neo-Brutalista Editorial.
class NeoGridBackground extends StatelessWidget {
  final Widget child;
  final double cellSize;

  const NeoGridBackground({
    super.key,
    required this.child,
    this.cellSize = 24,
  });

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    return DecoratedBox(
      decoration: BoxDecoration(color: nb.background),
      child: CustomPaint(
        painter: _GridPainter(lineColor: nb.gridLine, cellSize: cellSize),
        child: child,
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  final Color lineColor;
  final double cellSize;

  const _GridPainter({required this.lineColor, required this.cellSize});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = 1;

    for (double x = 0; x <= size.width; x += cellSize) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y <= size.height; y += cellSize) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_GridPainter oldDelegate) =>
      oldDelegate.lineColor != lineColor || oldDelegate.cellSize != cellSize;
}

/// Scaffold padrão do app com fundo editorial quadriculado e suporte a AppBar.
class NeoScaffold extends StatelessWidget {
  final PreferredSizeWidget? appBar;
  final Widget body;
  final Widget? bottomNavigationBar;
  final Widget? floatingActionButton;
  final FloatingActionButtonLocation? floatingActionButtonLocation;
  final bool showGrid;

  const NeoScaffold({
    super.key,
    this.appBar,
    required this.body,
    this.bottomNavigationBar,
    this.floatingActionButton,
    this.floatingActionButtonLocation,
    this.showGrid = true,
  });

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final content = showGrid ? NeoGridBackground(child: body) : body;
    return Scaffold(
      backgroundColor: nb.background,
      appBar: appBar,
      body: content,
      bottomNavigationBar: bottomNavigationBar,
      floatingActionButton: floatingActionButton,
      floatingActionButtonLocation: floatingActionButtonLocation,
    );
  }
}

/// AppBar limpo com botão voltar em pílula tátil e sem truncamentos visuais.
class NeoAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String? title;
  final Widget? titleWidget;
  final List<Widget>? actions;
  final bool showBack;
  final VoidCallback? onBack;
  final PreferredSizeWidget? bottom;

  const NeoAppBar({
    super.key,
    this.title,
    this.titleWidget,
    this.actions,
    this.showBack = true,
    this.onBack,
    this.bottom,
  });

  @override
  Size get preferredSize => Size.fromHeight(
        kToolbarHeight + 4 + (bottom?.preferredSize.height ?? 0),
      );

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final canPop = Navigator.of(context).canPop();

    return AppBar(
      backgroundColor: nb.background,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      automaticallyImplyLeading: false,
      titleSpacing: showBack && canPop ? 8 : 16,
      leading: (showBack && canPop)
          ? Padding(
              padding: const EdgeInsets.only(left: 12, top: 8, bottom: 8),
              child: Semantics(
                button: true,
                label: 'Voltar',
                onTap: onBack ?? () => Navigator.of(context).maybePop(),
                child: Tooltip(
                  message: 'Voltar',
                  child: ExcludeSemantics(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: onBack ?? () => Navigator.of(context).maybePop(),
                      child: Container(
                        decoration: BoxDecoration(
                          color: nb.surface,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: nb.border, width: 1.8),
                          boxShadow: nb.pillShadow(),
                        ),
                        child: Icon(
                          Icons.arrow_back_rounded,
                          color: nb.ink,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            )
          : null,
      title: titleWidget ??
          (title != null
              ? Semantics(
                  header: true,
                  child: Text(
                    title!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: nb.ink,
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.3,
                    ),
                  ),
                )
              : null),
      actions: actions != null
          ? [...actions!, const SizedBox(width: 12)]
          : null,
      bottom: bottom,
    );
  }
}
