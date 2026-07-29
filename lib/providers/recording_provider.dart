import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../controllers/recording_controller.dart';
import '../repositories/recording_repository.dart';
import '../services/camera_service.dart';

final cameraServiceProvider = Provider<CameraService>((ref) {
  // Create a single instance that will be shared
  return CameraService();
});

final recordingControllerProvider =
    StateNotifierProvider<RecordingController, RecordingState>((ref) {
      final cameraService = ref.watch(cameraServiceProvider);
      final recordingRepository = RecordingRepository();
      return RecordingController(cameraService, recordingRepository);
    });

final recordingStateProvider = Provider((ref) {
  return ref.watch(recordingControllerProvider);
});
