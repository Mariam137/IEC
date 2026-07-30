import 'package:flutter/material.dart';

import '../../../core/theme/theme_extensions.dart';
import '../../../providers/live_feedback_provider.dart';

/// Pulsing recording indicator dot used in the top status bar.
class RecordingDot extends StatefulWidget {
  const RecordingDot({super.key, this.reducedMotion = false});

  final bool reducedMotion;

  @override
  State<RecordingDot> createState() => _RecordingDotState();
}

class _RecordingDotState extends State<RecordingDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    if (widget.reducedMotion) {
      return CircleBorderDot(color: colors.danger);
    }
    return FadeTransition(
      opacity: Tween(begin: 0.4, end: 1.0).animate(_controller),
      child: CircleBorderDot(color: colors.danger),
    );
  }
}

class CircleBorderDot extends StatelessWidget {
  const CircleBorderDot({super.key, required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

/// The single coaching surface used for every non-blocking live feedback item.
class LiveFeedbackCard extends StatelessWidget {
  const LiveFeedbackCard({super.key, required this.item});

  final LiveFeedbackItem item;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final Color accent;
    final IconData icon;

    switch (item.kind) {
      case LiveFeedbackKind.warning:
        accent = colors.danger;
        icon = Icons.warning_amber_rounded;
      case LiveFeedbackKind.posture:
        accent = colors.warning;
        icon = Icons.self_improvement_rounded;
      case LiveFeedbackKind.eyeContact:
        accent = colors.warning;
        icon = Icons.remove_red_eye_outlined;
      case LiveFeedbackKind.movement:
        accent = colors.warning;
        icon = Icons.pan_tool_alt_rounded;
      case LiveFeedbackKind.coaching:
        accent = colors.primaryAccent;
        icon = Icons.tips_and_updates_rounded;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: colors.elevatedSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.5)),
        boxShadow: [
          BoxShadow(color: accent.withValues(alpha: 0.15), blurRadius: 16),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: accent),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              item.message,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: colors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Small self-view camera preview card shown in the corner of the main
/// video area.
class UserPreviewCard extends StatelessWidget {
  const UserPreviewCard({super.key, required this.cameraOn});

  final bool cameraOn;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      width: 84,
      height: 108,
      decoration: BoxDecoration(
        color: colors.elevatedSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.border),
      ),
      child: Icon(
        cameraOn ? Icons.person_rounded : Icons.videocam_off_rounded,
        color: colors.textMuted,
      ),
    );
  }
}

/// Bottom control button (mute, camera, pause, etc.) with a visible active
/// state so every tap gives clear feedback.
class SessionControlButton extends StatelessWidget {
  const SessionControlButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final bg = danger
        ? colors.danger
        : (active ? colors.primaryAccent : colors.elevatedSurface);
    final fg = danger || active ? Colors.white : colors.textSecondary;

    return Semantics(
      button: true,
      label: label,
      selected: active,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
              child: Icon(icon, color: fg, size: 22),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(fontSize: 10.5, color: colors.textMuted),
          ),
        ],
      ),
    );
  }
}
