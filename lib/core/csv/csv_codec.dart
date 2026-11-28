/// A small CSV reader and writer (RFC 4180), written by hand so there is
/// no extra package to explain.
///
/// Reading accepts both `,` and `;` as separators, because Excel with
/// Indonesian regional settings saves CSV files with `;`.
abstract final class CsvCodec {
  /// Parses [text] into rows of fields.
  static List<List<String>> decode(String text) {
    var input = text;
    if (input.startsWith('﻿')) input = input.substring(1); // Excel BOM
    final delimiter = _detectDelimiter(input);

    final rows = <List<String>>[];
    var row = <String>[];
    final field = StringBuffer();
    var inQuotes = false;

    for (var i = 0; i < input.length; i++) {
      final char = input[i];
      if (inQuotes) {
        if (char == '"') {
          if (i + 1 < input.length && input[i + 1] == '"') {
            field.write('"'); // escaped quote
            i++;
          } else {
            inQuotes = false;
          }
        } else {
          field.write(char);
        }
      } else if (char == '"') {
        inQuotes = true;
      } else if (char == delimiter) {
        row.add(field.toString());
        field.clear();
      } else if (char == '\n' || char == '\r') {
        if (char == '\r' && i + 1 < input.length && input[i + 1] == '\n') i++;
        row.add(field.toString());
        field.clear();
        rows.add(row);
        row = <String>[];
      } else {
        field.write(char);
      }
    }
    if (field.isNotEmpty || row.isNotEmpty) {
      row.add(field.toString());
      rows.add(row);
    }
    return rows;
  }

  /// Turns rows into CSV text with `,` separators and CRLF line endings.
  static String encode(List<List<String>> rows) =>
      '${rows.map((row) => row.map(_escape).join(',')).join('\r\n')}\r\n';

  static String _escape(String value) {
    // Stop spreadsheet formula injection (a cell starting with = + - @).
    var safe = value;
    if (safe.isNotEmpty && '=+-@'.contains(safe[0])) safe = "'$safe";
    final needsQuotes = safe.contains(RegExp('[",\r\n;]'));
    return needsQuotes ? '"${safe.replaceAll('"', '""')}"' : safe;
  }

  /// Picks `;` when the first line has more semicolons than commas.
  static String _detectDelimiter(String text) {
    final firstLine = text.split(RegExp(r'\r?\n')).first;
    final commas = ','.allMatches(firstLine).length;
    final semicolons = ';'.allMatches(firstLine).length;
    return semicolons > commas ? ';' : ',';
  }
}
