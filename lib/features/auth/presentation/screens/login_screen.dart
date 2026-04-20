import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/exceptions/exceptions.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/gradient_button.dart';
import '../../providers/auth_providers.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _loading = false;
  String? _loadingMessage;
  String? _emailError;
  String? _passwordError;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    // Per-field validation
    final emailErr = Validators.email(email);
    final passwordErr = password.isEmpty ? 'La contraseña es obligatoria' : null;

    if (emailErr != null || passwordErr != null) {
      setState(() {
        _emailError = emailErr;
        _passwordError = passwordErr;
      });
      return;
    }

    setState(() {
      _emailError = null;
      _passwordError = null;
      _loading = true;
      _loadingMessage = 'Iniciando sesión...';
    });

    try {
      // 1. Firebase authentication
      await ref.read(authServiceProvider).signInWithEmail(email, password);

      // 2. Verify/create backend user record
      setState(() => _loadingMessage = 'Sincronizando tu cuenta...');

      try {
        final user = await ref.read(userRepositoryProvider).ensureBackendUserExists();

        // Store the user URL for profile setup if needed
        ref.read(backendUserUrlProvider.notifier).state = user.url;

        // Invalidate user providers to fetch fresh data
        ref.invalidate(currentUserProvider);
        ref.invalidate(currentProfileProvider);

        // Check if user has a profile
        final profile = await ref.read(currentProfileProvider.future);

        if (mounted) {
          if (profile == null || profile.interests.isEmpty) {
            // User needs to complete profile setup
            context.go('/profile-setup');
          } else {
            // User has complete profile - go to home
            context.go('/home');
          }
        }
      } catch (backendError) {
        // Backend sync failed - show error, don't bypass to home
        if (mounted) {
          ErrorHandler.showError(context, mapError(backendError), onRetry: _login);
        }
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) ErrorHandler.showError(context, e);
    } catch (e) {
      if (mounted) ErrorHandler.showError(context, mapError(e), onRetry: _login);
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadingMessage = null;
        });
      }
    }
  }

  Future<void> _forgotPassword() async {
    final colors = AppColors.of(context);
    final resetEmailController = TextEditingController(
      text: _emailController.text.trim(),
    );

    final email = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Restablecer contraseña',
          style: GoogleFonts.bricolageGrotesque(
            fontWeight: FontWeight.w700,
            color: colors.textPrimary,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ingresa tu email y te enviaremos un enlace para restablecer tu contraseña.',
              style: GoogleFonts.dmSans(
                fontSize: 14,
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: resetEmailController,
              keyboardType: TextInputType.emailAddress,
              autofocus: true,
              style: GoogleFonts.dmSans(
                fontSize: 15,
                color: colors.textPrimary,
              ),
              decoration: InputDecoration(
                hintText: 'your@email.com',
                hintStyle: GoogleFonts.dmSans(
                  fontSize: 15,
                  color: colors.textPlaceholder,
                ),
                filled: true,
                fillColor: colors.bgCard,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: colors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: colors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.accentCoral),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'Cancelar',
              style: GoogleFonts.dmSans(
                fontWeight: FontWeight.w600,
                color: colors.textSecondary,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              final value = resetEmailController.text.trim();
              Navigator.of(ctx).pop(value.isNotEmpty ? value : null);
            },
            child: Text(
              'Enviar enlace',
              style: GoogleFonts.dmSans(
                fontWeight: FontWeight.w600,
                color: AppColors.accentCoral,
              ),
            ),
          ),
        ],
      ),
    );

    resetEmailController.dispose();

    if (email == null || email.isEmpty) return;

    try {
      await ref.read(authServiceProvider).sendPasswordReset(email);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Enlace enviado a $email. Revisa tu bandeja de entrada.',
              style: GoogleFonts.dmSans(),
            ),
            backgroundColor: AppColors.accentGreen,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) ErrorHandler.showError(context, e);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'No se pudo enviar el email. Verifica tu correo e intenta de nuevo.',
              style: GoogleFonts.dmSans(),
            ),
            backgroundColor: AppColors.accentCoral,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          children: [
              const SizedBox(height: 16),

              // Back button
              Align(
                alignment: Alignment.centerLeft,
                child: GestureDetector(
                  onTap: _loading ? null : () => context.go('/'),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colors.bgCard,
                      shape: BoxShape.circle,
                      border: Border.all(color: colors.border),
                    ),
                    child: Icon(
                      LucideIcons.arrowLeft,
                      size: 20,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 28),

              // Header
              Text(
                'Bienvenido\nde vuelta',
                style: GoogleFonts.bricolageGrotesque(
                  fontSize: 34,
                  fontWeight: FontWeight.w700,
                  height: 1.15,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Inicia sesión en tu cuenta de SquadUp.',
                style: GoogleFonts.dmSans(
                  fontSize: 15,
                  color: colors.textSecondary,
                ),
              ),

              const SizedBox(height: 40),

              // Form
              AppTextField(
                label: 'Email',
                hint: 'Ingresa tu email',
                keyboardType: TextInputType.emailAddress,
                controller: _emailController,
                enabled: !_loading,
                errorText: _emailError,
                onChanged: (_) {
                  if (_emailError != null) setState(() => _emailError = null);
                },
              ),
              const SizedBox(height: 20),
              AppTextField(
                label: 'Contraseña',
                hint: 'Ingresa tu contraseña',
                obscureText: _obscurePassword,
                controller: _passwordController,
                enabled: !_loading,
                errorText: _passwordError,
                onChanged: (_) {
                  if (_passwordError != null) setState(() => _passwordError = null);
                },
                suffixIcon: GestureDetector(
                  onTap: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                  child: Icon(
                    _obscurePassword ? LucideIcons.eyeOff : LucideIcons.eye,
                    color: colors.textPlaceholder,
                    size: 20,
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Forgot password
              Align(
                alignment: Alignment.centerRight,
                child: GestureDetector(
                  onTap: _loading ? null : _forgotPassword,
                  child: Text(
                    '¿Olvidaste tu contraseña?',
                    style: GoogleFonts.dmSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: _loading ? colors.textPlaceholder : AppColors.accentCoral,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 28),

              // Login button
              _loading
                  ? Center(
                      child: Column(
                        children: [
                          const CircularProgressIndicator(
                            color: AppColors.accentCoral,
                          ),
                          if (_loadingMessage != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              _loadingMessage!,
                              style: GoogleFonts.dmSans(
                                fontSize: 13,
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    )
                  : GradientButton(
                      text: 'Iniciar sesión',
                      onPressed: _login,
                    ),

              const SizedBox(height: 48),

              // Footer
              Padding(
                padding: const EdgeInsets.only(bottom: 32),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '¿No tienes cuenta?',
                      style: GoogleFonts.dmSans(
                        fontSize: 14,
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: _loading ? null : () => context.go('/register'),
                      child: Text(
                        'Regístrate',
                        style: GoogleFonts.dmSans(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: _loading ? colors.textPlaceholder : AppColors.accentCoral,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
