import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/exceptions/exceptions.dart';
import '../../core/theme/app_colors.dart';

/// A button that manages its own loading state for async operations.
///
/// Prevents double-taps by disabling the button while the async callback runs.
/// Shows a spinner during loading and handles errors via [ErrorHandler].
///
/// Usage:
/// ```dart
/// AsyncButton(
///   text: 'Save',
///   onPressed: () async {
///     await api.saveProfile(...);
///   },
///   onSuccess: () => context.pop(),
/// )
/// ```
class AsyncButton extends StatefulWidget {
  const AsyncButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.onSuccess,
    this.onError,
    this.showErrorSnackbar = true,
    this.icon,
    this.enabled = true,
    this.gradient = true,
    this.loadingText,
  });

  /// Button label text.
  final String text;

  /// Async callback to execute on press. If it throws, the error is handled.
  final Future<void> Function() onPressed;

  /// Called after [onPressed] completes successfully (no exception).
  final VoidCallback? onSuccess;

  /// Called with the error if [onPressed] throws. If null, uses [ErrorHandler].
  final void Function(Object error)? onError;

  /// Whether to show error snackbar on failure. Defaults to true.
  final bool showErrorSnackbar;

  /// Optional leading icon.
  final IconData? icon;

  /// Whether the button is enabled (independent of loading state).
  final bool enabled;

  /// Whether to use gradient background. If false, uses card background.
  final bool gradient;

  /// Optional text to show during loading (e.g., "Saving...").
  final String? loadingText;

  @override
  State<AsyncButton> createState() => _AsyncButtonState();
}

class _AsyncButtonState extends State<AsyncButton> {
  bool _isLoading = false;

  Future<void> _handlePress() async {
    if (_isLoading || !widget.enabled) return;

    setState(() => _isLoading = true);

    try {
      await widget.onPressed();
      if (mounted) {
        widget.onSuccess?.call();
      }
    } catch (e) {
      if (mounted) {
        if (widget.onError != null) {
          widget.onError!(e);
        } else if (widget.showErrorSnackbar) {
          ErrorHandler.showError(context, mapError(e));
        }
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isActive = widget.enabled && !_isLoading;

    return GestureDetector(
      onTap: isActive ? _handlePress : null,
      child: Container(
        width: double.infinity,
        height: 52,
        decoration: BoxDecoration(
          gradient: isActive && widget.gradient
              ? const LinearGradient(
                  colors: [AppColors.gradientStart, AppColors.gradientEnd],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: isActive && widget.gradient ? null : colors.bgCard,
          borderRadius: BorderRadius.circular(14),
          border: !widget.gradient
              ? Border.all(color: colors.border)
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (_isLoading) ...[
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: widget.gradient
                      ? AppColors.textWhite
                      : AppColors.accentCoral,
                ),
              ),
              if (widget.loadingText != null) ...[
                const SizedBox(width: 10),
                Text(
                  widget.loadingText!,
                  style: GoogleFonts.dmSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: widget.gradient
                        ? colors.textPlaceholder
                        : colors.textSecondary,
                  ),
                ),
              ],
            ] else ...[
              if (widget.icon != null) ...[
                Icon(
                  widget.icon,
                  size: 20,
                  color: isActive
                      ? (widget.gradient
                          ? AppColors.textWhite
                          : colors.textPrimary)
                      : colors.textPlaceholder,
                ),
                const SizedBox(width: 8),
              ],
              Text(
                widget.text,
                style: GoogleFonts.dmSans(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: isActive
                      ? (widget.gradient
                          ? AppColors.textWhite
                          : colors.textPrimary)
                      : colors.textPlaceholder,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A smaller async action button for inline usage (e.g., list item actions).
class AsyncActionChip extends StatefulWidget {
  const AsyncActionChip({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color,
  });

  final String label;
  final Future<void> Function() onPressed;
  final IconData? icon;
  final Color? color;

  @override
  State<AsyncActionChip> createState() => _AsyncActionChipState();
}

class _AsyncActionChipState extends State<AsyncActionChip> {
  bool _isLoading = false;

  Future<void> _handlePress() async {
    if (_isLoading) return;

    setState(() => _isLoading = true);

    try {
      await widget.onPressed();
    } catch (e) {
      if (mounted) {
        ErrorHandler.showError(context, mapError(e));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final color = widget.color ?? AppColors.accentCoral;

    return GestureDetector(
      onTap: _isLoading ? null : _handlePress,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          gradient: _isLoading
              ? null
              : LinearGradient(
                  colors: [color, color.withAlpha(200)],
                ),
          color: _isLoading ? colors.bgCard : null,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_isLoading)
              SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: colors.textSecondary,
                ),
              )
            else if (widget.icon != null)
              Icon(widget.icon, size: 14, color: Colors.white),
            const SizedBox(width: 6),
            Text(
              _isLoading ? '...' : widget.label,
              style: GoogleFonts.dmSans(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _isLoading ? colors.textSecondary : Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
