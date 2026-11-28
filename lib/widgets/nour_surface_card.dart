import 'package:flutter/material.dart';
import 'package:nour/nour_theme.dart';

class NourSurfaceCard extends StatelessWidget {
  const NourSurfaceCard({
    super.key,
    required this.child,
    this.horizontalPadding,
    this.verticalPadding = 24,
    this.bottomPadding,
    this.showShadow = true,
    this.uniformPadding,
  });

  final Widget child;
  final double? horizontalPadding;
  final double verticalPadding;
  final double? bottomPadding;
  final bool showShadow;
  final double? uniformPadding;

  @override
  Widget build(BuildContext context) {
    final horizontal =
        horizontalPadding ?? (MediaQuery.sizeOf(context).width < 380 ? 20 : 28);

    return Container(
      width: double.infinity,
      padding: uniformPadding != null
          ? EdgeInsets.all(uniformPadding!)
          : EdgeInsets.fromLTRB(
              horizontal,
              verticalPadding,
              horizontal,
              bottomPadding ?? 24,
            ),
      decoration: BoxDecoration(
        color: NourColors.decorationFill.withValues(alpha: 0.075),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: NourColors.decoration.withValues(alpha: 0.22),
          width: 1.2,
        ),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: NourColors.black.withValues(alpha: 0.08),
                  blurRadius: 32,
                  offset: const Offset(0, 14),
                ),
              ]
            : const [],
      ),
      child: child,
    );
  }
}
