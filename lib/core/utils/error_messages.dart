import '../exceptions/app_exceptions.dart';

/// User-friendly error messages for common error scenarios.
class ErrorMessages {
  ErrorMessages._();

  // Network errors
  static const networkUnavailable = 'Sin conexión a internet. Revisa tu red e intenta de nuevo.';
  static const connectionTimeout = 'Tiempo de conexión agotado. Intenta de nuevo.';
  static const serverUnavailable = 'Servidor temporalmente no disponible. Intenta más tarde.';

  // Auth errors
  static const sessionExpired = 'Tu sesión expiró. Inicia sesión de nuevo.';
  static const unauthorized = 'No tienes permiso para realizar esta acción.';
  static const invalidCredentials = 'Email o contraseña inválidos.';

  // Profile errors
  static const profileLoadFailed = 'No se pudo cargar tu perfil. Desliza para actualizar.';
  static const profileSaveFailed = 'No se pudo guardar tu perfil. Intenta de nuevo.';
  static const profileNotFound = 'Perfil no encontrado. Completa la configuración de tu perfil.';

  // User errors
  static const userLoadFailed = 'No se pudieron cargar los datos del usuario. Desliza para actualizar.';
  static const userNotFound = 'Cuenta no encontrada. Intenta iniciar sesión de nuevo.';
  static const userSyncFailed = 'No se pudo sincronizar tu cuenta. Algunas funciones pueden estar limitadas.';

  // Group errors
  static const groupsLoadFailed = 'No se pudieron cargar tus grupos. Desliza para actualizar.';
  static const groupLoadFailed = 'No se pudieron cargar los detalles del grupo. Desliza para actualizar.';
  static const groupCreateFailed = 'No se pudo crear el grupo. Intenta de nuevo.';
  static const groupUpdateFailed = 'No se pudo actualizar el grupo. Intenta de nuevo.';
  static const groupDeleteFailed = 'No se pudo eliminar el grupo. Intenta de nuevo.';
  static const groupNotFound = 'Grupo no encontrado. Puede haber sido eliminado.';

  // Friends errors
  static const friendsLoadFailed = 'No se pudieron cargar tus amigos. Desliza para actualizar.';
  static const friendRequestFailed = 'No se pudo enviar la solicitud de amistad. Intenta de nuevo.';
  static const friendNotFound = 'Usuario no encontrado.';

  // Blitz errors
  static const blitzLoadFailed = 'No se pudo cargar la sesión Blitz. Intenta de nuevo.';
  static const blitzStartFailed = 'No se pudo iniciar Blitz. Intenta de nuevo.';
  static const blitzInteractionFailed = 'No se pudo registrar tu respuesta. Intenta de nuevo.';
  static const blitzExpired = 'Esta sesión Blitz ha expirado.';
  static const noActiveBlitz = 'No se encontró una sesión Blitz activa.';

  // Match errors
  static const matchesLoadFailed = 'No se pudieron cargar tus matches. Desliza para actualizar.';
  static const matchCreateFailed = 'No se pudo crear el match. Intenta de nuevo.';
  static const matchNotFound = 'Match no encontrado.';

  // Chat errors
  static const chatLoadFailed = 'No se pudo cargar el chat. Desliza para actualizar.';
  static const messageSendFailed = 'No se pudo enviar el mensaje. Toca para reintentar.';
  static const messagesLoadFailed = 'No se pudieron cargar los mensajes. Desliza para actualizar.';

  // Photo errors
  static const photoUploadFailed = 'No se pudo subir la foto. Intenta de nuevo.';
  static const photoDeleteFailed = 'No se pudo eliminar la foto. Intenta de nuevo.';
  static const photoTooLarge = 'La foto es muy grande. El tamaño máximo es 10MB.';
  static const invalidPhotoFormat = 'Formato de foto inválido. Usa JPG o PNG.';

  // Notification errors
  static const notificationsLoadFailed = 'No se pudieron cargar las notificaciones. Desliza para actualizar.';
  static const notificationSetupFailed = 'No se pudieron configurar las notificaciones. Podrías perder actualizaciones importantes.';

  // Generic
  static const genericError = 'Algo salió mal. Intenta de nuevo.';
  static const unknownError = 'Ocurrió un error inesperado.';
  static const operationFailed = 'La operación falló. Intenta de nuevo.';
  static const saveFailed = 'No se pudieron guardar los cambios. Intenta de nuevo.';
  static const loadFailed = 'No se pudieron cargar los datos. Desliza para actualizar.';
  static const deleteFailed = 'No se pudo eliminar. Intenta de nuevo.';

  /// Maps common error patterns to user-friendly messages.
  static String fromError(Object error) {
    // Handle typed exceptions first
    if (error is AppException) {
      return error.message;
    }

    final errorStr = error.toString().toLowerCase();

    // Network errors
    if (errorStr.contains('socketexception') ||
        errorStr.contains('connection refused') ||
        errorStr.contains('econnrefused') ||
        errorStr.contains('network is unreachable') ||
        errorStr.contains('host lookup')) {
      return networkUnavailable;
    }

    if (errorStr.contains('timeout')) {
      return connectionTimeout;
    }

    // HTTP status codes
    if (errorStr.contains('401') || errorStr.contains('unauthorized')) {
      return sessionExpired;
    }

    if (errorStr.contains('403') || errorStr.contains('forbidden')) {
      return unauthorized;
    }

    if (errorStr.contains('404') || errorStr.contains('not found')) {
      return 'El recurso solicitado no fue encontrado.';
    }

    if (errorStr.contains('429') || errorStr.contains('too many')) {
      return 'Demasiadas solicitudes. Espera un momento e intenta de nuevo.';
    }

    if (errorStr.contains('500') ||
        errorStr.contains('502') ||
        errorStr.contains('503') ||
        errorStr.contains('504')) {
      return serverUnavailable;
    }

    // Validation errors
    if (errorStr.contains('invalid') || errorStr.contains('validation')) {
      return 'Datos inválidos. Revisa tu información.';
    }

    // Default
    return genericError;
  }

  /// Returns a short, context-appropriate error message.
  static String forContext(String context, Object? error) {
    // Use typed exception message if available
    if (error is AppException) {
      return error.message;
    }

    // Map common errors first
    if (error != null) {
      final mapped = fromError(error);
      if (mapped != genericError) return mapped;
    }

    // Context-specific defaults
    return switch (context) {
      'profile' => profileLoadFailed,
      'profile_save' => profileSaveFailed,
      'user' => userLoadFailed,
      'groups' => groupsLoadFailed,
      'group_create' => groupCreateFailed,
      'group_update' => groupUpdateFailed,
      'group_delete' => groupDeleteFailed,
      'friends' => friendsLoadFailed,
      'friend_request' => friendRequestFailed,
      'blitz' => blitzLoadFailed,
      'blitz_start' => blitzStartFailed,
      'blitz_interaction' => blitzInteractionFailed,
      'matches' => matchesLoadFailed,
      'match_create' => matchCreateFailed,
      'chat' => chatLoadFailed,
      'messages' => messagesLoadFailed,
      'message_send' => messageSendFailed,
      'photo_upload' => photoUploadFailed,
      'photo_delete' => photoDeleteFailed,
      'notifications' => notificationsLoadFailed,
      'save' => saveFailed,
      'load' => loadFailed,
      'delete' => deleteFailed,
      _ => genericError,
    };
  }

  /// Get a short action hint based on error type.
  static String? actionHint(Object error) {
    if (error is NetworkException) {
      return 'Revisa tu conexión a internet.';
    }
    if (error is TimeoutException) {
      return 'El servidor está lento. Intenta de nuevo.';
    }
    if (error is AuthException && (error).requiresReauth) {
      return 'Inicia sesión de nuevo para continuar.';
    }
    if (error is ServerException) {
      return 'Nuestros servidores tienen problemas. Intenta más tarde.';
    }
    if (error is RateLimitException) {
      final seconds = (error).retryAfter;
      if (seconds != null) {
        return 'Espera $seconds segundos antes de intentar de nuevo.';
      }
      return 'Espera un momento antes de intentar de nuevo.';
    }
    return null;
  }

  /// Check if error is recoverable (can retry).
  static bool isRecoverable(Object error) {
    if (error is AppException) {
      return error.isRecoverable;
    }

    final errorStr = error.toString().toLowerCase();

    // Non-recoverable errors
    if (errorStr.contains('403') ||
        errorStr.contains('forbidden') ||
        errorStr.contains('not found')) {
      return false;
    }

    // Most errors are recoverable
    return true;
  }
}
