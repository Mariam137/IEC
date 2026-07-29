import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/theme/theme_extensions.dart';

/// Small dialog simulating a camera/microphone test: shows a placeholder
/// preview and an animated microphone level, then reports "ready" status.
class DeviceTestDialog extends StatefulWidget {
  const DeviceTestDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog(
      context: context,
      builder: (_) => const DeviceTestDialog(),
    );
  }

  @override
  State<DeviceTestDialog> createState() => _DeviceTestDialogState();
}

class _DeviceTestDialogState extends State<DeviceTestDialog> {
  final _random = Random();
  double _level = 0.2;
  Timer? _timer;
  bool _cameraReady = false;
  bool _micReady = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 220), (_) {
      setState(() => _level = 0.15 + _random.nextDouble() * 0.75);
    });
    Timer(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _cameraReady = true);
    });
    Timer(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => _micReady = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AlertDialog(
      title: const Text('Testing your devices'),
      content: SizedBox(
        width: 300,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AspectRatio(
              aspectRatio: 16 / 10,
              child: Container(
                decoration: BoxDecoration(
                  color: colors.elevatedSurface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: colors.border),
                ),
                child: Icon(
                  Icons.videocam_rounded,
                  size: 36,
                  color: colors.textMuted,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: List.generate(18, (index) {
                final active = index / 18 < _level;
                return Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 1.5),
                    height: 6 + (active ? 16 : 4),
                    decoration: BoxDecoration(
                      color: active ? colors.secondaryAccent : colors.border,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 18),
            _statusRow(context, 'Camera ready', _cameraReady),
            const SizedBox(height: 8),
            _statusRow(context, 'Microphone ready', _micReady),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Done'),
        ),
      ],
    );
  }

  Widget _statusRow(BuildContext context, String label, bool ready) {
    final colors = context.colors;
    return Row(
      children: [
        Icon(
          ready ? Icons.check_circle_rounded : Icons.hourglass_top_rounded,
          size: 18,
          color: ready ? colors.success : colors.textMuted,
        ),
        const SizedBox(width: 8),
        Text(
          ready ? label : 'Checking...',
          style: TextStyle(
            fontSize: 13,
            color: ready ? colors.textPrimary : colors.textMuted,
            fontWeight: ready ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ],
    );
  }
}
