import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/attempt_comparison/attempt_comparison_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/live_session/live_session_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/practice_setup/practice_setup_screen.dart';
import '../../features/random_topic/random_topic_screen.dart';
import '../../features/pressure_replay/pressure_replay_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/progress/progress_screen.dart';
import '../../features/results/session_results_screen.dart';
import '../../features/splash/splash_screen.dart';
import '../widgets/main_shell.dart';

/// Route path constants shared across the app.
class AppRoutes {
  const AppRoutes._();

  static const splash = '/splash';
  static const onboarding = '/onboarding';
  static const home = '/home';
  static const progress = '/progress';
  static const profile = '/profile';
  static const practiceSetup = '/practice-setup';
  static const randomTopicChallenge = '/random-topic';
  static const liveSession = '/live-session';
  static const pressureReplay = '/pressure-replay';
  static const attemptComparison = '/attempt-comparison';
  static const sessionResults = '/session-results';
}

final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorKey = GlobalKey<NavigatorState>();

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: AppRoutes.splash,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            MainShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            navigatorKey: _shellNavigatorKey,
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.progress,
                builder: (context, state) => const ProgressScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.practiceSetup,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const PracticeSetupScreen(),
      ),
      GoRoute(
        path: AppRoutes.randomTopicChallenge,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const RandomTopicScreen(),
      ),
      GoRoute(
        path: AppRoutes.liveSession,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const LiveSessionScreen(),
      ),
      GoRoute(
        path: AppRoutes.pressureReplay,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const PressureReplayScreen(),
      ),
      GoRoute(
        path: AppRoutes.attemptComparison,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const AttemptComparisonScreen(),
      ),
      GoRoute(
        path: AppRoutes.sessionResults,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const SessionResultsScreen(),
      ),
    ],
  );
});
