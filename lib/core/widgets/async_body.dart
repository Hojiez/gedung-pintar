import 'package:material_ui/material_ui.dart';

import '../errors/app_failure.dart';
import 'error_view.dart';

/// Shows a spinner while loading, an error with retry on failure,
/// and otherwise the content from [builder].
class AsyncBody extends StatelessWidget {
  const AsyncBody({
    super.key,
    required this.isLoading,
    required this.error,
    required this.onRetry,
    required this.builder,
  });

  final bool isLoading;
  final AppFailure? error;
  final VoidCallback onRetry;
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    if (isLoading) return const Center(child: CircularProgressIndicator());
    if (error case final failure?) {
      return Align(
        alignment: Alignment.topCenter,
        child: ErrorView(message: failure.message, onRetry: onRetry),
      );
    }
    return builder(context);
  }
}
