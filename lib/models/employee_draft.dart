import 'app_user.dart';

/// Data HR enters for a new employee (from the form or one CSV row).
/// The employee number is not entered: it is assigned automatically.
class EmployeeDraft {
  const EmployeeDraft({required this.name, required this.email, this.floor});

  final String name;
  final String email;

  /// The floor the employee works on, one of the company's floors. Optional
  /// (a CSV import has none).
  final int? floor;
}

/// A newly created employee and the temporary password to hand over.
/// The password is shown to HR once and never stored in the app's state.
class NewEmployeeAccount {
  const NewEmployeeAccount({
    required this.user,
    required this.temporaryPassword,
  });

  final AppUser user;
  final String temporaryPassword;
}
