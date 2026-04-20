import 'package:dio/dio.dart';

/// Base class for all application exceptions.
abstract class AppException implements Exception {
  const AppException({
    required this.message,
    this.details,
    this.originalError,
    this.stackTrace,
  });

  /// User-friendly error message.
  final String message;

  /// Technical details for debugging.
  final String? details;

  /// The original error that caused this exception.
  final Object? originalError;

  /// Stack trace from the original error.
  final StackTrace? stackTrace;

  /// Whether this error is recoverable (can retry).
  bool get isRecoverable => true;

  @override
  String toString() => 'AppException: $message${details != null ? ' ($details)' : ''}';
}

/// Network connectivity errors (no internet, DNS failure, etc).
class NetworkException extends AppException {
  const NetworkException({
    super.message = 'Sin conexión a internet. Revisa tu red e intenta de nuevo.',
    super.details,
    super.originalError,
    super.stackTrace,
  });

  @override
  bool get isRecoverable => true;
}

/// Connection timeout errors.
class TimeoutException extends AppException {
  const TimeoutException({
    super.message = 'Tiempo de conexión agotado. Intenta de nuevo.',
    super.details,
    super.originalError,
    super.stackTrace,
  });

  @override
  bool get isRecoverable => true;
}

/// Server errors (5xx status codes).
class ServerException extends AppException {
  const ServerException({
    super.message = 'Servidor temporalmente no disponible. Intenta más tarde.',
    super.details,
    super.originalError,
    super.stackTrace,
    this.statusCode,
  });

  final int? statusCode;

  @override
  bool get isRecoverable => true;
}

/// Authentication errors (401, token expired).
class AuthException extends AppException {
  const AuthException({
    super.message = 'Tu sesión expiró. Inicia sesión de nuevo.',
    super.details,
    super.originalError,
    super.stackTrace,
    this.statusCode,
    this.requiresReauth = false,
  });

  final int? statusCode;

  /// Whether the user needs to re-authenticate.
  final bool requiresReauth;

  @override
  bool get isRecoverable => !requiresReauth;
}

/// Authorization errors (403, forbidden).
class ForbiddenException extends AppException {
  const ForbiddenException({
    super.message = 'No tienes permiso para realizar esta acción.',
    super.details,
    super.originalError,
    super.stackTrace,
  });

  @override
  bool get isRecoverable => false;
}

/// Resource not found errors (404).
class NotFoundException extends AppException {
  const NotFoundException({
    super.message = 'El recurso solicitado no fue encontrado.',
    super.details,
    super.originalError,
    super.stackTrace,
    this.resourceType,
  });

  /// Type of resource that was not found (e.g., "user", "group").
  final String? resourceType;

  @override
  bool get isRecoverable => false;
}

/// Validation errors (400, bad request).
class ValidationException extends AppException {
  const ValidationException({
    super.message = 'Solicitud inválida. Revisa tu información.',
    super.details,
    super.originalError,
    super.stackTrace,
    this.fieldErrors,
  });

  /// Map of field names to error messages.
  final Map<String, List<String>>? fieldErrors;

  @override
  bool get isRecoverable => false;

  /// Get the first error message for a field.
  String? errorForField(String field) {
    final errors = fieldErrors?[field];
    return errors?.isNotEmpty == true ? errors!.first : null;
  }

  /// Get all field errors as a single string.
  String get allErrors {
    if (fieldErrors == null || fieldErrors!.isEmpty) return message;
    return fieldErrors!.entries
        .map((e) => '${e.key}: ${e.value.join(", ")}')
        .join('\n');
  }
}

/// Conflict errors (409, e.g. duplicate resource, already exists).
class ConflictException extends AppException {
  const ConflictException({
    super.message = 'Esta acción entra en conflicto con datos existentes. Actualiza e intenta de nuevo.',
    super.details,
    super.originalError,
    super.stackTrace,
    this.resourceType,
  });

  /// Type of resource causing the conflict (e.g., "group_membership", "friendship").
  final String? resourceType;

  @override
  bool get isRecoverable => false;
}

/// Rate limiting errors (429).
class RateLimitException extends AppException {
  const RateLimitException({
    super.message = 'Demasiadas solicitudes. Espera un momento e intenta de nuevo.',
    super.details,
    super.originalError,
    super.stackTrace,
    this.retryAfter,
  });

  /// Seconds to wait before retrying.
  final int? retryAfter;

  @override
  bool get isRecoverable => true;
}

/// Request cancelled by user.
class CancelledException extends AppException {
  const CancelledException({
    super.message = 'Solicitud cancelada.',
    super.details,
    super.originalError,
    super.stackTrace,
  });

  @override
  bool get isRecoverable => false;
}

/// Unknown/unexpected errors.
class UnknownException extends AppException {
  const UnknownException({
    super.message = 'Ocurrió un error inesperado. Intenta de nuevo.',
    super.details,
    super.originalError,
    super.stackTrace,
  });

  @override
  bool get isRecoverable => true;
}

/// Firebase authentication specific errors.
class FirebaseAuthException extends AppException {
  const FirebaseAuthException({
    required super.message,
    super.details,
    super.originalError,
    super.stackTrace,
    this.code,
  });

  final String? code;

  @override
  bool get isRecoverable => false;

  /// Create from Firebase error code.
  factory FirebaseAuthException.fromCode(String code, {Object? originalError, StackTrace? stackTrace}) {
    final message = switch (code) {
      'invalid-email' => 'Dirección de email inválida.',
      'user-disabled' => 'Esta cuenta ha sido deshabilitada.',
      'user-not-found' => 'No se encontró una cuenta con este email.',
      'wrong-password' => 'Contraseña incorrecta.',
      'invalid-credential' => 'Email o contraseña inválidos.',
      'email-already-in-use' => 'Ya existe una cuenta con este email.',
      'weak-password' => 'La contraseña es muy débil. Usa al menos 6 caracteres.',
      'operation-not-allowed' => 'Este método de inicio de sesión no está habilitado.',
      'too-many-requests' => 'Demasiados intentos. Intenta más tarde.',
      'network-request-failed' => 'Error de red. Revisa tu conexión.',
      'requires-recent-login' => 'Inicia sesión de nuevo para completar esta acción.',
      _ => 'Autenticación fallida. Intenta de nuevo.',
    };
    return FirebaseAuthException(
      message: message,
      code: code,
      originalError: originalError,
      stackTrace: stackTrace,
    );
  }
}

/// Converts DioException to typed AppException.
AppException mapDioException(DioException error) {
  final statusCode = error.response?.statusCode;
  final responseData = error.response?.data;

  // Extract error details from response
  String? details;
  Map<String, List<String>>? fieldErrors;

  if (responseData is Map<String, dynamic>) {
    // Check for DRF-style error response
    if (responseData.containsKey('detail')) {
      details = responseData['detail']?.toString();
    } else if (responseData.containsKey('message')) {
      details = responseData['message']?.toString();
    } else if (responseData.containsKey('error')) {
      details = responseData['error']?.toString();
    }

    // Parse field errors for validation exceptions
    fieldErrors = <String, List<String>>{};
    for (final entry in responseData.entries) {
      if (entry.value is List) {
        fieldErrors[entry.key] = (entry.value as List).map((e) => e.toString()).toList();
      } else if (entry.value is String && entry.key != 'detail' && entry.key != 'message') {
        fieldErrors[entry.key] = [entry.value as String];
      }
    }
    if (fieldErrors.isEmpty) fieldErrors = null;
  }

  switch (error.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
      return TimeoutException(
        originalError: error,
        stackTrace: error.stackTrace,
        details: 'Connection timed out after ${error.requestOptions.connectTimeout?.inSeconds}s',
      );

    case DioExceptionType.connectionError:
      return NetworkException(
        originalError: error,
        stackTrace: error.stackTrace,
        details: error.message,
      );

    case DioExceptionType.cancel:
      return CancelledException(
        originalError: error,
        stackTrace: error.stackTrace,
      );

    case DioExceptionType.badResponse:
      switch (statusCode) {
        case 400:
          return ValidationException(
            message: details ?? 'Solicitud inválida. Revisa tu información.',
            details: details,
            originalError: error,
            stackTrace: error.stackTrace,
            fieldErrors: fieldErrors,
          );
        case 401:
          return AuthException(
            message: details ?? 'Tu sesión expiró. Inicia sesión de nuevo.',
            statusCode: statusCode,
            requiresReauth: true,
            originalError: error,
            stackTrace: error.stackTrace,
          );
        case 403:
          return ForbiddenException(
            message: details ?? 'No tienes permiso para realizar esta acción.',
            originalError: error,
            stackTrace: error.stackTrace,
          );
        case 404:
          return NotFoundException(
            message: details ?? 'El recurso solicitado no fue encontrado.',
            originalError: error,
            stackTrace: error.stackTrace,
          );
        case 409:
          return ConflictException(
            message: details ?? 'Esta acción entra en conflicto con datos existentes. Actualiza e intenta de nuevo.',
            originalError: error,
            stackTrace: error.stackTrace,
          );
        case 429:
          final retryAfter = error.response?.headers['retry-after']?.firstOrNull;
          return RateLimitException(
            originalError: error,
            stackTrace: error.stackTrace,
            retryAfter: retryAfter != null ? int.tryParse(retryAfter) : null,
          );
        case 500:
        case 502:
        case 503:
        case 504:
          return ServerException(
            message: 'Error del servidor. Intenta más tarde.',
            statusCode: statusCode,
            originalError: error,
            stackTrace: error.stackTrace,
            details: 'HTTP $statusCode',
          );
        default:
          return UnknownException(
            message: details ?? 'Ocurrió un error inesperado.',
            details: 'HTTP $statusCode',
            originalError: error,
            stackTrace: error.stackTrace,
          );
      }

    case DioExceptionType.badCertificate:
      return NetworkException(
        message: 'Error de certificado de seguridad. Revisa tu conexión.',
        originalError: error,
        stackTrace: error.stackTrace,
      );

    case DioExceptionType.unknown:
      // Check for network errors in the message
      final errorMsg = error.message?.toLowerCase() ?? '';
      if (errorMsg.contains('socket') ||
          errorMsg.contains('connection') ||
          errorMsg.contains('network') ||
          errorMsg.contains('host')) {
        return NetworkException(
          originalError: error,
          stackTrace: error.stackTrace,
          details: error.message,
        );
      }
      return UnknownException(
        details: error.message,
        originalError: error,
        stackTrace: error.stackTrace,
      );
  }
}

/// Maps any error to an AppException.
AppException mapError(Object error, [StackTrace? stackTrace]) {
  if (error is AppException) return error;
  if (error is DioException) return mapDioException(error);

  final errorStr = error.toString().toLowerCase();

  if (errorStr.contains('socket') ||
      errorStr.contains('network') ||
      errorStr.contains('connection refused') ||
      errorStr.contains('host lookup')) {
    return NetworkException(
      originalError: error,
      stackTrace: stackTrace,
      details: error.toString(),
    );
  }

  if (errorStr.contains('timeout')) {
    return TimeoutException(
      originalError: error,
      stackTrace: stackTrace,
    );
  }

  return UnknownException(
    details: error.toString(),
    originalError: error,
    stackTrace: stackTrace,
  );
}
