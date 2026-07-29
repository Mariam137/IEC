// Basic smoke test for the StageLoop prototype: verifies the app boots to
// the splash screen without throwing.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:stageloop/app.dart';

void main() {
  testWidgets('StageLoop boots to splash screen', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: StageLoopApp()));

    expect(find.text('StageLoop'), findsOneWidget);

    // Let the splash screen's navigation timer fire so no timers remain
    // pending when the test completes.
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pump(const Duration(milliseconds: 400));
  });
}
