/// Thrown when an API call fails (for example: 400, 401, 404, or 500 error).
class ServerException implements Exception {
  final String message; // Error message from the server
  final int? statusCode; // HTTP status code like 401 or 500 (optional)

  const ServerException({required this.message, this.statusCode});
}

/// Thrown when reading or writing to local storage (like TokenStorage) fails.
class CacheException implements Exception {
  final String message;

  const CacheException({required this.message});
}

/// Thrown when there is no internet connection or the request times out.
class NetworkException implements Exception {
  final String message;

  const NetworkException({
    this.message = 'No internet connection. Please try again.',
  });
}
