sealed class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => message;
}

final class NetworkException extends AppException {
  const NetworkException(super.message);
}

final class ServerException extends AppException {
  const ServerException(super.message);
}

final class ClientException extends AppException {
  const ClientException(super.message, this.statusCode, {this.errors});

  final int statusCode;
  final Map<String, dynamic>? errors;
}

final class UnknownException extends AppException {
  const UnknownException(super.message);
}
