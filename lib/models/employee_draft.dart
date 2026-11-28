import 'app_user.dart';

/// Data HR enters for a new employee (from the form or one CSV row).
class EmployeeDraft {
  const EmployeeDraft({
    required this.name,
    required this.email,
    required this.employeeNumber,
  });

  final String name;
  final String email;
  final String employeeNumber;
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
