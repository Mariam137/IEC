import 'package:flutter/material.dart';

import '../theme/theme_extensions.dart';

/// Base rounded card surface used across StageLoop. Supports an optional
/// "elevated" look (slightly lighter surface, used for selected states).
class StageCard extends StatelessWidget {
  const StageCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.elevated = false,
    this.onTap,
    this.selected = false,
    this.borderColor,
    this.margin,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool elevated;
  final VoidCallback? onTap;
  final bool selected;
  final Color? borderColor;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final effectiveBorder = selected
        ? colors.primaryAccent
        : (borderColor ?? colors.border);

    final content = Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: elevated ? colors.elevatedSurface : colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: effectiveBorder, width: selected ? 1.6 : 1),
      ),
      child: child,
    );

    if (onTap == null) return content;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: content,
      ),
    );
  }
}
