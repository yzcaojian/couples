class ApiException implements Exception {
  ApiException({required this.code, required this.message, this.statusCode});

  final int code;
  final String message;
  final int? statusCode;

  @override
  String toString() => 'ApiException($code): $message';
}

class ApiResponse<T> {
  ApiResponse({required this.code, required this.message, this.data});

  final int code;
  final String message;
  final T? data;

  bool get ok => code == 0;
}
