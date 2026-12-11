import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_strings.dart';
import '../../../models/employee_draft.dart';

/// Shows new accounts with their temporary passwords in the web UI.
/// HR can copy them; passwords are not downloadable as a bulk file.
Future<void> showCredentialsDialog(
  BuildContext context, {
  required List<NewEmployeeAccount> accounts,
  String title = AppStrings.accountsCreatedTitle,
  String body = AppStrings.accountsCreatedBody,
}) {
  final text = accounts
      .map((a) => '${a.user.name}\t${a.user.email}\t${a.temporaryPassword}')
      .join('\n');
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(body),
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
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.close),
        ),
      ],
    ),
  );
}
