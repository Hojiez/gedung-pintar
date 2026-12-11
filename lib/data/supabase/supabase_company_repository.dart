import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/result.dart';
import '../../models/app_user.dart';
import '../../models/company.dart';
import '../../models/employee_draft.dart';
import '../repositories/company_repository.dart';
import 'supabase_support.dart';

class SupabaseCompanyRepository implements CompanyRepository {
  SupabaseCompanyRepository(this._client);
  final SupabaseClient _client;

  @override
  Future<Result<List<Company>>> listCompaniesInMyBuilding(
    AppUser requester,
  ) async {
    if (requester.role != UserRole.adminGedung) {
      return const Result.err(PermissionDenied());
    }
    return guard(() async {
      final rows = await _client
          .from('companies')
          .select()
          .eq('building_id', requester.buildingId)
          .order('name');
      return [for (final r in rows) companyFromRow(r)];
    });
  }

  @override
  Future<Result<Company>> getMyCompany(AppUser requester) async {
    final companyId = requester.companyId;
    if (companyId == null) return const Result.err(NotFound());
    return guard(
      () async => companyFromRow(
        await _client.from('companies').select().eq('id', companyId).single(),
      ),
    );
  }

  @override
  Future<Result<NewCompany>> createCompany(
    AppUser requester, {
    required String name,
    required List<int> floors,
    required String hrName,
    required String hrEmail,
  }) async {
    if (requester.role != UserRole.adminGedung) {
      return const Result.err(PermissionDenied());
    }
    return guard(() async {
      final out =
          await _client.rpc(
                'admin_create_company',
                params: {
                  'p_name': name,
                  'p_floors': floors,
                  'p_hr_name': hrName,
                  'p_hr_email': hrEmail,
                },
              )
              as Map<String, dynamic>;
      final company = companyFromRow(
        await _client
            .from('companies')
            .select()
            .eq('id', out['company_id'] as String)
            .single(),
      );
      return NewCompany(
        company: company,
        hr: NewEmployeeAccount(
          user: AppUser(
            id: out['hr_id'] as String,
            buildingId: company.buildingId,
            companyId: company.id,
            role: UserRole.hr,
            name: out['hr_name'] as String,
            email: out['hr_email'] as String,
            employeeNumber: 'HR-001',
            mustChangePassword: true,
          ),
          temporaryPassword: out['password'] as String,
        ),
      );
    });
  }
}
