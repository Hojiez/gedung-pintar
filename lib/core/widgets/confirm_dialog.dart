import 'package:material_ui/material_ui.dart';

import '../constants/app_strings.dart';

/// Asks the user to confirm. Returns true only when they press confirm.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required Widget content,
  String confirmLabel = AppStrings.confirm,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: content,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text(AppStrings.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}
