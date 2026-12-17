/// Thrown by data sources. Repositories catch these and return a Failure.
class ServerException implements Exception {
  const ServerException(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => 'ServerException($code): $message';
}

class CacheException implements Exception {
  const CacheException(this.message);

  final String message;

  @override
  String toString() => 'CacheException: $message';
}
