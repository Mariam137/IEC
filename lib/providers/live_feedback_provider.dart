import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

enum LiveFeedbackKind { coaching, warning, posture, eyeContact, movement }

class LiveFeedbackItem {
  const LiveFeedbackItem({
    required this.id,
    required this.message,
    required this.kind,
  });

  final String id;
  final String message;
  final LiveFeedbackKind kind;
}

class LiveFeedbackState {
  const LiveFeedbackState({
    this.activeItem,
    this.pendingItems = const [],
    this.activeDuration,
    this.isPaused = false,
  });

  final LiveFeedbackItem? activeItem;
  final List<LiveFeedbackItem> pendingItems;
  final Duration? activeDuration;
  final bool isPaused;

  LiveFeedbackState copyWith({
    LiveFeedbackItem? activeItem,
    bool clearActiveItem = false,
    List<LiveFeedbackItem>? pendingItems,
    Duration? activeDuration,
    bool clearActiveDuration = false,
    bool? isPaused,
  }) {
    return LiveFeedbackState(
      activeItem: clearActiveItem ? null : (activeItem ?? this.activeItem),
      pendingItems: pendingItems ?? this.pendingItems,
      activeDuration: clearActiveDuration
          ? null
          : (activeDuration ?? this.activeDuration),
      isPaused: isPaused ?? this.isPaused,
    );
  }
}

/// Serializes coaching events so the user can focus on one adjustment at a
/// time. Every item is displayed for 5–7 seconds before the queue advances.
class LiveFeedbackNotifier extends StateNotifier<LiveFeedbackState> {
  LiveFeedbackNotifier({Duration Function()? durationForItem, Random? random})
    : _random = random ?? Random(),
      _durationForItem = durationForItem,
      super(const LiveFeedbackState());

  final Random _random;
  final Duration Function()? _durationForItem;
  Timer? _displayTimer;

  static const minimumDisplayDuration = Duration(seconds: 5);
  static const maximumDisplayDuration = Duration(seconds: 7);

  void enqueue(LiveFeedbackItem item) {
    if (state.activeItem?.id == item.id ||
        state.pendingItems.any((pending) => pending.id == item.id)) {
      return;
    }

    if (state.activeItem == null && !state.isPaused) {
      _activate(item);
      return;
    }

    state = state.copyWith(pendingItems: [...state.pendingItems, item]);
  }

  /// Removes feedback that is no longer relevant before it reaches the user.
  /// The currently visible item is allowed to finish to avoid abrupt UI churn.
  void removePending(String id) {
    state = state.copyWith(
      pendingItems: state.pendingItems
          .where((item) => item.id != id)
          .toList(growable: false),
    );
  }

  /// Blocking breakpoint feedback temporarily takes exclusive ownership of
  /// the screen. The interrupted item returns to the front of the queue.
  void setPaused(bool paused) {
    if (paused == state.isPaused) return;

    _displayTimer?.cancel();
    _displayTimer = null;

    if (paused) {
      final active = state.activeItem;
      state = state.copyWith(
        clearActiveItem: true,
        clearActiveDuration: true,
        pendingItems: [if (active != null) active, ...state.pendingItems],
        isPaused: true,
      );
      return;
    }

    state = state.copyWith(isPaused: false);
    _showNext();
  }

  void reset() {
    _displayTimer?.cancel();
    _displayTimer = null;
    state = const LiveFeedbackState();
  }

  void _activate(LiveFeedbackItem item) {
    final duration = _durationForItem?.call() ?? _randomDisplayDuration();
    state = state.copyWith(activeItem: item, activeDuration: duration);

    _displayTimer?.cancel();
    _displayTimer = Timer(duration, _showNext);
  }

  void _showNext() {
    _displayTimer?.cancel();
    _displayTimer = null;

    if (state.isPaused) return;
    if (state.pendingItems.isEmpty) {
      state = state.copyWith(clearActiveItem: true, clearActiveDuration: true);
      return;
    }

    final next = state.pendingItems.first;
    state = state.copyWith(
      clearActiveItem: true,
      clearActiveDuration: true,
      pendingItems: state.pendingItems.skip(1).toList(growable: false),
    );
    _activate(next);
  }

  Duration _randomDisplayDuration() {
    final milliseconds =
        minimumDisplayDuration.inMilliseconds +
        _random.nextInt(
          maximumDisplayDuration.inMilliseconds -
              minimumDisplayDuration.inMilliseconds +
              1,
        );
    return Duration(milliseconds: milliseconds);
  }

  @override
  void dispose() {
    _displayTimer?.cancel();
    super.dispose();
  }
}

final liveFeedbackProvider =
    StateNotifierProvider.autoDispose<LiveFeedbackNotifier, LiveFeedbackState>(
      (ref) => LiveFeedbackNotifier(),
    );
