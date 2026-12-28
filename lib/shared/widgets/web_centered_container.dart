import 'package:flutter/material.dart';

/// Constrains a full page (`Scaffold`, `AppBar`, `TabBar`, and body) into a
/// clean, centered desktop column with a crisp card surface on wide web
/// screens, while leaving mobile viewports (< [breakpoint]) completely untouched.
class WebPageFrame extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  final double breakpoint;
  final Color canvasColor;
  final bool cardDecoration;
  final EdgeInsetsGeometry webPadding;

  const WebPageFrame({
    super.key,
    required this.child,
    this.maxWidth = 720,
    this.breakpoint = 780,
    this.canvasColor = const Color(0xFFF6F7F9),
    this.cardDecoration = true,
    this.webPadding = const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.of(context).size.width;
        if (availableWidth < breakpoint) {
          return child;
        }

        final framed = ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: cardDecoration
              ? DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: child,
                  ),
                )
              : child,
        );

        return ColoredBox(
          color: canvasColor,
          child: Center(
            child: Padding(
              padding: webPadding,
              child: framed,
            ),
          ),
        );
      },
    );
  }
}
