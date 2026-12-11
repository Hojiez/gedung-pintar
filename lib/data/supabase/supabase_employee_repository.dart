import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/result.dart';
import '../../models/app_user.dart';
import '../../models/employee_draft.dart';
import '../repositories/employee_repository.dart';
import 'supabase_support.dart';

/// HR's employee list. Accounts are created by the `create_employees`
/// database function, which takes the company from the logged-in HR user.
class SupabaseEmployeeRepository implements EmployeeRepository {
  SupabaseEmployeeRepository(this._client);
  final SupabaseClient _client;

  static const maxImportRows = 500;

  @override
  Future<Result<List<AppUser>>> listMyCompanyEmployees(
    AppUser requester,
  ) async {
    final companyId = requester.companyId;
    if (requester.role != UserRole.hr || companyId == null) {
      return const Result.err(PermissionDenied());
    }
    return guard(() async {
      final rows = await _client
          .from('profiles')
          .select()
          .eq('company_id', companyId)
          .eq('role', 'employee')
          .order('employee_number');
      return [for (final r in rows) userFromRow(r)];
    });
  }

  @override
  Future<Result<NewEmployeeAccount>> addEmployee(
    AppUser requester,
    EmployeeDraft draft,
  ) async => switch (await _create(requester, [draft])) {
    Ok(:final value) => Result.ok(value.single),
    // One row: show its message directly.
    Err(failure: ImportFailure(:final errors)) => Result.err(
      ValidationFailure(errors.first.message),
    ),
    Err(:final failure) => Result.err(failure),
  };

  @override
  Future<Result<List<NewEmployeeAccount>>> importEmployees(
    AppUser requester,
    List<EmployeeDraft> drafts,
  ) async {
    if (drafts.isEmpty) {
      return const Result.err(
        ValidationFailure('File tidak berisi data karyawan.'),
      );
    }
    if (drafts.length > maxImportRows) {
      return const Result.err(
        ValidationFailure('Maksimal $maxImportRows karyawan per file.'),
      );
    }
    return _create(requester, drafts);
  }

  Future<Result<List<NewEmployeeAccount>>> _create(
    AppUser requester,
    List<EmployeeDraft> drafts,
  ) async {
    final result = await guard(
      () async => await _client.rpc(
        'create_employees',
        params: {
          'p_rows': [
            for (final d in drafts)
              {
                'name': d.name,
                'email': d.email,
                if (d.floor != null) 'floor': d.floor,
              },
          ],
        },
      ) as Row,
    );
    if (result case Err(:final failure)) return Result.err(failure);
    final body = (result as Ok<Row>).value;

    if (body['errors'] case final List errors) {
      return Result.err(
        ImportFailure([
          for (final e in errors.cast<Row>())
            RowError(row: e['row'] as int, message: e['message'] as String),
        ]),
      );
    }
    return Result.ok([
      for (final a in (body['accounts'] as List).cast<Row>())
        NewEmployeeAccount(
          user: AppUser(
            id: a['id'] as String,
            buildingId: requester.buildingId,
            companyId: requester.companyId,
            role: UserRole.employee,
            name: a['name'] as String,
            email: a['email'] as String,
            employeeNumber: a['employee_number'] as String,
            floor: (a['floor'] as num?)?.toInt(),
            mustChangePassword: true,
          ),
          temporaryPassword: a['password'] as String,
        ),
    ]);
  }

  @override
  Future<Result<String?>> getInitialPassword(
    AppUser requester,
    String employeeId,
  ) async {
    if (requester.role != UserRole.hr || requester.companyId == null) {
      return const Result.err(PermissionDenied());
    }
    return guard<String?>(
      () async => await _client.rpc(
        'get_employee_initial_password',
        params: {'p_employee_id': employeeId},
      ) as String?,
    );
  }

  @override
  Future<Result<void>> requestPasswordReset(
    AppUser requester,
    String employeeId,
  ) async {
    if (requester.role != UserRole.hr || requester.companyId == null) {
      return const Result.err(PermissionDenied());
    }
    return guard<void>(
      () async => await _client.rpc(
        'request_employee_password_reset',
        params: {'p_employee_id': employeeId},
      ),
    );
  }
}
