import 'dart:math' as math;

import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

/// A snapshot of the body-language signals derived from one detected pose.
class PostureMetrics {
  const PostureMetrics({
    required this.poseDetected,
    required this.isSlouching,
    required this.isLookingAway,
    required this.isFidgeting,
    this.headToShoulderRatio,
    this.eyeCenterDeviation,
    this.wristVelocity,
  });

  const PostureMetrics.noPose()
    : poseDetected = false,
      isSlouching = false,
      isLookingAway = false,
      isFidgeting = false,
      headToShoulderRatio = null,
      eyeCenterDeviation = null,
      wristVelocity = null;

  final bool poseDetected;
  final bool isSlouching;
  final bool isLookingAway;
  final bool isFidgeting;

  /// Distances and velocity are normalized so thresholds are resolution and
  /// camera-distance independent.
  final double? headToShoulderRatio;
  final double? eyeCenterDeviation;
  final double? wristVelocity;
}

/// Converts ML Kit pose landmarks into stable, UI-friendly coaching signals.
///
/// This analyzer is stateful because fidgeting is measured as wrist movement
/// between consecutive frames. Create one instance per camera stream.
class PostureAnalyzer {
  PostureAnalyzer({
    this.slouchingThreshold = 0.55,
    this.lookingAwayThreshold = 0.35,
    this.fidgetingVelocityThreshold = 1.2,
    this.minimumLandmarkLikelihood = 0.5,
  });

  /// Minimum nose-to-shoulder vertical distance, relative to shoulder width.
  final double slouchingThreshold;

  /// Maximum nose deviation from eye center, relative to inter-eye distance.
  final double lookingAwayThreshold;

  /// Maximum wrist travel per second, relative to shoulder width.
  final double fidgetingVelocityThreshold;

  final double minimumLandmarkLikelihood;

  math.Point<double>? _previousLeftWrist;
  math.Point<double>? _previousRightWrist;
  DateTime? _previousFrameTime;
  double _smoothedWristVelocity = 0;

  PostureMetrics analyze(Pose pose, {DateTime? timestamp}) {
    final now = timestamp ?? DateTime.now();
    final nose = _point(pose, PoseLandmarkType.nose);
    final leftEye = _point(pose, PoseLandmarkType.leftEye);
    final rightEye = _point(pose, PoseLandmarkType.rightEye);
    final leftShoulder = _point(pose, PoseLandmarkType.leftShoulder);
    final rightShoulder = _point(pose, PoseLandmarkType.rightShoulder);
    final leftWrist = _point(pose, PoseLandmarkType.leftWrist);
    final rightWrist = _point(pose, PoseLandmarkType.rightWrist);

    final shoulderWidth = _distance(leftShoulder, rightShoulder);
    final hasReliableScale = shoulderWidth != null && shoulderWidth > 1;

    double? headToShoulderRatio;
    var isSlouching = false;
    if (nose != null &&
        leftShoulder != null &&
        rightShoulder != null &&
        hasReliableScale) {
      final shoulderCenterY = (leftShoulder.y + rightShoulder.y) / 2;
      final verticalHeadDistance = (shoulderCenterY - nose.y).abs();
      headToShoulderRatio = verticalHeadDistance / shoulderWidth;
      isSlouching = headToShoulderRatio < slouchingThreshold;
    }

    double? eyeCenterDeviation;
    var isLookingAway = false;
    final eyeDistance = _distance(leftEye, rightEye);
    if (nose != null &&
        leftEye != null &&
        rightEye != null &&
        eyeDistance != null &&
        eyeDistance > 1) {
      final eyeCenterX = (leftEye.x + rightEye.x) / 2;
      eyeCenterDeviation = (nose.x - eyeCenterX).abs() / eyeDistance;
      isLookingAway = eyeCenterDeviation > lookingAwayThreshold;
    }

    final wristVelocity = _calculateWristVelocity(
      leftWrist: leftWrist,
      rightWrist: rightWrist,
      shoulderWidth: hasReliableScale ? shoulderWidth : null,
      timestamp: now,
    );

    return PostureMetrics(
      poseDetected: true,
      isSlouching: isSlouching,
      isLookingAway: isLookingAway,
      isFidgeting:
          wristVelocity != null && wristVelocity > fidgetingVelocityThreshold,
      headToShoulderRatio: headToShoulderRatio,
      eyeCenterDeviation: eyeCenterDeviation,
      wristVelocity: wristVelocity,
    );
  }

  void resetTracking() {
    _previousLeftWrist = null;
    _previousRightWrist = null;
    _previousFrameTime = null;
    _smoothedWristVelocity = 0;
  }

  math.Point<double>? _point(Pose pose, PoseLandmarkType type) {
    final landmark = pose.landmarks[type];
    if (landmark == null || landmark.likelihood < minimumLandmarkLikelihood) {
      return null;
    }
    return math.Point(landmark.x, landmark.y);
  }

  double? _calculateWristVelocity({
    required math.Point<double>? leftWrist,
    required math.Point<double>? rightWrist,
    required double? shoulderWidth,
    required DateTime timestamp,
  }) {
    final previousTime = _previousFrameTime;
    double? velocity;

    if (previousTime != null && shoulderWidth != null) {
      final elapsedSeconds =
          timestamp.difference(previousTime).inMicroseconds /
          Duration.microsecondsPerSecond;

      // Ignore unusually short or stale intervals, which otherwise produce
      // velocity spikes after camera stalls or pose loss.
      if (elapsedSeconds >= 0.03 && elapsedSeconds <= 0.75) {
        final movements = <double>[
          if (leftWrist != null && _previousLeftWrist != null)
            leftWrist.distanceTo(_previousLeftWrist!),
          if (rightWrist != null && _previousRightWrist != null)
            rightWrist.distanceTo(_previousRightWrist!),
        ];

        if (movements.isNotEmpty) {
          final rawVelocity =
              movements.reduce(math.max) / shoulderWidth / elapsedSeconds;
          _smoothedWristVelocity =
              (_smoothedWristVelocity * 0.65) + (rawVelocity * 0.35);
          velocity = _smoothedWristVelocity;
        }
      }
    }

    _previousLeftWrist = leftWrist;
    _previousRightWrist = rightWrist;
    _previousFrameTime = timestamp;
    return velocity;
  }

  double? _distance(math.Point<double>? first, math.Point<double>? second) {
    if (first == null || second == null) return null;
    return first.distanceTo(second);
  }
}
