import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_strings.dart';
import '../../../models/employee_draft.dart';

/// Shows new accounts with their temporary passwords, once.
/// HR can copy them or download them as CSV.
Future<void> showCredentialsDialog(
  BuildContext context, {
  required List<NewEmployeeAccount> accounts,
  required VoidCallback onDownload,
}) {
  final text = accounts
      .map((a) => '${a.user.name}\t${a.user.email}\t${a.temporaryPassword}')
      .join('\n');
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text(AppStrings.accountsCreatedTitle),
      content: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(AppStrings.accountsCreatedBody),
            const SizedBox(height: 16),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    for (final a in accounts)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        title: Text(
                          a.user.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(a.user.email),
                        trailing: SelectableText(
                          a.temporaryPassword,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton.icon(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: text));
            if (context.mounted) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(const SnackBar(content: Text(AppStrings.copied)));
            }
          },
          icon: const Icon(Icons.copy, size: 18),
          label: const Text(AppStrings.copyAll),
        ),
        TextButton.icon(
          onPressed: onDownload,
          icon: const Icon(Icons.download, size: 18),
          label: const Text(AppStrings.downloadPasswords),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.close),
        ),
      ],
    ),
  );
}
