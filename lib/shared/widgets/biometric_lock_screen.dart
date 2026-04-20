import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../core/providers/biometric_providers.dart';
import '../../core/theme/app_colors.dart';

/// Full-screen overlay that shows when biometric authentication is required.
/// Shows Face ID / Touch ID prompt and blocks access until authenticated.
class BiometricLockScreen extends ConsumerStatefulWidget {
  final Widget child;

  const BiometricLockScreen({
    super.key,
    required this.child,
  });

  @override
  ConsumerState<BiometricLockScreen> createState() => _BiometricLockScreenState();
}

class _BiometricLockScreenState extends ConsumerState<BiometricLockScreen>
    with WidgetsBindingObserver {
  bool _isAuthenticating = false;
  bool _authFailed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Attempt authentication after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndAuthenticate();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Re-lock when app returns from background
    if (state == AppLifecycleState.resumed) {
      _checkAndAuthenticate();
    }
  }

  Future<void> _checkAndAuthenticate() async {
    final service = ref.read(biometricServiceProvider);
    final shouldUse = await service.shouldUseBiometric();

    if (!shouldUse) {
      // Biometrics not enabled or not available - unlock immediately
      ref.read(biometricLockProvider.notifier).unlock();
      return;
    }

    // Check if already unlocked
    final isLocked = ref.read(biometricLockProvider);
    if (!isLocked) return;

    await _authenticate();
  }

  Future<void> _authenticate() async {
    if (_isAuthenticating) return;

    setState(() {
      _isAuthenticating = true;
      _authFailed = false;
    });

    final service = ref.read(biometricServiceProvider);
    final biometricName = await service.getBiometricTypeName();
    final success = await service.authenticate(
      reason: 'Usa $biometricName para desbloquear SquadUp',
    );

    if (!mounted) return;

    setState(() {
      _isAuthenticating = false;
      _authFailed = !success;
    });

    if (success) {
      ref.read(biometricLockProvider.notifier).unlock();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLocked = ref.watch(biometricLockProvider);
    final biometricNameAsync = ref.watch(biometricTypeNameProvider);

    // Not locked - show the app
    if (!isLocked) {
      return widget.child;
    }

    // Locked - show lock screen
    // Wrap in Directionality since we're outside MaterialApp
    final colors = AppColors.of(context);

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        children: [
          // App is behind (blurred/hidden)
          widget.child,

          // Lock overlay
          Positioned.fill(
          child: Container(
            color: colors.bgPage,
            child: SafeArea(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(flex: 2),

                  // Lock icon
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      color: colors.bgCard,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Icon(
                      biometricNameAsync.when(
                        data: (name) => name == 'Face ID'
                            ? LucideIcons.scan
                            : LucideIcons.fingerprint,
                        loading: () => LucideIcons.lock,
                        error: (_, _) => LucideIcons.lock,
                      ),
                      size: 48,
                      color: AppColors.accentCoral,
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Title
                  Text(
                    'SquadUp está bloqueado',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                  ),

                  const SizedBox(height: 12),

                  // Subtitle
                  biometricNameAsync.when(
                    data: (name) => Text(
                      'Usa $name para desbloquear',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: colors.textSecondary,
                          ),
                    ),
                    loading: () => const SizedBox.shrink(),
                    error: (_, _) => const SizedBox.shrink(),
                  ),

                  const SizedBox(height: 48),

                  // Auth button (for retry or if auto-prompt fails)
                  if (_authFailed || !_isAuthenticating)
                    FilledButton.icon(
                      onPressed: _isAuthenticating ? null : _authenticate,
                      icon: Icon(
                        biometricNameAsync.when(
                          data: (name) => name == 'Face ID'
                              ? LucideIcons.scan
                              : LucideIcons.fingerprint,
                          loading: () => LucideIcons.unlock,
                          error: (_, _) => LucideIcons.unlock,
                        ),
                      ),
                      label: Text(_authFailed ? 'Reintentar' : 'Desbloquear'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.accentCoral,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 32,
                          vertical: 16,
                        ),
                      ),
                    ),

                  if (_isAuthenticating)
                    CircularProgressIndicator(
                      color: AppColors.accentCoral,
                    ),

                  if (_authFailed) ...[
                    const SizedBox(height: 16),
                    Text(
                      'Autenticación fallida',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.accentCoral,
                          ),
                    ),
                  ],

                  const Spacer(flex: 3),
                ],
              ),
            ),
          ),
        ),
      ],
      ),
    );
  }
}
