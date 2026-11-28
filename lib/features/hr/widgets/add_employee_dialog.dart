import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_strings.dart';

/// Form dialog for a new employee's name.
/// Returns the entered name, or null if cancelled. The repository validates
/// again, so the rule holds even without this form.
Future<String?> showAddEmployeeDialog(BuildContext context) {
  return showDialog<String>(
    context: context,
    builder: (context) => const _AddEmployeeDialog(),
  );
}

class _AddEmployeeDialog extends StatefulWidget {
  const _AddEmployeeDialog();

  @override
  State<_AddEmployeeDialog> createState() => _AddEmployeeDialogState();
}

class _AddEmployeeDialogState extends State<_AddEmployeeDialog> {
  static const _maxLength = 60;
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      Navigator.of(context).pop(_name.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(AppStrings.addEmployee),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: TextFormField(
            controller: _name,
            autofocus: true,
            maxLength: _maxLength,
            decoration: const InputDecoration(
              labelText: AppStrings.employeeName,
              hintText: AppStrings.employeeNameHint,
            ),
            validator: (value) => (value == null || value.trim().isEmpty)
                ? AppStrings.nameRequired
                : null,
            onFieldSubmitted: (_) => _submit(),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.cancel),
        ),
        FilledButton(onPressed: _submit, child: const Text(AppStrings.save)),
      ],
    );
  }
}
