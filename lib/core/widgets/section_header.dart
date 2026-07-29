import 'package:flutter/material.dart';

import '../theme/theme_extensions.dart';

/// Standard section title + optional trailing action used across the app
/// (e.g. Home's "Quick practice" heading with a "See all" link).
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailingLabel,
    this.onTrailingTap,
  });

  final String title;
  final String? subtitle;
  final String? trailingLabel;
  final VoidCallback? onTrailingTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: TextStyle(fontSize: 13, color: colors.textMuted),
                ),
              ],
            ],
          ),
        ),
        if (trailingLabel != null)
          Semantics(
            button: true,
            label: trailingLabel,
            child: TextButton(
              onPressed: onTrailingTap,
              child: Text(trailingLabel!),
            ),
          ),
      ],
    );
  }
}
