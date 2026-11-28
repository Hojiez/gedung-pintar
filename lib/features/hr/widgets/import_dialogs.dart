import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../models/employee_draft.dart';

/// Asks HR to confirm importing [drafts] from [fileName].
Future<bool> confirmImport(
  BuildContext context, {
  required String fileName,
  required List<EmployeeDraft> drafts,
}) {
  const preview = 5;
  return showConfirmDialog(
    context,
    title: AppStrings.importConfirmTitle,
    confirmLabel: AppStrings.importAction,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('${drafts.length} ${AppStrings.importConfirmBody} $fileName.'),
        const SizedBox(height: 12),
        for (final d in drafts.take(preview)) Text('• ${d.name} (${d.email})'),
        if (drafts.length > preview)
          Text('… ${AppStrings.andMore} ${drafts.length - preview}'),
      ],
    ),
  );
}

/// Lists the invalid rows of a rejected import.
Future<void> showImportErrors(BuildContext context, List<RowError> errors) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text(AppStrings.importErrorsTitle),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(AppStrings.importErrorsBody),
            const SizedBox(height: 12),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final e in errors)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text('${AppStrings.row} ${e.row}: ${e.message}'),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.close),
        ),
      ],
    ),
  );
}
