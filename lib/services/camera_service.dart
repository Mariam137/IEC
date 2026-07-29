import 'dart:async';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

class CameraService {
  CameraController? _controller;
  XFile? _videoFile;
  bool _isRecording = false;
  bool _isInitialized = false;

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
      _controller?.dispose(); // Dispose previous controller if exists

      _controller = CameraController(
        camera,
        ResolutionPreset.medium,
        enableAudio: true, // Enable audio recording
      );

      await _controller!.initialize();
      _isInitialized = true;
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
      await _controller!.dispose();
      _controller = null;
      _isInitialized = false;
    }
  }

  /// Check if camera is ready
  bool get isReady => _controller?.value.isInitialized == true;
}
