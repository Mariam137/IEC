import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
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
    PracticeType.randomTopicChallenge: Icons.auto_awesome_rounded,
  };

  void _onPrepareSession(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(practiceSetupProvider.notifier);
    if (!notifier.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'At least one is required: A description in "Session context" or an "Uploaded material".',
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
            _UploadMaterialCard(
              fileName: draft.uploadedFileName,
              uploadStatus: draft.uploadStatus,
              errorMessage: draft.uploadErrorMessage,
              presentationSummary: draft.presentationSummary,
              presentationTopics: draft.presentationTopics,
              keyFacts: draft.keyFacts,
              suggestedQuestionAreas: draft.suggestedQuestionAreas,
              onTap: () => UploadDocumentSheet.show(context),
              onRemove: () => notifier.removeUploadedMaterial(),
              onAnalyze: () => notifier.analyzePresentation(),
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
              title: 'Question timing',
              child: RadioGroup<QuestionTiming>(
                groupValue: draft.questionTiming,
                onChanged: (value) {
                  if (value != null) notifier.setQuestionTiming(value);
                },
                child: Column(
                  children: QuestionTiming.values.map((timing) {
                    return RadioListTile<QuestionTiming>(
                      title: Text(timing.label),
                      value: timing,
                      contentPadding: EdgeInsets.zero,
                      activeColor: colors.primaryAccent,
                    );
                  }).toList(),
                ),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ...[5, 10, 15].map((minutes) {
                        final selected = draft.duration.inMinutes == minutes;
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: StageCard(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              selected: selected,
                              elevated: selected,
                              onTap: () => notifier.setDuration(
                                Duration(minutes: minutes),
                              ),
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
                      }),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: StageCard(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            selected: ![
                              5,
                              10,
                              15,
                            ].contains(draft.duration.inMinutes),
                            onTap: () async {
                              final controller = TextEditingController(
                                text: draft.duration.inMinutes.toString(),
                              );
                              final minutes = await showDialog<int>(
                                context: context,
                                builder: (context) => AlertDialog(
                                  title: const Text('Set duration'),
                                  content: TextField(
                                    controller: controller,
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(
                                      labelText: 'Minutes',
                                      suffixText: 'min',
                                    ),
                                    autofocus: true,
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(context),
                                      child: const Text('Cancel'),
                                    ),
                                    TextButton(
                                      onPressed: () {
                                        final val = int.tryParse(
                                          controller.text,
                                        );
                                        Navigator.pop(context, val);
                                      },
                                      child: const Text('OK'),
                                    ),
                                  ],
                                ),
                              );
                              if (minutes != null && minutes > 0) {
                                notifier.setDuration(
                                  Duration(minutes: minutes),
                                );
                              }
                            },
                            child: Center(
                              child: Text(
                                'Custom',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color:
                                      ![
                                        5,
                                        10,
                                        15,
                                      ].contains(draft.duration.inMinutes)
                                      ? colors.primaryAccent
                                      : colors.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (![5, 10, 15].contains(draft.duration.inMinutes)) ...[
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        'Selected: ${draft.duration.inMinutes} minutes',
                        style: TextStyle(
                          color: colors.primaryAccent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                  if (draft.questionTiming == QuestionTiming.atEnd) ...[
                    const SizedBox(height: 24),
                    Text(
                      'Session Split',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _DurationPicker(
                            label: 'Presentation',
                            duration: draft.presentationDuration,
                            onChanged: notifier.setPresentationDuration,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _DurationPicker(
                            label: 'Q&A',
                            duration: draft.qaDuration,
                            onChanged: notifier.setQaDuration,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Total: ${draft.presentationDuration.inMinutes + draft.qaDuration.inMinutes} min (Total duration will be adjusted)',
                      style: TextStyle(fontSize: 12, color: colors.textMuted),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!draft.isValid)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.info_outline, size: 14, color: colors.danger),
                      const SizedBox(width: 6),
                      Text(
                        'Provide a description or upload a document to start',
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.danger,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              GradientButton(
                label: 'Prepare session',
                onPressed: draft.isValid
                    ? () => _onPrepareSession(context, ref)
                    : null,
              ),
            ],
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

/// Upload material card that shows the current upload state and
/// presentation context summary.
class _UploadMaterialCard extends StatelessWidget {
  const _UploadMaterialCard({
    required this.fileName,
    required this.uploadStatus,
    this.errorMessage,
    this.presentationSummary,
    this.presentationTopics = const [],
    this.keyFacts = const [],
    this.suggestedQuestionAreas = const [],
    this.onTap,
    this.onRemove,
    this.onAnalyze,
  });

  final String? fileName;
  final UploadStatus uploadStatus;
  final String? errorMessage;
  final String? presentationSummary;
  final List<String> presentationTopics;
  final List<String> keyFacts;
  final List<String> suggestedQuestionAreas;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;
  final VoidCallback? onAnalyze;

  IconData _iconForFile(String name) {
    final ext = name.split('.').last.toLowerCase();
    switch (ext) {
      case 'pdf':
        return Icons.picture_as_pdf_rounded;
      case 'pptx':
        return Icons.slideshow_rounded;
      case 'png':
      case 'jpg':
      case 'jpeg':
        return Icons.image_rounded;
      default:
        return Icons.insert_drive_file_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;

    return StageCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row
          Row(
            children: [
              Icon(
                fileName != null
                    ? _iconForFile(fileName!)
                    : Icons.upload_file_rounded,
                color: colors.primaryAccent,
              ),
              const SizedBox(width: 12),
              Expanded(child: _buildLabel(context, colors)),
              if (uploadStatus == UploadStatus.uploading ||
                  uploadStatus == UploadStatus.analyzing)
                _buildProgressIndicator(colors),
              if (uploadStatus == UploadStatus.ready ||
                  uploadStatus == UploadStatus.failed)
                _buildActionButtons(context),
              if (uploadStatus == UploadStatus.idle)
                _buildUploadButton(context),
            ],
          ),

          // Unanalyzed / in progress message
          if (uploadStatus == UploadStatus.selected ||
              uploadStatus == UploadStatus.uploading ||
              uploadStatus == UploadStatus.analyzing) ...[
            const SizedBox(height: 10),
            Text(
              'Presentation uploaded, but analysis is not ready.',
              style: TextStyle(
                fontSize: 12,
                color: colors.textMuted,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],

          // Context summary when ready
          if (uploadStatus == UploadStatus.ready &&
              presentationSummary != null) ...[
            const SizedBox(height: 14),
            _PresentationContextSummary(
              fileName: fileName ?? '',
              summary: presentationSummary!,
              topics: presentationTopics,
              keyFacts: keyFacts,
              questionAreas: suggestedQuestionAreas,
            ),
          ],

          // Error message
          if (uploadStatus == UploadStatus.failed && errorMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              errorMessage!,
              style: TextStyle(fontSize: 12, color: colors.danger),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLabel(BuildContext context, AppColors colors) {
    switch (uploadStatus) {
      case UploadStatus.idle:
        return Text(
          'Upload presentation material (optional)',
          style: TextStyle(fontSize: 13, color: colors.textMuted),
        );
      case UploadStatus.picking:
      case UploadStatus.selected:
        return Text(
          fileName ?? 'File selected',
          style: TextStyle(
            fontSize: 13,
            color: colors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        );
      case UploadStatus.uploading:
        return Text(
          'Uploading $fileName...',
          style: TextStyle(
            fontSize: 13,
            color: colors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        );
      case UploadStatus.analyzing:
        return Text(
          'Understanding your presentation...',
          style: TextStyle(
            fontSize: 13,
            color: colors.warning,
            fontWeight: FontWeight.w600,
          ),
        );
      case UploadStatus.ready:
        return Text(
          fileName ?? 'Presentation ready',
          style: TextStyle(
            fontSize: 13,
            color: colors.success,
            fontWeight: FontWeight.w600,
          ),
        );
      case UploadStatus.failed:
        return Text(
          fileName ?? 'Upload failed',
          style: TextStyle(
            fontSize: 13,
            color: colors.danger,
            fontWeight: FontWeight.w600,
          ),
        );
    }
  }

  Widget _buildProgressIndicator(AppColors colors) {
    final isAnalyzing = uploadStatus == UploadStatus.analyzing;
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: SizedBox(
        width: 16,
        height: 16,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: isAnalyzing ? colors.warning : colors.primaryAccent,
        ),
      ),
    );
  }

  Widget _buildUploadButton(BuildContext context) {
    return TextButton(onPressed: onTap, child: const Text('Upload'));
  }

  Widget _buildActionButtons(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (uploadStatus == UploadStatus.failed)
          TextButton(onPressed: onTap, child: const Text('Retry')),
        TextButton(
          onPressed: onTap,
          child: Text(
            uploadStatus == UploadStatus.ready ? 'Replace' : 'Change',
          ),
        ),
        if (uploadStatus == UploadStatus.ready)
          TextButton(
            onPressed: onRemove,
            child: Text(
              'Remove',
              style: TextStyle(
                color: Theme.of(context).extension<AppColors>()!.danger,
              ),
            ),
          ),
      ],
    );
  }
}

class _DurationPicker extends StatelessWidget {
  const _DurationPicker({
    required this.label,
    required this.duration,
    required this.onChanged,
  });

  final String label;
  final Duration duration;
  final ValueChanged<Duration> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: colors.textMuted)),
        const SizedBox(height: 6),
        InkWell(
          onTap: () async {
            final controller = TextEditingController(
              text: duration.inMinutes.toString(),
            );
            final minutes = await showDialog<int>(
              context: context,
              builder: (context) => AlertDialog(
                title: Text('Set $label duration'),
                content: TextField(
                  controller: controller,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Minutes',
                    suffixText: 'min',
                  ),
                  autofocus: true,
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  TextButton(
                    onPressed: () {
                      final val = int.tryParse(controller.text);
                      Navigator.pop(context, val);
                    },
                    child: const Text('OK'),
                  ),
                ],
              ),
            );
            if (minutes != null && minutes > 0) {
              onChanged(Duration(minutes: minutes));
            }
          },
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            decoration: BoxDecoration(
              color: colors.elevatedSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${duration.inMinutes} min',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: colors.textPrimary,
                  ),
                ),
                Icon(
                  Icons.timer_outlined,
                  size: 18,
                  color: colors.primaryAccent,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Displays a summary of the AI-generated presentation context.
class _PresentationContextSummary extends StatefulWidget {
  const _PresentationContextSummary({
    required this.fileName,
    required this.summary,
    required this.topics,
    this.keyFacts = const [],
    this.questionAreas = const [],
  });

  final String fileName;
  final String summary;
  final List<String> topics;
  final List<String> keyFacts;
  final List<String> questionAreas;

  @override
  State<_PresentationContextSummary> createState() =>
      _PresentationContextSummaryState();
}

class _PresentationContextSummaryState
    extends State<_PresentationContextSummary> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.elevatedSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.primaryAccent.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.auto_awesome_rounded,
                size: 18,
                color: colors.primaryAccent,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'AI understood your presentation',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          if (widget.fileName.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              widget.fileName,
              style: TextStyle(
                fontSize: 11,
                color: colors.textMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            widget.summary,
            style: TextStyle(
              fontSize: 12.5,
              color: colors.textSecondary,
              height: 1.4,
            ),
          ),
          if (widget.topics.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'Topics:',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: colors.textMuted,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: widget.topics.take(3).map((topic) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colors.primaryAccent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: colors.primaryAccent.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    topic,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: colors.primaryAccent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],

          // Expandable section: What the AI found
          if (widget.keyFacts.isNotEmpty ||
              widget.questionAreas.isNotEmpty) ...[
            const SizedBox(height: 12),
            InkWell(
              onTap: () => setState(() => _isExpanded = !_isExpanded),
              borderRadius: BorderRadius.circular(6),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Text(
                      'What the AI found',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: colors.secondaryAccent,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      _isExpanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      size: 18,
                      color: colors.secondaryAccent,
                    ),
                  ],
                ),
              ),
            ),
            if (_isExpanded) ...[
              const SizedBox(height: 8),
              if (widget.keyFacts.isNotEmpty) ...[
                Text(
                  'Key Facts:',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: colors.textMuted,
                  ),
                ),
                const SizedBox(height: 4),
                ...widget.keyFacts.map(
                  (fact) => Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '• ',
                          style: TextStyle(
                            color: colors.primaryAccent,
                            fontSize: 12,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            fact,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: colors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              if (widget.questionAreas.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'Likely Question Areas:',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: colors.textMuted,
                  ),
                ),
                const SizedBox(height: 4),
                ...widget.questionAreas.map(
                  (area) => Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '• ',
                          style: TextStyle(
                            color: colors.secondaryAccent,
                            fontSize: 12,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            area,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: colors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ],
        ],
      ),
    );
  }
}
