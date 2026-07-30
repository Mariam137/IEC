import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:stageloop/providers/live_feedback_provider.dart';

void main() {
  const first = LiveFeedbackItem(
    id: 'posture',
    message: 'Adjust your posture.',
    kind: LiveFeedbackKind.posture,
  );
  const second = LiveFeedbackItem(
    id: 'eye-contact',
    message: 'Look toward the camera.',
    kind: LiveFeedbackKind.eyeContact,
  );

  test('production display interval is between five and seven seconds', () {
    final notifier = LiveFeedbackNotifier(random: Random(1));
    addTearDown(notifier.dispose);

    notifier.enqueue(first);

    expect(
      notifier.state.activeDuration,
      greaterThanOrEqualTo(LiveFeedbackNotifier.minimumDisplayDuration),
    );
    expect(
      notifier.state.activeDuration,
      lessThanOrEqualTo(LiveFeedbackNotifier.maximumDisplayDuration),
    );
  });

  test('only one item is active while later feedback waits', () {
    final notifier = LiveFeedbackNotifier(
      durationForItem: () => const Duration(milliseconds: 50),
    );
    addTearDown(notifier.dispose);

    notifier.enqueue(first);
    notifier.enqueue(second);

    expect(notifier.state.activeItem, first);
    expect(notifier.state.pendingItems, [second]);
  });

  test('duplicate active or pending feedback is ignored', () {
    final notifier = LiveFeedbackNotifier(
      durationForItem: () => const Duration(seconds: 1),
    );
    addTearDown(notifier.dispose);

    notifier.enqueue(first);
    notifier.enqueue(first);
    notifier.enqueue(second);
    notifier.enqueue(second);

    expect(notifier.state.activeItem, first);
    expect(notifier.state.pendingItems, [second]);
  });

  test('queue advances only after the active display interval', () async {
    final notifier = LiveFeedbackNotifier(
      durationForItem: () => const Duration(milliseconds: 20),
    );
    addTearDown(notifier.dispose);

    notifier.enqueue(first);
    notifier.enqueue(second);
    await Future<void>.delayed(const Duration(milliseconds: 35));

    expect(notifier.state.activeItem, second);
  });

  test('resolved feedback is removed before it is displayed', () {
    final notifier = LiveFeedbackNotifier(
      durationForItem: () => const Duration(seconds: 1),
    );
    addTearDown(notifier.dispose);

    notifier.enqueue(first);
    notifier.enqueue(second);
    notifier.removePending(second.id);

    expect(notifier.state.activeItem, first);
    expect(notifier.state.pendingItems, isEmpty);
  });

  test('blocking feedback pauses and preserves the active item', () {
    final notifier = LiveFeedbackNotifier(
      durationForItem: () => const Duration(seconds: 1),
    );
    addTearDown(notifier.dispose);

    notifier.enqueue(first);
    notifier.enqueue(second);
    notifier.setPaused(true);

    expect(notifier.state.activeItem, isNull);
    expect(notifier.state.pendingItems, [first, second]);

    notifier.setPaused(false);

    expect(notifier.state.activeItem, first);
    expect(notifier.state.pendingItems, [second]);
  });
}
