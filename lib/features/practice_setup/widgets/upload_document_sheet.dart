import 'package:flutter/material.dart';

import '../../../core/theme/theme_extensions.dart';
import '../../../core/widgets/app_modal_sheet.dart';
import '../../../core/widgets/stage_card.dart';

/// Mock "Upload document" bottom sheet. Lets the user pick from a fixed
/// list of sample files since no real file picker is wired up yet.
class UploadDocumentSheet extends StatelessWidget {
  const UploadDocumentSheet({super.key});

  static const _mockFiles = [
    ('Resume_2026.pdf', Icons.picture_as_pdf_rounded),
    ('Job_Description.docx', Icons.description_rounded),
    ('Pitch_Deck.pptx', Icons.slideshow_rounded),
    ('Presentation_Outline.txt', Icons.notes_rounded),
  ];

  static Future<String?> show(BuildContext context) {
    return AppModalSheet.show<String>(
      context: context,
      builder: (_) => const UploadDocumentSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppModalSheet(
      title: 'Select a document',
      subtitle: 'Choose a mock file to attach to this session.',
      child: Column(
        children: _mockFiles
            .map(
              (file) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: StageCard(
                  onTap: () => Navigator.of(context).pop(file.$1),
                  child: Row(
                    children: [
                      Icon(file.$2, color: colors.primaryAccent),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          file.$1,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: colors.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}
