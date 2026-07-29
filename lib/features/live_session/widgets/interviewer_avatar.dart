import 'package:flutter/material.dart';

import '../../../core/theme/theme_extensions.dart';

/// Simple AI interviewer avatar built from shapes and gradients, plus a
/// subtle animated audio waveform to suggest the interviewer is speaking.
class InterviewerAvatar extends StatefulWidget {
  const InterviewerAvatar({
    super.key,
    this.speaking = true,
    this.reducedMotion = false,
  });

  final bool speaking;
  final bool reducedMotion;

  @override
  State<InterviewerAvatar> createState() => _InterviewerAvatarState();
}

class _InterviewerAvatarState extends State<InterviewerAvatar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    if (widget.speaking && !widget.reducedMotion) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant InterviewerAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.speaking && !widget.reducedMotion) {
      _controller.repeat(reverse: true);
    } else {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 96,
          height: 96,
          decoration: BoxDecoration(
            gradient: colors.primaryGradient,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: colors.primaryAccent.withValues(alpha: 0.35),
                blurRadius: 30,
              ),
            ],
          ),
          child: const Icon(
            Icons.smart_toy_rounded,
            color: Colors.white,
            size: 44,
          ),
        ),
        const SizedBox(height: 18),
        SizedBox(
          height: 28,
          width: 120,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(9, (index) {
                  final base = 6.0 + (index.isEven ? 8 : 14);
                  final animated = widget.speaking && !widget.reducedMotion
                      ? base + (_controller.value * (index.isOdd ? 10 : 4))
                      : base;
                  return Container(
                    width: 4,
                    height: animated,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: colors.secondaryAccent,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  );
                }),
              );
            },
          ),
        ),
      ],
    );
  }
}
