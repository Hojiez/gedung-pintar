/// What a user is allowed to see and do. Decides which menu is shown.
enum UserRole { adminGedung, hr, employee }

/// An account in the app. Named `AppUser` to avoid clashing with other
/// libraries that also define `User`.
///
/// [companyId] is null for the building admin, who belongs to the building
/// and not to a single company.
class AppUser {
  const AppUser({
    required this.id,
    required this.buildingId,
    required this.companyId,
    required this.role,
    required this.name,
    required this.email,
    this.employeeNumber,
  });

  final String id;
  final String buildingId;
  final String? companyId;
  final UserRole role;
  final String name;

  /// Login name. Unique across the whole app.
  final String email;

  /// The company's own staff number, e.g. "EMP-001". Null for the admin.
  final String? employeeNumber;
}
