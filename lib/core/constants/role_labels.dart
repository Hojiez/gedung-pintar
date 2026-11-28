import '../../models/app_user.dart';

/// Indonesian display name of each role.
extension UserRoleLabel on UserRole {
  String get label => switch (this) {
    UserRole.adminGedung => 'Admin Gedung',
    UserRole.hr => 'HR',
    UserRole.employee => 'Karyawan',
  };
}
