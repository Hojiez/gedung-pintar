import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/result.dart';
import '../../models/app_user.dart';
import '../../models/company.dart';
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
}
