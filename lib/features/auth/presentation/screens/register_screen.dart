import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/exceptions/exceptions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/constants/interests.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/gradient_button.dart';
import '../../providers/auth_providers.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _loading = false;
  String? _loadingMessage;
  String? _firstNameError;
  String? _lastNameError;
  String? _emailError;
  String? _passwordError;
  String? _confirmPasswordError;

  int _currentStep = 0; // 0=datos, 1=intereses
  final _selectedInterests = <String>{};

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  bool _validateFields() {
    final firstName = _firstNameController.text.trim();
    final lastName = _lastNameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;

    final fnErr = Validators.name(firstName, fieldName: 'Nombre');
    final lnErr = Validators.name(lastName, fieldName: 'Apellido');
    final emErr = Validators.email(email);
    final pwErr = Validators.password(password);
    final cpErr = Validators.match(password,
        message: 'Las contrasenas no coinciden')(confirmPassword);

    if (fnErr != null ||
        lnErr != null ||
        emErr != null ||
        pwErr != null ||
        cpErr != null) {
      setState(() {
        _firstNameError = fnErr;
        _lastNameError = lnErr;
        _emailError = emErr;
        _passwordError = pwErr;
        _confirmPasswordError = cpErr;
      });
      return false;
    }

    setState(() {
      _firstNameError = null;
      _lastNameError = null;
      _emailError = null;
      _passwordError = null;
      _confirmPasswordError = null;
    });
    return true;
  }

  void _goToInterests() {
    if (!_validateFields()) return;
    setState(() => _currentStep = 1);
  }

  void _toggleInterest(String label) {
    setState(() {
      if (_selectedInterests.contains(label)) {
        _selectedInterests.remove(label);
      } else {
        _selectedInterests.add(label);
      }
    });
  }

  Future<void> _register() async {
    if (_selectedInterests.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Selecciona al menos 1 interes'),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      return;
    }

    final firstName = _firstNameController.text.trim();
    final lastName = _lastNameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    setState(() {
      _loading = true;
      _loadingMessage = 'Creando cuenta...';
    });

    try {
      // 1. Create Firebase account
      final displayName = '$firstName $lastName';
      await ref
          .read(authServiceProvider)
          .registerWithEmail(email, password, displayName);

      // 2. Get/create backend user
      setState(() => _loadingMessage = 'Configurando tu perfil...');

      try {
        final user =
            await ref.read(userRepositoryProvider).ensureBackendUserExists();

        // Store the user URL
        ref.read(backendUserUrlProvider.notifier).state = user.url;

        // Sync first/last name to backend (JWT auto-create leaves them blank)
        if (user.url != null) {
          try {
            await ref.read(userRepositoryProvider).updateUserName(
                  userUrl: user.url!,
                  firstName: firstName,
                  lastName: lastName,
                );
          } catch (_) {
            // Non-fatal — profile setup PATCH will still run
          }
        }

        // 3. Save selected interests for profile setup to pick up
        final prefs = await SharedPreferences.getInstance();
        await prefs.setStringList(
            'signup_interests', _selectedInterests.toList());

        if (mounted) context.go('/home');
      } catch (backendError) {
        if (mounted) {
          ErrorHandler.showError(context, mapError(backendError),
              onRetry: _retryBackendSetup);
        }
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        ErrorHandler.showError(context, e);
      }
    } catch (e) {
      if (mounted) {
        ErrorHandler.showError(context, mapError(e), onRetry: _register);
      }
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadingMessage = null;
        });
      }
    }
  }

  Future<void> _retryBackendSetup() async {
    final fbUser = ref.read(authServiceProvider).currentUser;
    if (fbUser == null) return;

    setState(() {
      _loading = true;
      _loadingMessage = 'Reintentando configuracion...';
    });

    try {
      final user =
          await ref.read(userRepositoryProvider).ensureBackendUserExists();

      ref.read(backendUserUrlProvider.notifier).state = user.url;

      // Save selected interests for profile setup to pick up
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
          'signup_interests', _selectedInterests.toList());

      if (mounted) context.go('/home');
    } catch (e) {
      if (mounted) {
        ErrorHandler.showError(context, mapError(e),
            onRetry: _retryBackendSetup);
      }
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadingMessage = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 16),

            // Top bar: back + step indicator
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: _loading
                        ? null
                        : () {
                            if (_currentStep == 1) {
                              setState(() => _currentStep = 0);
                            } else {
                              context.go('/');
                            }
                          },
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
                  const SizedBox(width: 16),
                  // Step dots
                  Expanded(
                    child: Row(
                      children: List.generate(2, (i) {
                        return Expanded(
                          child: Container(
                            height: 4,
                            margin: EdgeInsets.only(right: i < 1 ? 6 : 0),
                            decoration: BoxDecoration(
                              color: i <= _currentStep
                                  ? AppColors.accentCoral
                                  : colors.border,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Content
            Expanded(
              child: _currentStep == 0
                  ? _buildDataStep(colors)
                  : _buildInterestsStep(colors),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDataStep(AppColorSet colors) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      children: [
        // Header
        Text(
          'Crear cuenta',
          style: GoogleFonts.bricolageGrotesque(
            fontSize: 30,
            fontWeight: FontWeight.w700,
            color: colors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Unete a SquadUp y empieza a conectar con grupos',
          style: GoogleFonts.dmSans(
            fontSize: 15,
            color: colors.textSecondary,
          ),
        ),

        const SizedBox(height: 20),

        // Value props
        _ValueProp(
          icon: LucideIcons.zap,
          iconColor: AppColors.accentCoral,
          bgColor: colors.badgeCoral,
          title: 'Blitz',
          subtitle: 'Conectate EN VIVO para encontrar grupos',
        ),
        const SizedBox(height: 8),
        _ValueProp(
          icon: LucideIcons.heart,
          iconColor: AppColors.accentGreen,
          bgColor: colors.badgeGreen,
          title: 'Match',
          subtitle: 'Conectate con grupos para siempre',
        ),
        const SizedBox(height: 8),
        _ValueProp(
          icon: LucideIcons.camera,
          iconColor: AppColors.accentIndigo,
          bgColor: colors.badgeIndigo,
          title: 'Recuerdos',
          subtitle: 'Guarda fotos y recuerdos compartidos',
        ),

        const SizedBox(height: 24),

        // Form — first name + last name side by side
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: AppTextField(
                label: 'Nombre',
                hint: 'Tu nombre',
                controller: _firstNameController,
                enabled: !_loading,
                errorText: _firstNameError,
                onChanged: (_) {
                  if (_firstNameError != null) {
                    setState(() => _firstNameError = null);
                  }
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AppTextField(
                label: 'Apellido',
                hint: 'Tu apellido',
                controller: _lastNameController,
                enabled: !_loading,
                errorText: _lastNameError,
                onChanged: (_) {
                  if (_lastNameError != null) {
                    setState(() => _lastNameError = null);
                  }
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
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
        const SizedBox(height: 16),
        AppTextField(
          label: 'Contrasena',
          hint: 'Crea una contrasena',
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
        const SizedBox(height: 16),
        AppTextField(
          label: 'Confirmar contrasena',
          hint: 'Repite tu contrasena',
          obscureText: _obscureConfirm,
          controller: _confirmPasswordController,
          enabled: !_loading,
          errorText: _confirmPasswordError,
          onChanged: (_) {
            if (_confirmPasswordError != null) {
              setState(() => _confirmPasswordError = null);
            }
          },
          suffixIcon: GestureDetector(
            onTap: () =>
                setState(() => _obscureConfirm = !_obscureConfirm),
            child: Icon(
              _obscureConfirm ? LucideIcons.eyeOff : LucideIcons.eye,
              color: colors.textPlaceholder,
              size: 20,
            ),
          ),
        ),

        const SizedBox(height: 20),

        // Freemium badge
        Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
          decoration: BoxDecoration(
            color: colors.badgeGreen,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              const Icon(LucideIcons.sparkles,
                  color: AppColors.accentGreen, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Empezaras con el plan Freemium — mejora cuando quieras!',
                  style: GoogleFonts.dmSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.accentGreen,
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // "Siguiente" button
        GradientButton(
          text: 'Siguiente',
          icon: LucideIcons.arrowRight,
          onPressed: _goToInterests,
        ),

        const SizedBox(height: 24),

        // Footer
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Ya tienes cuenta?',
              style: GoogleFonts.dmSans(
                fontSize: 14,
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(width: 6),
            GestureDetector(
              onTap: _loading ? null : () => context.go('/login'),
              child: Text(
                'Iniciar sesion',
                style: GoogleFonts.dmSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color:
                      _loading ? colors.textPlaceholder : AppColors.accentCoral,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 32),
      ],
    );
  }

  Widget _buildInterestsStep(AppColorSet colors) {
    return Column(
      children: [
        // Scrollable content
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            children: [
              // Header
              Text(
                'Tus intereses',
                style: GoogleFonts.bricolageGrotesque(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Selecciona lo que te gusta hacer para encontrar personas afines',
                style: GoogleFonts.dmSans(
                  fontSize: 15,
                  color: colors.textSecondary,
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 24),

              // Interests grid
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: profileInterests.map((interest) {
                  final selected =
                      _selectedInterests.contains(interest.id);
                  return GestureDetector(
                    onTap: _loading
                        ? null
                        : () => _toggleInterest(interest.id),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                          vertical: 12, horizontal: 16),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.accentCoral.withAlpha(20)
                            : colors.bgCard,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: selected
                              ? AppColors.accentCoral
                              : colors.border,
                          width: selected ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            interest.emoji,
                            style: const TextStyle(fontSize: 18),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            interest.label,
                            style: GoogleFonts.dmSans(
                              fontSize: 14,
                              fontWeight: selected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: selected
                                  ? AppColors.accentCoral
                                  : colors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),

              const SizedBox(height: 20),

              if (_selectedInterests.isNotEmpty)
                Center(
                  child: Text(
                    '${_selectedInterests.length} seleccionado${_selectedInterests.length != 1 ? 's' : ''}',
                    style: GoogleFonts.dmSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.accentCoral,
                    ),
                  ),
                ),

              const SizedBox(height: 24),
            ],
          ),
        ),

        // Bottom CTA
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          child: _loading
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
                  text: 'Crear cuenta',
                  onPressed: _register,
                ),
        ),
      ],
    );
  }
}

class _ValueProp extends StatelessWidget {
  const _ValueProp({
    required this.icon,
    required this.iconColor,
    required this.bgColor,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color iconColor;
  final Color bgColor;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Row(
              children: [
                Text(
                  title,
                  style: GoogleFonts.dmSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '—',
                  style: GoogleFonts.dmSans(
                    fontSize: 13,
                    color: colors.textPlaceholder,
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    subtitle,
                    style: GoogleFonts.dmSans(
                      fontSize: 13,
                      color: colors.textSecondary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
