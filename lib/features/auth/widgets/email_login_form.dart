import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_strings.dart';
import '../../../data/mock/mock_seed.dart';

/// Email + password login, for employees created by HR.
class EmailLoginForm extends StatefulWidget {
  const EmailLoginForm({
    super.key,
    required this.isBusy,
    required this.onSubmit,
  });

  final bool isBusy;
  final void Function(String email, String password) onSubmit;

  @override
  State<EmailLoginForm> createState() => _EmailLoginFormState();
}

class _EmailLoginFormState extends State<EmailLoginForm> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      widget.onSubmit(_email.text.trim(), _password.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final muted = TextStyle(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
      fontSize: 13,
    );
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: const InputDecoration(labelText: AppStrings.email),
            validator: (v) => (v == null || v.trim().isEmpty)
                ? AppStrings.emailRequired
                : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _password,
            obscureText: true,
            autofillHints: const [AutofillHints.password],
            decoration: const InputDecoration(labelText: AppStrings.password),
            validator: (v) =>
                (v == null || v.isEmpty) ? AppStrings.passwordRequired : null,
            onFieldSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 8),
          // Mock only: remove this hint when real accounts exist.
          Text('${AppStrings.demoPasswordHint} $demoPassword', style: muted),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: widget.isBusy ? null : _submit,
            child: widget.isBusy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text(AppStrings.signIn),
          ),
        ],
      ),
    );
  }
}
