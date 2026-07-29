import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/theme/theme_extensions.dart';
import '../../../core/widgets/app_modal_sheet.dart';
import '../../../core/widgets/gradient_button.dart';
import '../../../core/widgets/stage_card.dart';
import 'camera_test_screen.dart';

/// Permission-preparation sheet shown before a session starts.
class PermissionSheet extends StatefulWidget {
  const PermissionSheet({super.key, required this.onStartSession});

  final VoidCallback onStartSession;

  static Future<void> show(
    BuildContext context, {
    required VoidCallback onStartSession,
  }) {
    return AppModalSheet.show(
      context: context,
      builder: (_) => PermissionSheet(onStartSession: onStartSession),
    );
  }

  @override
  State<PermissionSheet> createState() => _PermissionSheetState();
}

class _PermissionSheetState extends State<PermissionSheet> {
  PermissionStatus _cameraPermission = PermissionStatus.denied;
  PermissionStatus _microphonePermission = PermissionStatus.denied;
  bool _checkingPermissions = true;

  @override
  void initState() {
    super.initState();
    _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    setState(() {
      _checkingPermissions = true;
    });

    final cameraStatus = await Permission.camera.status;
    final micStatus = await Permission.microphone.status;

    setState(() {
      _cameraPermission = cameraStatus;
      _microphonePermission = micStatus;
      _checkingPermissions = false;
    });
  }

  Future<void> _requestPermissions() async {
    setState(() {
      _checkingPermissions = true;
    });

    final cameraStatus = await Permission.camera.request();
    final micStatus = await Permission.microphone.request();

    setState(() {
      _cameraPermission = cameraStatus;
      _microphonePermission = micStatus;
      _checkingPermissions = false;
    });
  }

  bool get _permissionsGranted {
    return _cameraPermission.isGranted && _microphonePermission.isGranted;
  }

  bool get _permissionsDenied {
    return _cameraPermission.isDenied || _microphonePermission.isDenied;
  }

  bool get _permissionsPermanentlyDenied {
    return _cameraPermission.isPermanentlyDenied ||
        _microphonePermission.isPermanentlyDenied;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppModalSheet(
      title: 'Before your session',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_checkingPermissions) ...[
            const Center(child: CircularProgressIndicator()),
          ] else ...[
            StageCard(
              child: Column(
                children: [
                  _PermissionItem(
                    icon: Icons.videocam_outlined,
                    title: 'Camera access',
                    status: _cameraPermission,
                    onRetry: () => _requestPermissions(),
                  ),
                  Divider(color: colors.border, height: 1),
                  _PermissionItem(
                    icon: Icons.mic_none_rounded,
                    title: 'Microphone access',
                    status: _microphonePermission,
                    onRetry: () => _requestPermissions(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            StageCard(
              elevated: true,
              child: Row(
                children: [
                  Icon(Icons.volume_off_rounded, color: colors.warning),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Quiet environment recommended',
                      style: TextStyle(
                        fontSize: 13,
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            if (_permissionsGranted) ...[
              SecondaryButton(
                label: 'Test camera and microphone',
                icon: Icons.tune_rounded,
                onPressed: () => _showCameraTestScreen(),
              ),
              const SizedBox(height: 12),
            ],
            if (_permissionsPermanentlyDenied) ...[
              Card(
                color: colors.danger.withValues(alpha: 0.1),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            color: colors.warning,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Access Required',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: colors.warning,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Camera and/or microphone access has been denied. Please enable access in Settings to continue.',
                        style: TextStyle(color: colors.textSecondary),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () => openAppSettings(),
                          icon: const Icon(Icons.settings),
                          label: const Text('Open Settings'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ] else if (_permissionsDenied) ...[
              ElevatedButton.icon(
                onPressed: _requestPermissions,
                icon: const Icon(Icons.lock_open_rounded),
                label: const Text('Grant Permissions'),
              ),
              const SizedBox(height: 12),
            ],
            if (_permissionsGranted) ...[
              GradientButton(
                label: 'Start session',
                icon: Icons.play_arrow_rounded,
                onPressed: () {
                  Navigator.of(context).pop();
                  widget.onStartSession();
                },
              ),
            ],
          ],
        ],
      ),
    );
  }

  void _showCameraTestScreen() {
    Navigator.of(context).pop(); // Close the modal
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => CameraTestScreen(
          onTestComplete: () {
            Navigator.of(context).pop(); // Close camera test
            widget.onStartSession(); // Start the session
          },
        ),
      ),
    );
  }
}

class _PermissionItem extends StatelessWidget {
  const _PermissionItem({
    required this.icon,
    required this.title,
    required this.status,
    required this.onRetry,
  });

  final IconData icon;
  final String title;
  final PermissionStatus status;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    Color iconColor;
    IconData statusIcon;
    String statusText;

    switch (status) {
      case PermissionStatus.granted:
        iconColor = colors.success;
        statusIcon = Icons.check_circle;
        statusText = 'Granted';
        break;
      case PermissionStatus.denied:
        iconColor = colors.warning;
        statusIcon = Icons.warning_amber_rounded;
        statusText = 'Denied';
        break;
      case PermissionStatus.permanentlyDenied:
        iconColor = colors.danger;
        statusIcon = Icons.block_rounded;
        statusText = 'Permanently denied';
        break;
      case PermissionStatus.limited:
        iconColor = colors.warning;
        statusIcon = Icons.warning_amber_rounded;
        statusText = 'Limited';
        break;
      case PermissionStatus.restricted:
        iconColor = colors.warning;
        statusIcon = Icons.warning_amber_rounded;
        statusText = 'Restricted';
        break;
      case PermissionStatus.provisional:
        iconColor = colors.warning;
        statusIcon = Icons.warning_amber_rounded;
        statusText = 'Provisional';
        break;
    }

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: colors.textSecondary),
      title: Text(title),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            statusText,
            style: TextStyle(color: iconColor, fontWeight: FontWeight.w500),
          ),
          const SizedBox(width: 8),
          Icon(statusIcon, color: iconColor),
          if (status.isDenied || status.isPermanentlyDenied) ...[
            const SizedBox(width: 8),
            IconButton(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              tooltip: 'Retry',
              visualDensity: VisualDensity.compact,
            ),
          ],
        ],
      ),
    );
  }
}
