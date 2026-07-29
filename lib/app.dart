import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'models/practice_session.dart';
import 'providers/app_state_provider.dart';
import 'providers/recording_provider.dart';

class StageLoopApp extends ConsumerWidget {
  const StageLoopApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final router = ref.watch(appRouterProvider);
    final isArabic = settings.language == PracticeLanguage.arabic;

    return MaterialApp.router(
      title: 'StageLoop',
      debugShowCheckedModeBanner: false,
      themeMode: settings.themeMode,
      theme: AppTheme.light(arabic: isArabic),
      darkTheme: AppTheme.dark(arabic: isArabic),
      routerConfig: router,
      locale: isArabic ? const Locale('ar') : const Locale('en'),
      builder: (context, child) {
        return Directionality(
          textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
