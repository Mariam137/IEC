import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Convenience accessor so widgets can write `context.colors.primaryAccent`
/// instead of the more verbose `Theme.of(context).extension<AppColors>()!`.
extension AppColorsContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}
