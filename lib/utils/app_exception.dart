class AppException implements Exception {
  final String message;
  final String? code;
  final dynamic originalException;

  AppException({
    required this.message,
    this.code,
    this.originalException,
  });

  @override
  String toString() =>
      'AppException: $message${code != null ? ' ($code)' : ''}';
}

class NetworkException extends AppException {
  NetworkException({super.message = 'Network error'})
      : super(code: 'NETWORK_ERROR');
}

class AuthException extends AppException {
  AuthException({required super.message}) : super(code: 'AUTH_ERROR');
}

class DataException extends AppException {
  DataException({required super.message}) : super(code: 'DATA_ERROR');
}
