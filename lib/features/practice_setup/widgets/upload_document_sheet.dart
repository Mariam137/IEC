import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme_extensions.dart';
import '../../../core/widgets/app_modal_sheet.dart';
import '../../../core/widgets/gradient_button.dart';
import '../../../core/widgets/stage_card.dart';
import '../../../providers/practice_setup_provider.dart';

/// Supported file extensions for presentation upload.
const _supportedExtensions = ['pdf', 'pptx', 'png', 'jpg', 'jpeg'];

/// Maps extensions to Material icons for the file picker UI.
IconData _iconForExtension(String ext) {
  switch (ext.toLowerCase()) {
    case 'pdf':
      return Icons.picture_as_pdf_rounded;
    case 'pptx':
      return Icons.slideshow_rounded;
    case 'docx':
      return Icons.description_rounded;
    case 'png':
    case 'jpg':
    case 'jpeg':
      return Icons.image_rounded;
    default:
      return Icons.insert_drive_file_rounded;
  }
}

/// Bottom sheet for uploading a presentation document using system file picker.
class UploadDocumentSheet extends ConsumerWidget {
  const UploadDocumentSheet({super.key});

  static Future<void> show(BuildContext context) {
    return AppModalSheet.show<void>(
      context: context,
      builder: (_) => const UploadDocumentSheet(),
    );
  }

  Future<void> _pickFile(BuildContext context, WidgetRef ref) async {
    final notifier = ref.read(practiceSetupProvider.notifier);
    notifier.setUploadStatus(UploadStatus.picking);

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: _supportedExtensions,
        allowMultiple: false,
        withData: true, // Guarantees actual file bytes for Android & all platforms
      );

      if (result == null || result.files.isEmpty) {
        notifier.setUploadStatus(UploadStatus.idle);
        return;
      }

      final file = result.files.first;

      // 20 MB file size limit check
      if (file.size > 20 * 1024 * 1024) {
        notifier.setUploadError('File exceeds maximum size of 20 MB');
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('File is too large. Maximum allowed size is 20 MB.')),
          );
        }
        return;
      }

      notifier.setSelectedFile(
        fileName: file.name,
        bytes: file.bytes,
        path: file.path,
        size: file.size,
      );
    } catch (e) {
      notifier.setUploadError('Failed to select file: $e');
    }
  }

  Future<void> _analyze(BuildContext context, WidgetRef ref) async {
    final notifier = ref.read(practiceSetupProvider.notifier);
    await notifier.analyzePresentation();

    if (context.mounted) {
      final currentDraft = ref.read(practiceSetupProvider);
      if (currentDraft.uploadStatus == UploadStatus.ready) {
        // Automatically close sheet when analysis completes successfully
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final draft = ref.watch(practiceSetupProvider);

    return AppModalSheet(
      title: 'Upload presentation material',
      subtitle: 'Supported: PDF, PPTX, PNG, JPG, JPEG (max 20 MB)',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (draft.uploadedFileName != null) ...[
            _UploadedFileInfo(
              fileName: draft.uploadedFileName!,
              fileSize: draft.uploadedFileSize ?? 0,
              status: draft.uploadStatus,
              errorMessage: draft.uploadErrorMessage,
              onAnalyze: () => _analyze(context, ref),
              onRemove: () => ref.read(practiceSetupProvider.notifier).removeUploadedMaterial(),
              onReplace: () => _pickFile(context, ref),
            ),
          ] else ...[
            StageCard(
              onTap: () => _pickFile(context, ref),
              child: Row(
                children: [
                  Icon(Icons.upload_file_rounded, color: colors.primaryAccent, size: 28),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Choose file from device',
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Opens Android system file picker',
                          style: TextStyle(fontSize: 12, color: colors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: colors.textMuted),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Displays the selected file details (name, size, type) and action buttons
class _UploadedFileInfo extends StatelessWidget {
  const _UploadedFileInfo({
    required this.fileName,
    required this.fileSize,
    required this.status,
    this.errorMessage,
    required this.onAnalyze,
    required this.onRemove,
    required this.onReplace,
  });

  final String fileName;
  final int fileSize;
  final UploadStatus status;
  final String? errorMessage;
  final VoidCallback onAnalyze;
  final VoidCallback onRemove;
  final VoidCallback onReplace;

  String get _fileType {
    final parts = fileName.split('.');
    return parts.length > 1 ? parts.last.toUpperCase() : 'FILE';
  }

  String get _fileSizeFormatted {
    if (fileSize <= 0) return '';
    final mb = fileSize / (1024 * 1024);
    if (mb >= 0.1) {
      return '${mb.toStringAsFixed(1)} MB';
    }
    final kb = fileSize / 1024;
    return '${kb.toStringAsFixed(0)} KB';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final ext = fileName.split('.').last.toLowerCase();
    final icon = _iconForExtension(ext);
    final isProcessing = status == UploadStatus.uploading || status == UploadStatus.analyzing;

    return StageCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: colors.primaryAccent, size: 32),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      fileName,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        if (_fileSizeFormatted.isNotEmpty) ...[
                          Text(
                            _fileSizeFormatted,
                            style: TextStyle(fontSize: 12, color: colors.textMuted, fontWeight: FontWeight.w500),
                          ),
                          Text(' • ', style: TextStyle(fontSize: 12, color: colors.textMuted)),
                        ],
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: colors.elevatedSurface,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            _fileType,
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: colors.textSecondary),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),
          _StatusBadge(status: status),

          // Error message display
          if (status == UploadStatus.failed && errorMessage != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: colors.danger.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: colors.danger.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Icon(Icons.error_outline_rounded, size: 18, color: colors.danger),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      errorMessage!,
                      style: TextStyle(color: colors.danger, fontSize: 12, height: 1.3),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 16),

          // Analyze Presentation button
          if (status == UploadStatus.selected || status == UploadStatus.failed) ...[
            GradientButton(
              label: status == UploadStatus.failed ? 'Retry Analysis' : 'Analyze Presentation',
              onPressed: isProcessing ? null : onAnalyze,
            ),
            const SizedBox(height: 10),
          ],

          // Action links
          if (!isProcessing)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton.icon(
                  onPressed: onReplace,
                  icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                  label: const Text('Change file'),
                ),
                TextButton.icon(
                  onPressed: onRemove,
                  icon: Icon(Icons.delete_outline_rounded, size: 18, color: colors.danger),
                  label: Text('Remove', style: TextStyle(color: colors.danger)),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Status badge showing upload / analysis progress state
class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final UploadStatus status;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    switch (status) {
      case UploadStatus.selected:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle_outline_rounded, size: 16, color: colors.primaryAccent),
            const SizedBox(width: 6),
            Text(
              'File selected — Ready for analysis',
              style: TextStyle(fontSize: 12, color: colors.primaryAccent, fontWeight: FontWeight.w600),
            ),
          ],
        );
      case UploadStatus.uploading:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 2, color: colors.primaryAccent),
            ),
            const SizedBox(width: 8),
            Text(
              'Uploading presentation...',
              style: TextStyle(fontSize: 12, color: colors.textPrimary, fontWeight: FontWeight.w600),
            ),
          ],
        );
      case UploadStatus.analyzing:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 2, color: colors.warning),
            ),
            const SizedBox(width: 8),
            Text(
              'Understanding your presentation...',
              style: TextStyle(fontSize: 12, color: colors.warning, fontWeight: FontWeight.w600),
            ),
          ],
        );
      case UploadStatus.ready:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle_rounded, size: 16, color: colors.success),
            const SizedBox(width: 6),
            Text(
              'Presentation ready',
              style: TextStyle(fontSize: 12, color: colors.success, fontWeight: FontWeight.w700),
            ),
          ],
        );
      case UploadStatus.failed:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_rounded, size: 16, color: colors.danger),
            const SizedBox(width: 6),
            Text(
              'Could not analyze this file',
              style: TextStyle(fontSize: 12, color: colors.danger, fontWeight: FontWeight.w600),
            ),
          ],
        );
      case UploadStatus.idle:
      case UploadStatus.picking:
        return const SizedBox.shrink();
    }
  }
}