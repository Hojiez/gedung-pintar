import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_strings.dart';
import '../../../models/employee_draft.dart';

/// Form dialog for one new employee. Returns the draft, or null if
/// cancelled. The repository validates again (e.g. duplicate emails), so
/// the rules hold even without this form.
Future<EmployeeDraft?> showAddEmployeeDialog(BuildContext context) {
  return showDialog<EmployeeDraft>(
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
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _number = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _number.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      EmployeeDraft(
        name: _name.text.trim(),
        email: _email.text.trim(),
        employeeNumber: _number.text.trim(),
      ),
    );
  }

  String? _required(String? value, String message) =>
      (value == null || value.trim().isEmpty) ? message : null;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(AppStrings.addEmployee),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _name,
                autofocus: true,
                maxLength: 60,
                decoration: const InputDecoration(
                  labelText: AppStrings.employeeName,
                  hintText: AppStrings.employeeNameHint,
                ),
                validator: (v) => _required(v, AppStrings.nameRequired),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: AppStrings.email,
                  hintText: AppStrings.emailHint,
                ),
                validator: (v) => _required(v, AppStrings.emailRequired),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _number,
                maxLength: 20,
                decoration: const InputDecoration(
                  labelText: AppStrings.employeeNumber,
                  hintText: AppStrings.employeeNumberHint,
                ),
                validator: (v) =>
                    _required(v, '${AppStrings.employeeNumber} wajib diisi.'),
                onFieldSubmitted: (_) => _submit(),
              ),
            ],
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
