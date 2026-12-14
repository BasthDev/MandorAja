sealed class ServiceResult<T> {
  const ServiceResult();

  bool get isOk => this is ServiceOk<T>;
  bool get isErr => this is ServiceErr<T>;

  T? get dataOrNull => switch (this) {
        ServiceOk<T>(:final data) => data,
        ServiceErr<T>() => null,
      };

  String? get errorOrNull => switch (this) {
        ServiceOk<T>() => null,
        ServiceErr<T>(:final message) => message,
      };
}

final class ServiceOk<T> extends ServiceResult<T> {
  const ServiceOk(this.data);
  final T data;
}

final class ServiceErr<T> extends ServiceResult<T> {
  const ServiceErr(this.message, [this.code]);
  final String message;
  final String? code;
}
