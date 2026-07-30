import 'dart:async';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:path_provider/path_provider.dart';

import 'posture_analyzer.dart';

class CameraService {
  CameraController? _controller;
  XFile? _videoFile;
  bool _isRecording = false;
  bool _isInitialized = false;
  final PoseDetector _poseDetector = PoseDetector(
    options: PoseDetectorOptions(mode: PoseDetectionMode.stream),
  );
  final PostureAnalyzer _postureAnalyzer = PostureAnalyzer();
  final ValueNotifier<PostureMetrics> postureMetrics = ValueNotifier(
    const PostureMetrics.noPose(),
  );

  /// Prevents camera frames from queuing while ML Kit processes the current one.
  bool isProcessingFrame = false;
  DateTime? _lastProcessedFrame;
  static const _minimumFrameInterval = Duration(milliseconds: 100);

  static const _orientations = <DeviceOrientation, int>{
    DeviceOrientation.portraitUp: 0,
    DeviceOrientation.landscapeLeft: 90,
    DeviceOrientation.portraitDown: 180,
    DeviceOrientation.landscapeRight: 270,
  };

  CameraController? get controller => _controller;
  bool get isRecording => _isRecording;
  bool get isInitialized => _isInitialized;
  String? get videoPath => _videoFile?.path;

  /// Get available cameras
  static Future<List<CameraDescription>> getAvailableCameras() async {
    return await availableCameras();
  }

  /// Initialize the camera
  Future<bool> initializeCamera(CameraDescription camera) async {
    try {
      await _stopImageStream();
      await _controller?.dispose();

      _controller = CameraController(
        camera,
        ResolutionPreset.medium,
        enableAudio: true, // Enable audio recording
        imageFormatGroup: Platform.isAndroid
            ? ImageFormatGroup.nv21
            : Platform.isIOS
            ? ImageFormatGroup.bgra8888
            : ImageFormatGroup.yuv420,
      );

      await _controller!.initialize();
      _isInitialized = true;
      await _startPoseAnalysis();
      return true;
    } catch (e) {
      _isInitialized = false;
      return false;
    }
  }

  /// Start recording video
  Future<String?> startRecording() async {
    if (_controller == null || !_controller!.value.isInitialized) {
      throw Exception("Camera is not initialized");
    }

    if (_isRecording) {
      throw Exception("Already recording");
    }

    try {
      final Directory extDir = await getApplicationDocumentsDirectory();
      final String dirPath = '${extDir.path}/stageloop/sessions';
      await Directory(dirPath).create(recursive: true);

      final String timeStamp = DateTime.now().millisecondsSinceEpoch.toString();
      final String filePath = '$dirPath/recording_$timeStamp.mp4';

      _videoFile = XFile(
        filePath,
      ); // Store the file path before starting recording
      await _controller!.startVideoRecording();
      _isRecording = true;

      return filePath;
    } catch (e) {
      _isRecording = false;
      rethrow;
    }
  }

  /// Stop recording video
  Future<XFile> stopRecording() async {
    if (!_isRecording) {
      throw Exception("Not recording");
    }

    if (_controller == null) {
      throw Exception("Camera is not initialized");
    }

    try {
      await _controller!.stopVideoRecording();
      _isRecording = false;
      // Return the stored video file
      if (_videoFile != null) {
        final XFile file = _videoFile!;
        _videoFile = null; // Clear the reference after returning
        return file;
      } else {
        throw Exception("No video file was recorded");
      }
    } catch (e) {
      _isRecording = false;
      rethrow;
    }
  }

  /// Toggle camera (front/back)
  Future<void> toggleCamera(
    CameraDescription frontCamera,
    CameraDescription backCamera,
  ) async {
    if (_controller == null) return;

    final CameraDescription newCamera = _controller!.description == frontCamera
        ? backCamera
        : frontCamera;

    await initializeCamera(newCamera);
  }

  /// Check if camera is facing user (front camera)
  bool get isFrontFacing {
    return _controller?.description.lensDirection == CameraLensDirection.front;
  }

  /// Pause recording (if supported)
  Future<void> pauseRecording() async {
    if (!_isRecording) return;

    // Note: Camera plugin doesn't support pausing recording directly
    // We'll implement this at the session level
  }

  /// Resume recording (if supported)
  Future<void> resumeRecording() async {
    if (!_isRecording) return;

    // Note: Camera plugin doesn't support resuming recording directly
    // We'll implement this at the session level
  }

  Future<void> _startPoseAnalysis() async {
    final controller = _controller;
    if (controller == null ||
        !controller.value.isInitialized ||
        controller.value.isStreamingImages ||
        (!Platform.isAndroid && !Platform.isIOS)) {
      return;
    }

    _postureAnalyzer.resetTracking();
    postureMetrics.value = const PostureMetrics.noPose();
    await controller.startImageStream((image) {
      final now = DateTime.now();
      final previousFrame = _lastProcessedFrame;
      if (isProcessingFrame ||
          (previousFrame != null &&
              now.difference(previousFrame) < _minimumFrameInterval)) {
        return;
      }
      _lastProcessedFrame = now;
      unawaited(_processCameraImage(image, now));
    });
  }

  Future<void> _processCameraImage(
    CameraImage image,
    DateTime timestamp,
  ) async {
    if (isProcessingFrame) return;
    isProcessingFrame = true;

    try {
      final inputImage = _inputImageFromCameraImage(image);
      if (inputImage == null) return;

      final poses = await _poseDetector.processImage(inputImage);
      if (poses.isEmpty) {
        postureMetrics.value = const PostureMetrics.noPose();
        return;
      }

      postureMetrics.value = _postureAnalyzer.analyze(
        poses.first,
        timestamp: timestamp,
      );
    } catch (_) {
      // A malformed or unsupported frame should not stop the camera stream.
      postureMetrics.value = const PostureMetrics.noPose();
    } finally {
      isProcessingFrame = false;
    }
  }

  InputImage? _inputImageFromCameraImage(CameraImage image) {
    final controller = _controller;
    if (controller == null) return null;

    final camera = controller.description;
    final sensorOrientation = camera.sensorOrientation;
    InputImageRotation? rotation;

    if (Platform.isIOS) {
      rotation = InputImageRotationValue.fromRawValue(sensorOrientation);
    } else if (Platform.isAndroid) {
      var rotationCompensation =
          _orientations[controller.value.deviceOrientation];
      if (rotationCompensation == null) return null;

      if (camera.lensDirection == CameraLensDirection.front) {
        rotationCompensation = (sensorOrientation + rotationCompensation) % 360;
      } else {
        rotationCompensation =
            (sensorOrientation - rotationCompensation + 360) % 360;
      }
      rotation = InputImageRotationValue.fromRawValue(rotationCompensation);
    }

    if (rotation == null) return null;

    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (format == null ||
        (Platform.isAndroid && format != InputImageFormat.nv21) ||
        (Platform.isIOS && format != InputImageFormat.bgra8888) ||
        image.planes.length != 1) {
      return null;
    }

    final plane = image.planes.first;
    return InputImage.fromBytes(
      bytes: plane.bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }

  Future<void> _stopImageStream() async {
    final controller = _controller;
    if (controller?.value.isStreamingImages == true) {
      await controller!.stopImageStream();
    }
    isProcessingFrame = false;
    _lastProcessedFrame = null;
    _postureAnalyzer.resetTracking();
  }

  /// Get current camera preview widget
  Widget getPreview() {
    if (_controller == null || !_controller!.value.isInitialized) {
      throw Exception("Camera is not initialized");
    }
    return CameraPreview(_controller!);
  }

  /// Dispose the camera controller
  Future<void> dispose() async {
    if (_controller != null) {
      if (_isRecording) {
        await stopRecording();
      }
      await _stopImageStream();
      await _controller!.dispose();
      _controller = null;
      _isInitialized = false;
    }
    await _poseDetector.close();
    postureMetrics.dispose();
  }

  /// Check if camera is ready
  bool get isReady => _controller?.value.isInitialized == true;
}
