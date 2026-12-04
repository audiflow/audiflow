import 'package:audiflow_ui/audiflow_ui.dart';
import 'package:flutter/material.dart';

/// Centers [child] when it fits and scrolls it when it does not, so large
/// text and small screens never overflow.
class ScrollingPage extends StatelessWidget {
  const ScrollingPage({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: Spacing.xl,
          vertical: Spacing.md,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: constraints.maxHeight - 2 * Spacing.md,
          ),
          child: Center(child: child),
        ),
      ),
    );
  }
}
