/// Uniform wrapper for every backend call so the UI never has to guess
/// what shape a response is in. `success` mirrors the backend's own
/// {success: bool} envelope; `statusCode` lets callers branch on things
/// like 409 (already marked) vs 404 (not found) vs network failure (0).
class ApiResult<T> {
  final bool success;
  final int statusCode;
  final String message;
  final T? data;

  ApiResult({
    required this.success,
    required this.statusCode,
    required this.message,
    this.data,
  });

  bool get isNetworkError => statusCode == 0;
  bool get isUnauthorized => statusCode == 401 || statusCode == 403;
}
