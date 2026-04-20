import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../theme/app_colors.dart';
import 'app_exceptions.dart';

/// Centralized error handler for consistent error display across the app.
class ErrorHandler {
  ErrorHandler._();

  /// Shows an error snackbar with appropriate styling based on error type.
  static void showError(
    BuildContext context,
    Object error, {
    VoidCallback? onRetry,
    bool showDetails = false,
  }) {
    final appException = error is AppException ? error : mapError(error);

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              _getIconForException(appException),
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    appException.message,
                    style: GoogleFonts.dmSans(color: Colors.white),
                  ),
                  if (showDetails && appException.details != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      appException.details!,
                      style: GoogleFonts.dmSans(
                        color: Colors.white70,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (onRetry != null && appException.isRecoverable) ...[
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () {
                  ScaffoldMessenger.of(context).hideCurrentSnackBar();
                  onRetry();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'RETRY',
                    style: GoogleFonts.dmSans(
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        backgroundColor: _getColorForException(appException),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: Duration(seconds: onRetry != null ? 5 : 3),
      ),
    );
  }

  /// Shows an error dialog for important errors that need user attention.
  static Future<void> showErrorDialog(
    BuildContext context,
    Object error, {
    String? title,
    VoidCallback? onRetry,
    VoidCallback? onDismiss,
  }) async {
    final appException = error is AppException ? error : mapError(error);
    final colors = AppColors.of(context);

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _getColorForException(appException).withAlpha(30),
                shape: BoxShape.circle,
              ),
              child: Icon(
                _getIconForException(appException),
                color: _getColorForException(appException),
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title ?? _getTitleForException(appException),
                style: GoogleFonts.bricolageGrotesque(
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              appException.message,
              style: GoogleFonts.dmSans(
                fontSize: 14,
                color: colors.textSecondary,
              ),
            ),
            if (appException.details != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.bgCard,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  appException.details!,
                  style: GoogleFonts.dmSans(
                    fontSize: 12,
                    color: colors.textPlaceholder,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          if (onRetry != null && appException.isRecoverable)
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                onRetry();
              },
              child: Text(
                'Try Again',
                style: GoogleFonts.dmSans(
                  fontWeight: FontWeight.w600,
                  color: AppColors.accentCoral,
                ),
              ),
            ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              onDismiss?.call();
            },
            child: Text(
              onRetry != null && appException.isRecoverable ? 'Cancel' : 'OK',
              style: GoogleFonts.dmSans(
                fontWeight: FontWeight.w600,
                color: colors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Shows validation errors with field-specific highlighting.
  static void showValidationErrors(
    BuildContext context,
    ValidationException error,
  ) {
    final errors = error.fieldErrors;
    if (errors == null || errors.isEmpty) {
      showError(context, error);
      return;
    }

    final colors = AppColors.of(context);

    // Show a bottom sheet with all field errors
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: colors.bgPage,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(LucideIcons.alertTriangle, color: AppColors.accentCoral, size: 20),
                const SizedBox(width: 10),
                Text(
                  'Validation Errors',
                  style: GoogleFonts.bricolageGrotesque(
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...errors.entries.map((entry) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    margin: const EdgeInsets.only(top: 6),
                    decoration: const BoxDecoration(
                      color: AppColors.accentCoral,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: RichText(
                      text: TextSpan(
                        style: GoogleFonts.dmSans(
                          fontSize: 14,
                          color: colors.textSecondary,
                        ),
                        children: [
                          TextSpan(
                            text: '${_formatFieldName(entry.key)}: ',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          TextSpan(text: entry.value.join(', ')),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            )),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(ctx).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accentCoral,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: Text(
                  'Got it',
                  style: GoogleFonts.dmSans(
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Get appropriate icon for exception type.
  static IconData _getIconForException(AppException e) {
    return switch (e) {
      NetworkException() => LucideIcons.wifiOff,
      TimeoutException() => LucideIcons.clock,
      ServerException() => LucideIcons.server,
      AuthException() => LucideIcons.keyRound,
      ForbiddenException() => LucideIcons.lock,
      NotFoundException() => LucideIcons.searchX,
      ConflictException() => LucideIcons.gitMerge,
      ValidationException() => LucideIcons.alertTriangle,
      RateLimitException() => LucideIcons.timer,
      CancelledException() => LucideIcons.x,
      FirebaseAuthException() => LucideIcons.shieldAlert,
      _ => LucideIcons.alertCircle,
    };
  }

  /// Get appropriate color for exception type.
  static Color _getColorForException(AppException e) {
    return switch (e) {
      NetworkException() => const Color(0xFF64748B), // slate
      TimeoutException() => const Color(0xFFF59E0B), // amber
      ServerException() => const Color(0xFFEF4444), // red
      AuthException() => const Color(0xFFF97316), // orange
      ForbiddenException() => const Color(0xFFDC2626), // red-600
      NotFoundException() => const Color(0xFF6366F1), // indigo
      ConflictException() => const Color(0xFFF97316), // orange
      ValidationException() => const Color(0xFFF59E0B), // amber
      RateLimitException() => const Color(0xFF8B5CF6), // violet
      _ => AppColors.accentCoral,
    };
  }

  /// Get appropriate title for exception type.
  static String _getTitleForException(AppException e) {
    return switch (e) {
      NetworkException() => 'No Connection',
      TimeoutException() => 'Request Timeout',
      ServerException() => 'Server Error',
      AuthException() => 'Authentication Error',
      ForbiddenException() => 'Access Denied',
      NotFoundException() => 'Not Found',
      ConflictException() => 'Conflict',
      ValidationException() => 'Validation Error',
      RateLimitException() => 'Too Many Requests',
      FirebaseAuthException() => 'Sign In Error',
      _ => 'Error',
    };
  }

  /// Format field name for display (snake_case to Title Case).
  static String _formatFieldName(String fieldName) {
    return fieldName
        .replaceAll('_', ' ')
        .split(' ')
        .map((w) => w.isNotEmpty ? '${w[0].toUpperCase()}${w.substring(1)}' : '')
        .join(' ');
  }
}

/// Extension to handle async operations with error display.
extension AsyncErrorHandling<T> on Future<T> {
  /// Execute and show error on failure.
  Future<T?> withErrorHandler(
    BuildContext context, {
    VoidCallback? onRetry,
    bool showDetails = false,
  }) async {
    try {
      return await this;
    } catch (e) {
      if (context.mounted) {
        ErrorHandler.showError(context, e, onRetry: onRetry, showDetails: showDetails);
      }
      return null;
    }
  }

  /// Execute and show dialog on failure.
  Future<T?> withErrorDialog(
    BuildContext context, {
    String? title,
    VoidCallback? onRetry,
  }) async {
    try {
      return await this;
    } catch (e) {
      if (context.mounted) {
        await ErrorHandler.showErrorDialog(context, e, title: title, onRetry: onRetry);
      }
      return null;
    }
  }
}
