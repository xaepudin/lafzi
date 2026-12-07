import 'package:flutter/material.dart';

/// Centers content inside a comfortable reading width on Web and desktop while
/// staying full-width on mobile screens.
class ReadingColumn extends StatelessWidget {
  const ReadingColumn({
    super.key,
    required this.child,
    this.maxWidth = defaultMaxWidth,
  });

  static const double defaultMaxWidth = 740;

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
