/// Every expected failure the app can show to the user.
/// `sealed` lets the compiler check that a `switch` handles all cases.
/// Messages are Indonesian because they are shown in the UI.
sealed class AppFailure {
  const AppFailure(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// The server could not be reached or answered unexpectedly.
final class ServerFailure extends AppFailure {
  const ServerFailure([
    super.message =
        'Gagal terhubung ke server. Periksa internet lalu coba lagi.',
  ]);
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

/// The payment provider could not be reached or refused the payment.
final class PaymentFailure extends AppFailure {
  const PaymentFailure([
    super.message = 'Pembayaran belum tersedia. Coba lagi nanti.',
  ]);
}

/// The input is invalid, e.g. an empty name or an empty cart.
final class ValidationFailure extends AppFailure {
  const ValidationFailure(super.message);
}

/// One invalid row in an imported file. [row] is the line number in the
/// file, so HR can find it in Excel (the header is line 1).
class RowError {
  const RowError({required this.row, required this.message});

  final int row;
  final String message;
}

/// An import was rejected. Nothing was saved.
final class ImportFailure extends AppFailure {
  const ImportFailure(this.errors)
    : super('Ada data yang salah. Tidak ada yang disimpan.');

  final List<RowError> errors;
}
