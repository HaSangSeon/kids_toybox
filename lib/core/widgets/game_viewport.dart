import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Keeps controls reachable in short windows while preserving bounded Expanded
/// layouts. Tall phones/tablets retain their normal full-height layout.
class GameViewport extends StatelessWidget {
  const GameViewport({super.key, required this.child, required this.minHeight});
  final Widget child;
  final double minHeight;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      child: SizedBox(
        width: constraints.maxWidth,
        height: math.max(minHeight, constraints.maxHeight),
        child: child,
      ),
    ),
  );
}
