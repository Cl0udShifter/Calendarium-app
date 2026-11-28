sealed class Result<T, E> {
  const Result();

  bool get isOk => this is Ok<T, E>;
  bool get isErr => this is Err<T, E>;

  T? get valueOrNull => switch (this) {
        Ok<T, E>(value: final v) => v,
        Err<T, E>() => null,
      };

  E? get failureOrNull => switch (this) {
        Ok<T, E>() => null,
        Err<T, E>(failure: final f) => f,
      };

  R fold<R>({
    required R Function(T value) onOk,
    required R Function(E failure) onErr,
  }) {
    return switch (this) {
      Ok<T, E>(value: final v) => onOk(v),
      Err<T, E>(failure: final f) => onErr(f),
    };
  }
}

final class Ok<T, E> extends Result<T, E> {
  const Ok(this.value);

  final T value;
}

final class Err<T, E> extends Result<T, E> {
  const Err(this.failure);

  final E failure;
}
