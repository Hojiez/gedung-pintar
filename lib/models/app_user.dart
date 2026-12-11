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
    this.avatarUrl,
    this.phone,
    this.floor,
    this.mustChangePassword = false,
    this.passwordResetRequestedAt,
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

  /// Optional profile picture URL.
  final String? avatarUrl;

  /// Optional phone number.
  final String? phone;

  /// The floor the employee works on (one of the company's floors), if HR set it.
  final int? floor;

  /// True for newly created employee accounts until they set their own password.
  final bool mustChangePassword;

  /// Set when HR requests a password reset; cleared once the user changes it.
  final DateTime? passwordResetRequestedAt;

  bool get needsPasswordChange =>
      mustChangePassword || passwordResetRequestedAt != null;

  AppUser copyWith({
    String? buildingId,
    String? name,
    String? avatarUrl,
    bool clearAvatarUrl = false,
    String? phone,
    bool clearPhone = false,
    bool? mustChangePassword,
    DateTime? passwordResetRequestedAt,
    bool clearPasswordResetRequestedAt = false,
  }) => AppUser(
    id: id,
    buildingId: buildingId ?? this.buildingId,
    companyId: companyId,
    role: role,
    name: name ?? this.name,
    email: email,
    employeeNumber: employeeNumber,
    avatarUrl: clearAvatarUrl ? null : (avatarUrl ?? this.avatarUrl),
    phone: clearPhone ? null : (phone ?? this.phone),
    floor: floor,
    mustChangePassword: mustChangePassword ?? this.mustChangePassword,
    passwordResetRequestedAt: clearPasswordResetRequestedAt
        ? null
        : (passwordResetRequestedAt ?? this.passwordResetRequestedAt),
  );
}
