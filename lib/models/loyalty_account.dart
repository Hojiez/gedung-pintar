/// The current points balance of one user.
class LoyaltyAccount {
  const LoyaltyAccount({required this.userId, required this.points});

  final String userId;
  final int points;

  LoyaltyAccount copyWith({int? points}) =>
      LoyaltyAccount(userId: userId, points: points ?? this.points);
}

/// Summary of an employee's points shown in the building admin panel.
class EmployeePointSummary {
  const EmployeePointSummary({
    required this.userId,
    required this.name,
    required this.email,
    required this.employeeNumber,
    required this.companyId,
    required this.companyName,
    required this.points,
  });

  final String userId;
  final String name;
  final String email;
  final String? employeeNumber;
  final String? companyId;
  final String companyName;
  final int points;

  EmployeePointSummary copyWith({int? points}) => EmployeePointSummary(
    userId: userId,
    name: name,
    email: email,
    employeeNumber: employeeNumber,
    companyId: companyId,
    companyName: companyName,
    points: points ?? this.points,
  );
}
