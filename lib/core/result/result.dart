/// Explicit success/failure wrapper so data/domain boundaries never rely on
/// untyped exceptions for expected failures.
sealed class Result<T, E extends Object> {
  const Result();

  bool get isOk => this is Ok<T, E>;
  bool get isErr => this is Err<T, E>;

  R when<R>({
    required R Function(T value) ok,
    required R Function(E error) err,
  }) {
    return switch (this) {
      Ok(:final value) => ok(value),
      Err(:final error) => err(error),
    };
  }
}

final class Ok<T, E extends Object> extends Result<T, E> {
  const Ok(this.value);
  final T value;
}

final class Err<T, E extends Object> extends Result<T, E> {
  const Err(this.error);
  final E error;
}
