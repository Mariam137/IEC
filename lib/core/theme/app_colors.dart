import 'package:flutter/material.dart';

/// Central color system for StageLoop, exposed as a [ThemeExtension] so
/// every widget can read `Theme.of(context).extension<AppColors>()!`
/// regardless of whether dark or light mode is active.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.secondaryBackground,
    required this.surface,
    required this.elevatedSurface,
    required this.primaryAccent,
    required this.secondaryAccent,
    required this.success,
    required this.warning,
    required this.danger,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.border,
    required this.primaryGradient,
    required this.breakpointGradient,
  });

  final Color background;
  final Color secondaryBackground;
  final Color surface;
  final Color elevatedSurface;
  final Color primaryAccent;
  final Color secondaryAccent;
  final Color success;
  final Color warning;
  final Color danger;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color border;
  final LinearGradient primaryGradient;
  final LinearGradient breakpointGradient;

  static const AppColors dark = AppColors(
    background: Color(0xFF080D1A),
    secondaryBackground: Color(0xFF0E1629),
    surface: Color(0xFF141E33),
    elevatedSurface: Color(0xFF1A2740),
    primaryAccent: Color(0xFF7B61FF),
    secondaryAccent: Color(0xFF26C6DA),
    success: Color(0xFF34D399),
    warning: Color(0xFFFBBF24),
    danger: Color(0xFFFB7185),
    textPrimary: Color(0xFFF8FAFC),
    textSecondary: Color(0xFFA7B3C7),
    textMuted: Color(0xFF718096),
    border: Color(0x1FFFFFFF),
    primaryGradient: LinearGradient(
      colors: [Color(0xFF7B61FF), Color(0xFF26C6DA)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    breakpointGradient: LinearGradient(
      colors: [Color(0xFFFB7185), Color(0xFFFBBF24)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
  );

  static const AppColors light = AppColors(
    background: Color(0xFFF5F7FB),
    secondaryBackground: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    elevatedSurface: Color(0xFFEFF2F8),
    primaryAccent: Color(0xFF7B61FF),
    secondaryAccent: Color(0xFF0E93A8),
    success: Color(0xFF0F9D6C),
    warning: Color(0xFFB4790A),
    danger: Color(0xFFD1435C),
    textPrimary: Color(0xFF101828),
    textSecondary: Color(0xFF475467),
    textMuted: Color(0xFF667085),
    border: Color(0x1F101828),
    primaryGradient: LinearGradient(
      colors: [Color(0xFF7B61FF), Color(0xFF26C6DA)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    breakpointGradient: LinearGradient(
      colors: [Color(0xFFFB7185), Color(0xFFFBBF24)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
  );

  @override
  AppColors copyWith({
    Color? background,
    Color? secondaryBackground,
    Color? surface,
    Color? elevatedSurface,
    Color? primaryAccent,
    Color? secondaryAccent,
    Color? success,
    Color? warning,
    Color? danger,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? border,
    LinearGradient? primaryGradient,
    LinearGradient? breakpointGradient,
  }) {
    return AppColors(
      background: background ?? this.background,
      secondaryBackground: secondaryBackground ?? this.secondaryBackground,
      surface: surface ?? this.surface,
      elevatedSurface: elevatedSurface ?? this.elevatedSurface,
      primaryAccent: primaryAccent ?? this.primaryAccent,
      secondaryAccent: secondaryAccent ?? this.secondaryAccent,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      border: border ?? this.border,
      primaryGradient: primaryGradient ?? this.primaryGradient,
      breakpointGradient: breakpointGradient ?? this.breakpointGradient,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      background: Color.lerp(background, other.background, t)!,
      secondaryBackground: Color.lerp(
        secondaryBackground,
        other.secondaryBackground,
        t,
      )!,
      surface: Color.lerp(surface, other.surface, t)!,
      elevatedSurface: Color.lerp(elevatedSurface, other.elevatedSurface, t)!,
      primaryAccent: Color.lerp(primaryAccent, other.primaryAccent, t)!,
      secondaryAccent: Color.lerp(secondaryAccent, other.secondaryAccent, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      border: Color.lerp(border, other.border, t)!,
      primaryGradient: LinearGradient.lerp(
        primaryGradient,
        other.primaryGradient,
        t,
      )!,
      breakpointGradient: LinearGradient.lerp(
        breakpointGradient,
        other.breakpointGradient,
        t,
      )!,
    );
  }
}
