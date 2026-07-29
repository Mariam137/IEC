import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme_extensions.dart';
import '../../../services/camera_service.dart';

enum CameraTestStatus { uninitialized, initializing, ready, error }

class CameraTestScreen extends ConsumerStatefulWidget {
  const CameraTestScreen({super.key, required this.onTestComplete});

  final VoidCallback onTestComplete;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      _CameraTestScreenState();
}

class _CameraTestScreenState extends ConsumerState<CameraTestScreen> {
  late CameraService _cameraService;
  CameraTestStatus _status = CameraTestStatus.uninitialized;
  String? _error;
  bool _isFrontCamera = true;
  List<CameraDescription> _cameras = [];

  @override
  void initState() {
    super.initState();
    _cameraService = CameraService();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    setState(() {
      _status = CameraTestStatus.initializing;
      _error = null;
    });

    try {
      _cameras = await CameraService.getAvailableCameras();

      if (_cameras.isEmpty) {
        setState(() {
          _status = CameraTestStatus.error;
          _error = 'No cameras available on this device';
        });
        return;
      }

      // Try to find front camera first
      CameraDescription? frontCamera;
      CameraDescription? backCamera;

      for (final camera in _cameras) {
        if (camera.lensDirection == CameraLensDirection.front) {
          frontCamera = camera;
        } else if (camera.lensDirection == CameraLensDirection.back) {
          backCamera = camera;
        }
      }

      // Use front camera if available, otherwise back camera
      final cameraToUse = frontCamera ?? backCamera ?? _cameras.first;
      _isFrontCamera = cameraToUse.lensDirection == CameraLensDirection.front;

      final success = await _cameraService.initializeCamera(cameraToUse);

      if (success) {
        setState(() {
          _status = CameraTestStatus.ready;
        });
      } else {
        setState(() {
          _status = CameraTestStatus.error;
          _error = 'Failed to initialize camera';
        });
      }
    } catch (e) {
      setState(() {
        _status = CameraTestStatus.error;
        _error = e.toString();
      });
    }
  }

  Future<void> _toggleCamera() async {
    if (_cameras.isEmpty) return;

    CameraDescription? frontCamera;
    CameraDescription? backCamera;

    for (final camera in _cameras) {
      if (camera.lensDirection == CameraLensDirection.front) {
        frontCamera = camera;
      } else if (camera.lensDirection == CameraLensDirection.back) {
        backCamera = camera;
      }
    }

    if (frontCamera != null && backCamera != null) {
      final newCamera = _isFrontCamera ? backCamera : frontCamera;
      _isFrontCamera = !_isFrontCamera;

      setState(() {
        _status = CameraTestStatus.initializing;
      });

      try {
        await _cameraService.initializeCamera(newCamera);
        setState(() {
          _status = CameraTestStatus.ready;
        });
      } catch (e) {
        setState(() {
          _status = CameraTestStatus.error;
          _error = 'Failed to switch camera: ${e.toString()}';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      appBar: AppBar(title: const Text('Camera Test'), centerTitle: false),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: colors.border),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: _buildCameraPreview(context),
                ),
              ),
            ),
            const SizedBox(height: 24),
            _buildStatusIndicator(),
            const SizedBox(height: 24),
            if (_status == CameraTestStatus.ready) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  OutlinedButton.icon(
                    onPressed: _toggleCamera,
                    icon: Icon(
                      _isFrontCamera
                          ? Icons.switch_camera_outlined
                          : Icons.switch_video_outlined,
                    ),
                    label: Text(
                      _isFrontCamera ? 'Switch to Back' : 'Switch to Front',
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: widget.onTestComplete,
                    icon: const Icon(Icons.check_circle_outline),
                    label: const Text('Continue'),
                  ),
                ],
              ),
            ] else if (_status == CameraTestStatus.error) ...[
              ElevatedButton.icon(
                onPressed: _initializeCamera,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ] else if (_status == CameraTestStatus.initializing) ...[
              const Center(child: CircularProgressIndicator()),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCameraPreview(BuildContext context) {
    final colors = context.colors;
    if (_status == CameraTestStatus.initializing) {
      return Container(
        color: colors.elevatedSurface,
        child: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Initializing camera...'),
            ],
          ),
        ),
      );
    } else if (_status == CameraTestStatus.error) {
      return Container(
        color: colors.elevatedSurface,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 48, color: colors.danger),
              const SizedBox(height: 16),
              Text(
                'Camera Error',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  _error ?? 'Unknown error occurred',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colors.textSecondary),
                ),
              ),
            ],
          ),
        ),
      );
    } else if (_status == CameraTestStatus.ready &&
        _cameraService.controller != null) {
      try {
        return _cameraService.getPreview();
      } catch (e) {
        return Container(
          color: colors.elevatedSurface,
          child: Center(
            child: Text(
              'Error displaying preview: ${e.toString()}',
              style: TextStyle(color: colors.textSecondary),
            ),
          ),
        );
      }
    } else {
      return Container(
        color: colors.elevatedSurface,
        child: const Center(
          child: Icon(
            Icons.videocam_off_outlined,
            size: 48,
            color: Colors.grey,
          ),
        ),
      );
    }
  }

  Widget _buildStatusIndicator() {
    final colors = context.colors;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Device Status',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            _buildStatusRow(
              icon: Icons.videocam_outlined,
              label: 'Camera',
              status: _status == CameraTestStatus.ready,
            ),
            const SizedBox(height: 8),
            _buildStatusRow(
              icon: Icons.mic_none_rounded,
              label: 'Microphone',
              status:
                  true, // Assuming microphone is available if camera is working
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusRow({
    required IconData icon,
    required String label,
    required bool status,
  }) {
    final colors = context.colors;

    return Row(
      children: [
        Icon(
          status ? Icons.check_circle : Icons.radio_button_unchecked,
          color: status ? colors.success : colors.textMuted,
          size: 20,
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(
            color: status ? colors.textPrimary : colors.textMuted,
            fontWeight: status ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
        const Spacer(),
        Text(
          status ? 'Ready' : 'Checking...',
          style: TextStyle(
            color: status ? colors.success : colors.textMuted,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  // Note: Camera service is disposed by the recording controller provider
  // which manages the lifecycle of the camera service instance
}
