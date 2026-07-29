import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/theme_extensions.dart';
import '../../core/widgets/gradient_button.dart';
import '../../core/widgets/pressure_level_selector.dart';
import '../../core/widgets/scenario_card.dart';
import '../../core/widgets/stage_card.dart';
import '../../models/practice_session.dart';
import '../../providers/practice_setup_provider.dart';
import 'widgets/permission_sheet.dart';
import 'widgets/upload_document_sheet.dart';

class PracticeSetupScreen extends ConsumerWidget {
  const PracticeSetupScreen({super.key});

  static const _typeIcons = {
    PracticeType.jobInterview: Icons.work_outline_rounded,
    PracticeType.scholarshipInterview: Icons.school_outlined,
    PracticeType.presentation: Icons.slideshow_outlined,
    PracticeType.startupPitch: Icons.rocket_launch_outlined,
    PracticeType.oralExamination: Icons.menu_book_outlined,
  };

  void _onPrepareSession(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(practiceSetupProvider.notifier);
    if (!notifier.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please complete the required fields highlighted below.',
          ),
        ),
      );
      return;
    }

    PermissionSheet.show(
      context,
      onStartSession: () => context.push(AppRoutes.liveSession),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final draft = ref.watch(practiceSetupProvider);
    final notifier = ref.read(practiceSetupProvider.notifier);
    final showErrors = draft.showValidationErrors;
    final isPresentation = draft.type == PracticeType.presentation;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(title: const Text('Build your training round')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 140),
          children: [
            _SectionCard(
              title: 'Practice type',
              error: showErrors && draft.type == null
                  ? 'Select a practice type to continue.'
                  : null,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final useOneColumn = constraints.maxWidth < 360;
                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: useOneColumn ? 1 : 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      mainAxisExtent: useOneColumn ? 200 : 230,
                    ),
                    itemCount: PracticeType.values.length,
                    itemBuilder: (context, index) {
                      final type = PracticeType.values[index];
                      return ScenarioCard(
                        title: type.label,
                        description: type.isInterviewLike
                            ? 'Simulated interview panel'
                            : 'Timed talk with follow-ups',
                        icon: _typeIcons[type]!,
                        selected: draft.type == type,
                        onTap: () => notifier.selectType(type),
                      );
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 18),
            _SectionCard(
              title: 'Session context',
              error: showErrors && !draft.isValid
                  ? 'Fill in the required context fields.'
                  : null,
              child: isPresentation
                  ? Column(
                      children: [
                        _TextField(
                          label: 'Presentation topic',
                          required: true,
                          value: draft.presentationTopic,
                          onChanged: notifier.setPresentationTopic,
                          showError:
                              showErrors &&
                              draft.presentationTopic.trim().isEmpty,
                        ),
                        const SizedBox(height: 12),
                        _TextField(
                          label: 'Audience type',
                          value: draft.audienceType,
                          onChanged: notifier.setAudienceType,
                        ),
                        const SizedBox(height: 12),
                        _TextField(
                          label: 'Presentation outline (optional)',
                          value: draft.presentationOutline,
                          onChanged: notifier.setPresentationOutline,
                          maxLines: 3,
                        ),
                      ],
                    )
                  : Column(
                      children: [
                        _TextField(
                          label: 'Role or opportunity name',
                          required: true,
                          value: draft.roleName,
                          onChanged: notifier.setRoleName,
                          showError:
                              showErrors && draft.roleName.trim().isEmpty,
                        ),
                        const SizedBox(height: 12),
                        _TextField(
                          label: 'Organization name',
                          required: true,
                          value: draft.organizationName,
                          onChanged: notifier.setOrganizationName,
                          showError:
                              showErrors &&
                              draft.organizationName.trim().isEmpty,
                        ),
                        const SizedBox(height: 12),
                        _TextField(
                          label: 'Job description (optional)',
                          value: draft.jobDescription,
                          onChanged: notifier.setJobDescription,
                          maxLines: 3,
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: 14),
            StageCard(
              child: Row(
                children: [
                  Icon(Icons.upload_file_rounded, color: colors.primaryAccent),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      draft.uploadedFileName ?? 'Upload document (optional)',
                      style: TextStyle(
                        fontSize: 13,
                        color: draft.uploadedFileName != null
                            ? colors.textPrimary
                            : colors.textMuted,
                        fontWeight: draft.uploadedFileName != null
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      final file = await UploadDocumentSheet.show(context);
                      if (file != null) notifier.setUploadedFile(file);
                    },
                    child: Text(
                      draft.uploadedFileName == null ? 'Upload' : 'Change',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            _SectionCard(
              title: 'Language',
              child: _LanguageSegmentedControl(
                value: draft.language,
                onChanged: notifier.setLanguage,
              ),
            ),
            const SizedBox(height: 18),
            _SectionCard(
              title: 'Pressure level',
              child: PressureLevelSelector(
                selected: draft.pressureLevel,
                onChanged: notifier.setPressureLevel,
              ),
            ),
            const SizedBox(height: 18),
            _SectionCard(
              title: 'Live cue preference',
              child: Column(
                children: [
                  ...LiveCue.values.map(
                    (cue) => SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      value: draft.selectedCues.contains(cue),
                      onChanged: (_) => notifier.toggleCue(cue),
                      title: Text(cue.label),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'StageLoop shows only one cue at a time so your '
                    'attention is not overloaded.',
                    style: TextStyle(fontSize: 12, color: colors.textMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            _SectionCard(
              title: 'Session duration',
              child: Row(
                children: [5, 10, 15].map((minutes) {
                  final selected = draft.duration.inMinutes == minutes;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: StageCard(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        selected: selected,
                        elevated: selected,
                        onTap: () =>
                            notifier.setDuration(Duration(minutes: minutes)),
                        child: Center(
                          child: Text(
                            '$minutes min',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: selected
                                  ? colors.primaryAccent
                                  : colors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: GradientButton(
            label: 'Prepare session',
            onPressed: () => _onPrepareSession(context, ref),
          ),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child, this.error});

  final String title;
  final Widget child;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return StageCard(
      borderColor: error != null ? colors.danger : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 14),
          child,
          if (error != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: 16,
                  color: colors.danger,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    error!,
                    style: TextStyle(fontSize: 12, color: colors.danger),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _TextField extends StatelessWidget {
  const _TextField({
    required this.label,
    required this.value,
    required this.onChanged,
    this.required = false,
    this.showError = false,
    this.maxLines = 1,
  });

  final String label;
  final String value;
  final ValueChanged<String> onChanged;
  final bool required;
  final bool showError;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return TextFormField(
      initialValue: value,
      onChanged: onChanged,
      maxLines: maxLines,
      style: TextStyle(color: colors.textPrimary, fontSize: 14),
      decoration: InputDecoration(
        labelText: required ? '$label *' : label,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: showError ? colors.danger : colors.border,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: showError ? colors.danger : colors.primaryAccent,
          ),
        ),
      ),
    );
  }
}

class _LanguageSegmentedControl extends StatelessWidget {
  const _LanguageSegmentedControl({
    required this.value,
    required this.onChanged,
  });

  final PracticeLanguage value;
  final ValueChanged<PracticeLanguage> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.elevatedSurface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: PracticeLanguage.values.map((lang) {
          final selected = lang == value;
          return Expanded(
            child: Semantics(
              button: true,
              selected: selected,
              label: lang.label,
              child: GestureDetector(
                onTap: () => onChanged(lang),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: selected ? colors.primaryAccent : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    lang.label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : colors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
