import '../../../core/csv/csv_codec.dart';
import '../../../core/result.dart';
import '../../../models/employee_draft.dart';

/// The agreed CSV format for importing employees. HR downloads the
/// template, fills it in Excel, and uploads it again.
abstract final class EmployeeCsv {
  /// Columns HR fills in. The employee number is assigned automatically,
  /// so an extra column in an older file is ignored.
  static const columns = ['nama', 'email'];

  /// Header row only, ready to fill in.
  static String get template => CsvCodec.encode([columns]);

  /// Reads an uploaded file. Checks the header and turns each non-empty
  /// row into an [EmployeeDraft]. Row content is validated later by the
  /// repository, which knows about existing emails and numbers.
  static Result<List<EmployeeDraft>> parse(String text) {
    final rows = CsvCodec.decode(text)
        .where((row) => row.any((cell) => cell.trim().isNotEmpty))
        .toList();
    if (rows.isEmpty) {
      return const Result.err(ValidationFailure('File kosong.'));
    }
    final header = rows.first.map((c) => c.trim().toLowerCase()).toList();
    final headerOk =
        header.length >= columns.length &&
        [for (var i = 0; i < columns.length; i++) header[i] == columns[i]]
            .every((ok) => ok);
    if (!headerOk) {
      return Result.err(
        ValidationFailure(
          'Format kolom tidak sesuai. Baris pertama harus: ${columns.join(', ')}. '
          'Gunakan tombol Template CSV.',
        ),
      );
    }
    String cell(List<String> row, int i) => i < row.length ? row[i].trim() : '';
    return Result.ok([
      for (final row in rows.skip(1))
        EmployeeDraft(name: cell(row, 0), email: cell(row, 1)),
    ]);
  }

  /// The created accounts with temporary passwords, for HR to download.
  static String credentials(List<NewEmployeeAccount> accounts) =>
      CsvCodec.encode([
        [...columns, 'nomor_karyawan', 'password_sementara'],
        for (final a in accounts)
          [
            a.user.name,
            a.user.email,
            a.user.employeeNumber ?? '',
            a.temporaryPassword,
          ],
      ]);
}
