/// Centralized input validation utilities.
///
/// Usage:
/// ```dart
/// final error = Validators.email('bad-email');
/// if (error != null) _showError(error);
///
/// // Or in a FormField:
/// TextFormField(validator: Validators.email);
/// ```
class Validators {
  Validators._();

  static final _emailRegex = RegExp(r'^[\w\.-]+@[\w\.-]+\.\w{2,}$');

  /// Validates an email address. Returns error message or null if valid.
  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'El email es obligatorio';
    }
    if (!_emailRegex.hasMatch(value.trim())) {
      return 'Ingresa un email válido';
    }
    return null;
  }

  /// Validates a password. Returns error message or null if valid.
  /// Firebase requires at least 6 characters.
  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'La contraseña es obligatoria';
    }
    if (value.length < 6) {
      return 'La contraseña debe tener al menos 6 caracteres';
    }
    return null;
  }

  /// Validates a person name (first/last). Returns error message or null.
  static String? name(String? value, {String fieldName = 'Nombre'}) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName es obligatorio';
    }
    if (value.trim().length < 2) {
      return '$fieldName debe tener al menos 2 caracteres';
    }
    if (value.trim().length > 50) {
      return '$fieldName debe tener menos de 50 caracteres';
    }
    return null;
  }

  /// Validates a group name. Returns error message or null.
  static String? groupName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'El nombre del grupo es obligatorio';
    }
    if (value.trim().length < 2) {
      return 'El nombre del grupo debe tener al menos 2 caracteres';
    }
    if (value.trim().length > 100) {
      return 'El nombre del grupo debe tener menos de 100 caracteres';
    }
    return null;
  }

  /// Validates a description/bio. Returns error message or null.
  static String? description(String? value, {int maxLength = 200}) {
    if (value != null && value.trim().length > maxLength) {
      return 'Debe tener menos de $maxLength caracteres';
    }
    return null;
  }

  /// Validates a required field. Returns error message or null.
  static String? required(String? value, {String fieldName = 'Este campo'}) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName es obligatorio';
    }
    return null;
  }

  /// Validates a search query has minimum length. Returns error message or null.
  static String? searchQuery(String? value, {int minLength = 2}) {
    if (value == null || value.trim().length < minLength) {
      return 'Ingresa al menos $minLength caracteres';
    }
    return null;
  }

  /// Validates an invite code. Returns error message or null.
  static String? inviteCode(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'El código de invitación es obligatorio';
    }
    return null;
  }

  /// Validates that the value hasn't changed (for confirming passwords, etc).
  static String? Function(String?) match(String original, {String message = 'Los valores no coinciden'}) {
    return (String? value) {
      if (value != original) {
        return message;
      }
      return null;
    };
  }
}
