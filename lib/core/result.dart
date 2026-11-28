import 'errors/app_failure.dart';

export 'errors/app_failure.dart';

/// The return type of every repository method.
///
/// Instead of throwing exceptions, a repository returns either
/// [Ok] with a value or [Err] with an [AppFailure]. The caller must handle
/// both, which makes errors such as "not enough points" impossible to forget.
/// This follows the Result pattern in Flutter's official architecture guide.
sealed class Result<T> {
  const Result();

  const factory Result.ok(T value) = Ok<T>;
  const factory Result.err(AppFailure failure) = Err<T>;
}

final class Ok<T> extends Result<T> {
  const Ok(this.value);
  final T value;
}

final class Err<T> extends Result<T> {
  const Err(this.failure);
  final AppFailure failure;
}
