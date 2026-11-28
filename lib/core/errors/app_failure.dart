/// Every expected failure the app can show to the user.
/// `sealed` lets the compiler check that a `switch` handles all cases.
/// Messages are Indonesian because they are shown in the UI.
sealed class AppFailure {
  const AppFailure(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// The user tried to spend more points than they have.
final class InsufficientPoints extends AppFailure {
  const InsufficientPoints({required this.required, required this.available})
    : super('Poin tidak cukup.');

  final int required;
  final int available;
}

/// The user's role or tenant does not allow this action.
final class PermissionDenied extends AppFailure {
  const PermissionDenied([super.message = 'Anda tidak memiliki akses.']);
}

/// The requested data does not exist, or is outside the user's tenant.
final class NotFound extends AppFailure {
  const NotFound([super.message = 'Data tidak ditemukan.']);
}

/// The input is invalid, e.g. an empty name or an empty cart.
final class ValidationFailure extends AppFailure {
  const ValidationFailure(super.message);
}
