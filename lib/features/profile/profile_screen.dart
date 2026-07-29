import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/theme_extensions.dart';
import '../../core/widgets/app_modal_sheet.dart';
import '../../core/widgets/confirmation_dialog.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/stage_card.dart';
import '../../models/practice_session.dart';
import '../../providers/app_state_provider.dart';
import '../../providers/history_provider.dart';
import 'widgets/settings_tile.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _editTextField(
    BuildContext context, {
    required String title,
    required String initialValue,
    required ValueChanged<String> onSave,
  }) async {
    final controller = TextEditingController(text: initialValue);
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result != null && result.trim().isNotEmpty) onSave(result.trim());
  }

  Future<void> _pickLanguage(
    BuildContext context,
    WidgetRef ref,
    PracticeLanguage current,
  ) async {
    await AppModalSheet.show(
      context: context,
      builder: (_) => AppModalSheet(
        title: 'Preferred language',
        child: Column(
          children: PracticeLanguage.values
              .map(
                (lang) => _SelectableOptionTile(
                  label: lang.label,
                  selected: lang == current,
                  onTap: () {
                    ref.read(appSettingsProvider.notifier).setLanguage(lang);
                    Navigator.of(context).pop();
                  },
                ),
              )
              .toList(),
        ),
      ),
    );
  }

  Future<void> _pickDefaultType(
    BuildContext context,
    WidgetRef ref,
    PracticeType current,
  ) async {
    await AppModalSheet.show(
      context: context,
      builder: (_) => AppModalSheet(
        title: 'Default practice type',
        child: Column(
          children: PracticeType.values
              .map(
                (type) => _SelectableOptionTile(
                  label: type.label,
                  selected: type == current,
                  onTap: () {
                    ref
                        .read(appSettingsProvider.notifier)
                        .setDefaultPracticeType(type);
                    Navigator.of(context).pop();
                  },
                ),
              )
              .toList(),
        ),
      ),
    );
  }

  Future<void> _pickTheme(
    BuildContext context,
    WidgetRef ref,
    ThemeMode current,
  ) async {
    await AppModalSheet.show(
      context: context,
      builder: (_) => AppModalSheet(
        title: 'Theme',
        child: Column(
          children: [
            _SelectableOptionTile(
              label: 'Dark (recommended)',
              selected: current == ThemeMode.dark,
              onTap: () {
                ref
                    .read(appSettingsProvider.notifier)
                    .setThemeMode(ThemeMode.dark);
                Navigator.of(context).pop();
              },
            ),
            _SelectableOptionTile(
              label: 'Light',
              selected: current == ThemeMode.light,
              onTap: () {
                ref
                    .read(appSettingsProvider.notifier)
                    .setThemeMode(ThemeMode.light);
                Navigator.of(context).pop();
              },
            ),
            _SelectableOptionTile(
              label: 'Match system',
              selected: current == ThemeMode.system,
              onTap: () {
                ref
                    .read(appSettingsProvider.notifier)
                    .setThemeMode(ThemeMode.system);
                Navigator.of(context).pop();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDeleteHistory(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final confirmed = await ConfirmationDialog.show(
      context,
      title: 'Delete practice history?',
      message:
          'This clears all mock session history and progress stats. '
          'This action cannot be undone.',
      confirmLabel: 'Delete history',
      isDestructive: true,
    );
    if (confirmed) {
      ref.read(historyProvider.notifier).clearHistory();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Practice history cleared.')),
        );
      }
    }
  }

  void _showAbout(BuildContext context) {
    AppModalSheet.show(
      context: context,
      builder: (_) => const AppModalSheet(
        title: 'About StageLoop',
        child: Text(
          'StageLoop is a prototype AI interview and presentation '
          'simulator. This build uses simulated analysis and mock data — '
          'no real audio/video processing occurs yet. Version 1.0.0.',
          style: TextStyle(fontSize: 13.5, height: 1.4),
        ),
      ),
    );
  }

  void _showPrivacy(BuildContext context) {
    AppModalSheet.show(
      context: context,
      builder: (_) => const AppModalSheet(
        title: 'Privacy',
        child: Text(
          "StageLoop's current prototype uses simulated analysis. Future "
          'audio and video processing must be clearly disclosed and '
          'consent-based.',
          style: TextStyle(fontSize: 13.5, height: 1.4),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final settings = ref.watch(appSettingsProvider);
    final notifier = ref.read(appSettingsProvider.notifier);

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: colors.elevatedSurface,
                  child: Icon(
                    Icons.person_rounded,
                    size: 32,
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        settings.userName,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        settings.practiceGoal,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: colors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),
            const SectionHeader(title: 'Profile'),
            const SizedBox(height: 10),
            StageCard(
              child: Column(
                children: [
                  SettingsTile(
                    icon: Icons.badge_outlined,
                    title: 'Name',
                    subtitle: settings.userName,
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: colors.textMuted,
                    ),
                    onTap: () => _editTextField(
                      context,
                      title: 'Your name',
                      initialValue: settings.userName,
                      onSave: notifier.setUserName,
                    ),
                  ),
                  Divider(color: colors.border, height: 1),
                  SettingsTile(
                    icon: Icons.flag_outlined,
                    title: 'Practice goal',
                    subtitle: settings.practiceGoal,
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: colors.textMuted,
                    ),
                    onTap: () => _editTextField(
                      context,
                      title: 'Practice goal',
                      initialValue: settings.practiceGoal,
                      onSave: notifier.setPracticeGoal,
                    ),
                  ),
                  Divider(color: colors.border, height: 1),
                  SettingsTile(
                    icon: Icons.language_rounded,
                    title: 'Preferred language',
                    subtitle: settings.language.label,
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: colors.textMuted,
                    ),
                    onTap: () => _pickLanguage(context, ref, settings.language),
                  ),
                  Divider(color: colors.border, height: 1),
                  SettingsTile(
                    icon: Icons.category_outlined,
                    title: 'Default practice type',
                    subtitle: settings.defaultPracticeType.label,
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: colors.textMuted,
                    ),
                    onTap: () => _pickDefaultType(
                      context,
                      ref,
                      settings.defaultPracticeType,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const SectionHeader(title: 'Appearance & accessibility'),
            const SizedBox(height: 10),
            StageCard(
              child: Column(
                children: [
                  SettingsTile(
                    icon: Icons.dark_mode_outlined,
                    title: 'Theme',
                    subtitle: switch (settings.themeMode) {
                      ThemeMode.dark => 'Dark',
                      ThemeMode.light => 'Light',
                      ThemeMode.system => 'Match system',
                    },
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: colors.textMuted,
                    ),
                    onTap: () => _pickTheme(context, ref, settings.themeMode),
                  ),
                  Divider(color: colors.border, height: 1),
                  SettingsTile(
                    icon: Icons.motion_photos_off_outlined,
                    title: 'Reduced motion',
                    subtitle: 'Minimize animations across the app',
                    trailing: Switch.adaptive(
                      value: settings.reducedMotion,
                      onChanged: notifier.setReducedMotion,
                    ),
                  ),
                  Divider(color: colors.border, height: 1),
                  SettingsTile(
                    icon: Icons.volume_up_outlined,
                    title: 'Sound cues',
                    trailing: Switch.adaptive(
                      value: settings.soundCuesEnabled,
                      onChanged: notifier.setSoundCues,
                    ),
                  ),
                  Divider(color: colors.border, height: 1),
                  SettingsTile(
                    icon: Icons.vibration_rounded,
                    title: 'Haptic cues',
                    trailing: Switch.adaptive(
                      value: settings.hapticCuesEnabled,
                      onChanged: notifier.setHapticCues,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const SectionHeader(title: 'Devices'),
            const SizedBox(height: 10),
            StageCard(
              child: Column(
                children: [
                  SettingsTile(
                    icon: Icons.videocam_outlined,
                    title: 'Camera',
                    trailing: Switch.adaptive(
                      value: settings.cameraEnabled,
                      onChanged: notifier.setCameraEnabled,
                    ),
                  ),
                  Divider(color: colors.border, height: 1),
                  SettingsTile(
                    icon: Icons.mic_none_rounded,
                    title: 'Microphone',
                    trailing: Switch.adaptive(
                      value: settings.microphoneEnabled,
                      onChanged: notifier.setMicrophoneEnabled,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const SectionHeader(title: 'Privacy & data'),
            const SizedBox(height: 10),
            StageCard(
              child: Column(
                children: [
                  SettingsTile(
                    icon: Icons.privacy_tip_outlined,
                    title: 'Privacy settings',
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: colors.textMuted,
                    ),
                    onTap: () => _showPrivacy(context),
                  ),
                  Divider(color: colors.border, height: 1),
                  SettingsTile(
                    icon: Icons.delete_outline_rounded,
                    title: 'Delete practice history',
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: colors.danger,
                    ),
                    onTap: () => _confirmDeleteHistory(context, ref),
                  ),
                  Divider(color: colors.border, height: 1),
                  SettingsTile(
                    icon: Icons.info_outline_rounded,
                    title: 'About StageLoop',
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: colors.textMuted,
                    ),
                    onTap: () => _showAbout(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Simple single-select row used inside option bottom sheets (language,
/// theme, default practice type) without relying on deprecated
/// `RadioListTile` group-value APIs.
class _SelectableOptionTile extends StatelessWidget {
  const _SelectableOptionTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  color: selected ? colors.primaryAccent : colors.textMuted,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
