import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/widgets/page_scaffold.dart';

/// Shown once after the first login on a device. The router keeps the user
/// here until the terms are accepted.
class TermsScreen extends StatefulWidget {
  const TermsScreen({super.key});

  @override
  State<TermsScreen> createState() => _TermsScreenState();
}

class _TermsScreenState extends State<TermsScreen> {
  bool _agreed = false;

  @override
  Widget build(BuildContext context) {
    final session = context.read<SessionController>();
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: PageScaffold(
          title: AppStrings.termsTitle,
          maxWidth: 640,
          child: Column(
            children: [
              Expanded(
                child: Card(
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      for (final (heading, body) in AppStrings.termsSections) ...[
                        Text(
                          heading,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(body),
                        const SizedBox(height: 16),
                      ],
                    ],
                  ),
                ),
              ),
              CheckboxListTile(
                value: _agreed,
                onChanged: (v) => setState(() => _agreed = v ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                title: const Text(AppStrings.termsAgree),
              ),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: session.signOut,
                      child: const Text(AppStrings.termsDecline),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: _agreed ? session.acceptTerms : null,
                      child: const Text(AppStrings.termsContinue),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
