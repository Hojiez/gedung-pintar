import 'package:flutter_test/flutter_test.dart';
import 'package:gedung_pintar/core/csv/csv_codec.dart';
import 'package:gedung_pintar/features/hr/csv/employee_csv.dart';

import '../helpers.dart';

void main() {
  group('CsvCodec', () {
    test('reads commas, quotes, escaped quotes and CRLF', () {
      final rows = CsvCodec.decode('a,b\r\n"x, y","say ""hi"""\r\n');
      expect(rows, [
        ['a', 'b'],
        ['x, y', 'say "hi"'],
      ]);
    });

    test('reads semicolon files from Indonesian Excel, with BOM', () {
      final rows = CsvCodec.decode('﻿nama;email\nBudi;b@x.test');
      expect(rows, [
        ['nama', 'email'],
        ['Budi', 'b@x.test'],
      ]);
    });

    test('encode quotes when needed and blocks formulas', () {
      expect(
        CsvCodec.encode([
          ['a,b', '=SUM(A1)', 'ok'],
        ]),
        '"a,b",\'=SUM(A1),ok\r\n',
      );
    });

    test('encode then decode gives the same rows', () {
      final rows = [
        ['nama', 'email'],
        ['Siti "Demo"', 's@x.test'],
      ];
      expect(CsvCodec.decode(CsvCodec.encode(rows)), rows);
    });
  });

  group('EmployeeCsv', () {
    test('template is the agreed header', () {
      expect(EmployeeCsv.template, 'nama,email\r\n');
    });

    test('parses rows and skips blank lines', () {
      final drafts = unwrap(
        EmployeeCsv.parse('nama,email\nBudi Demo, budi@x.test \n\n,,\n'),
      );
      expect(drafts, hasLength(1));
      expect(drafts.single.name, 'Budi Demo');
      expect(drafts.single.email, 'budi@x.test');
    });

    test('an older file with a nomor_karyawan column still works', () {
      final drafts = unwrap(
        EmployeeCsv.parse('nama,email,nomor_karyawan\nBudi,b@x.test,X-9\n'),
      );
      expect(drafts.single.email, 'b@x.test');
    });

    test('rejects a file with the wrong header', () {
      expect(EmployeeCsv.parse('name,mail\nA,b'), isA<Object>());
      expect(
        failureOf(EmployeeCsv.parse('name,mail\nA,b')).message,
        contains('Format kolom'),
      );
    });

    test('rejects an empty file', () {
      expect(failureOf(EmployeeCsv.parse('')).message, 'File kosong.');
    });
  });
}
