import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/layout/breakpoints.dart';
import '../../../core/widgets/app_logo.dart';
import '../../../core/widgets/error_view.dart';
import '../view_models/login_view_model.dart';
import '../widgets/brand_panel.dart';
import '../widgets/demo_account_card.dart';
import '../widgets/email_login_form.dart';

/// Pick a demo account to log in.
/// Wide screens: brand panel + account list. Narrow: account list only.
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= Breakpoints.splitLogin) {
            return Row(
              children: [
                const Expanded(flex: 5, child: BrandPanel()),
                Expanded(
                  flex: 6,
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(48),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: _AccountPicker(),
                      ),
                    ),
                  ),
                ),
              ],
            );
          }
          return SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AppLogo(),
                      const SizedBox(height: 12),
                      Text(
                        AppStrings.tagline,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 40),
                      const _AccountPicker(),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Title, the list of demo accounts, and loading/error states.
class _AccountPicker extends StatelessWidget {
  const _AccountPicker();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<LoginViewModel>();
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          AppStrings.loginTitle,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          AppStrings.loginSubtitle,
          style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 24),
        if (vm.isLoading)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (vm.loadError case final error?)
          ErrorView(message: error.message, onRetry: vm.load)
        else
          for (final account in vm.accounts) ...[
            DemoAccountCard(
              account: account,
              isBusy: vm.signingInUserId == account.user.id,
              onTap: vm.signingInUserId == null
                  ? () => vm.signIn(account.user)
                  : null,
            ),
            const SizedBox(height: 12),
          ],
        const SizedBox(height: 12),
        Row(
          children: [
            const Expanded(child: Divider()),
            Flexible(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  AppStrings.orEmailLogin,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                ),
              ),
            ),
            const Expanded(child: Divider()),
          ],
        ),
        const SizedBox(height: 16),
        EmailLoginForm(
          isBusy: vm.isEmailSigningIn,
          onSubmit: vm.signInWithEmail,
        ),
        if (vm.signInError case final error?) ...[
          const SizedBox(height: 12),
          ErrorView(message: error.message),
        ],
      ],
    );
  }
}
