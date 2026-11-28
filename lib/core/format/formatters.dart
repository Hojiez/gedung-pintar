import 'package:intl/intl.dart';

/// Indonesian number and date formats.
/// `initializeDateFormatting('id_ID')` must run once at startup (main.dart).
abstract final class Formatters {
  static final _number = NumberFormat.decimalPattern('id_ID');
  static final _dateTime = DateFormat('d MMM yyyy, HH:mm', 'id_ID');
  static final _time = DateFormat('HH:mm', 'id_ID');

  /// 1500 -> "1.500"
  static String points(int value) => _number.format(value);

  /// Signed: +150 / −45
  static String signedPoints(int value) =>
      '${value >= 0 ? '+' : '−'}${points(value.abs())}';

  /// 20000 -> "Rp20.000"
  static String rupiah(int value) => 'Rp${_number.format(value)}';

  /// "28 Nov 2026, 08:12"
  static String dateTime(DateTime value) => _dateTime.format(value);

  /// "08:12"
  static String time(DateTime value) => _time.format(value);
}
