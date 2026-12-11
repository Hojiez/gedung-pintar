import 'package:flutter_test/flutter_test.dart';
import 'package:gedung_pintar/data/mock/mock_employee_repository.dart';
import 'package:gedung_pintar/models/employee_draft.dart';

import '../helpers.dart';

void main() {
  test('an employee gets a floor of their company, and no other', () async {
    final db = freshDb();
    final repo = MockEmployeeRepository(db);
    final hr = userById(db, 'user-hr-a'); // PT Contoh Satu: floors 3 and 4

    final ok = unwrap(
      await repo.addEmployee(
        hr,
        const EmployeeDraft(name: 'Nando', email: 'n@x.test', floor: 4),
      ),
    );
    expect(ok.user.floor, 4);

    final failure = failureOf(
      await repo.addEmployee(
        hr,
        const EmployeeDraft(name: 'Budi', email: 'b@x.test', floor: 9),
      ),
    );
    expect(failure.message, contains('Lantai 9'));

    // No floor is fine (CSV imports, older accounts).
    expect(
      unwrap(
        await repo.addEmployee(
          hr,
          const EmployeeDraft(name: 'Citra', email: 'c@x.test'),
        ),
      ).user.floor,
      isNull,
    );
  });
}
