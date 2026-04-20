import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/models.dart';
import '../../providers/friends_providers.dart';

class AddFriendScreen extends ConsumerStatefulWidget {
  const AddFriendScreen({super.key});

  @override
  ConsumerState<AddFriendScreen> createState() => _AddFriendScreenState();
}

class _AddFriendScreenState extends ConsumerState<AddFriendScreen> {
  final _searchController = TextEditingController();
  final _focusNode = FocusNode();
  Timer? _debounce;
  String _searchQuery = '';
  bool _loading = false;
  String? _successMessage;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) {
        setState(() {
          _searchQuery = _searchController.text.trim();
          _successMessage = null;
          _errorMessage = null;
        });
      }
    });
  }

  Future<void> _sendRequest(UserSearchResult user) async {
    setState(() {
      _loading = true;
      _errorMessage = null;
      _successMessage = null;
    });

    final notifier = ref.read(friendsNotifierProvider.notifier);
    final success = await notifier.sendRequest(user.url);

    if (!mounted) return;

    setState(() {
      _loading = false;
      if (success) {
        _successMessage = '¡Solicitud enviada a ${user.fullName}!';
        // Refresh search results so the button updates to "Enviada"
        ref.invalidate(userSearchProvider(_searchQuery));
      } else {
        _errorMessage = 'No se pudo enviar la solicitud. Es posible que ya sean amigos.';
      }
    });
  }

  Future<void> _sendRequestByQuery() async {
    final query = _searchController.text.trim();
    if (query.length < 2) {
      setState(() => _errorMessage = 'Ingresa al menos 2 caracteres');
      return;
    }

    setState(() {
      _loading = true;
      _errorMessage = null;
      _successMessage = null;
    });

    final notifier = ref.read(friendsNotifierProvider.notifier);
    final result = await notifier.sendRequestByQuery(query);

    if (!mounted) return;

    setState(() {
      _loading = false;
      switch (result) {
        case 'success':
          _successMessage = '¡Solicitud de amistad enviada!';
          _searchController.clear();
          _searchQuery = '';
          break;
        case 'not_found':
          _errorMessage = 'No se encontró un usuario con ese correo, teléfono o nombre.';
          break;
        case 'already_friends':
          _errorMessage = 'Ya son amigos o tienes una solicitud pendiente.';
          break;
        default:
          _errorMessage = 'Algo salió mal. Inténtalo de nuevo.';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final searchResults = _searchQuery.length >= 2
        ? ref.watch(userSearchProvider(_searchQuery))
        : const AsyncValue<List<UserSearchResult>>.data([]);

    return Scaffold(
      backgroundColor: colors.bgPage,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: SizedBox(
                height: 56,
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => context.pop(),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: colors.bgCard,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(LucideIcons.arrowLeft,
                            color: colors.textPrimary, size: 20),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Text(
                      'Agregar amigo',
                      style: GoogleFonts.bricolageGrotesque(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: colors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Content
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Search field
                    Container(
                      decoration: BoxDecoration(
                        color: colors.bgCard,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: _focusNode.hasFocus
                              ? AppColors.accentCoral
                              : colors.border,
                        ),
                      ),
                      child: TextField(
                        controller: _searchController,
                        focusNode: _focusNode,
                        decoration: InputDecoration(
                          hintText: 'Correo, teléfono o nombre',
                          hintStyle: GoogleFonts.dmSans(
                            fontSize: 15,
                            color: colors.textPlaceholder,
                          ),
                          prefixIcon: Icon(
                            LucideIcons.search,
                            size: 20,
                            color: colors.textSecondary,
                          ),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? GestureDetector(
                                  onTap: () {
                                    _searchController.clear();
                                    setState(() {
                                      _searchQuery = '';
                                      _errorMessage = null;
                                      _successMessage = null;
                                    });
                                  },
                                  child: Icon(
                                    LucideIcons.x,
                                    size: 18,
                                    color: colors.textSecondary,
                                  ),
                                )
                              : null,
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 16,
                          ),
                        ),
                        style: GoogleFonts.dmSans(
                          fontSize: 15,
                          color: colors.textPrimary,
                        ),
                        textInputAction: TextInputAction.search,
                        onSubmitted: (_) => _sendRequestByQuery(),
                      ),
                    ),

                    const SizedBox(height: 8),

                    // Helper text
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        'Busca por correo, número de teléfono o nombre',
                        style: GoogleFonts.dmSans(
                          fontSize: 12,
                          color: colors.textPlaceholder,
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Success message
                    if (_successMessage != null)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.badgeGreen,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              LucideIcons.checkCircle,
                              size: 20,
                              color: AppColors.accentGreen,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _successMessage!,
                                style: GoogleFonts.dmSans(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.accentGreen,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Error message
                    if (_errorMessage != null)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.badgeCoral,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              LucideIcons.alertCircle,
                              size: 20,
                              color: AppColors.accentCoral,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _errorMessage!,
                                style: GoogleFonts.dmSans(
                                  fontSize: 14,
                                  color: AppColors.accentCoral,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                    const SizedBox(height: 16),

                    // Results
                    Expanded(
                      child: _loading
                          ? const Center(
                              child: CircularProgressIndicator(
                                color: AppColors.accentCoral,
                              ),
                            )
                          : searchResults.when(
                              data: (users) => _buildResults(users),
                              loading: () => const Center(
                                child: CircularProgressIndicator(
                                  color: AppColors.accentCoral,
                                ),
                              ),
                              error: (_, _) => _buildSearchError(),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResults(List<UserSearchResult> users) {
    if (_searchQuery.isEmpty) {
      return _buildEmptyState();
    }

    if (users.isEmpty) {
      return _buildNoResults();
    }

    return ListView.builder(
      itemCount: users.length,
      itemBuilder: (context, index) {
        final user = users[index];
        return _buildUserCard(user);
      },
    );
  }

  Widget _buildUserCard(UserSearchResult user) {
    final colors = AppColors.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.bgCard,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          // Avatar
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.accentIndigo,
              borderRadius: BorderRadius.circular(24),
              image: user.profilePhoto != null
                  ? DecorationImage(
                      image: NetworkImage(user.profilePhoto!),
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            child: user.profilePhoto == null
                ? Center(
                    child: Text(
                      user.initials,
                      style: GoogleFonts.dmSans(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  )
                : null,
          ),

          const SizedBox(width: 14),

          // Name
          Expanded(
            child: Text(
              user.fullName,
              style: GoogleFonts.dmSans(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: colors.textPrimary,
              ),
            ),
          ),

          // Add button — varies by friendship status
          if (user.isAccepted)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.accentGreen.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(LucideIcons.check, size: 14, color: AppColors.accentGreen),
                  const SizedBox(width: 6),
                  Text(
                    'Amigos',
                    style: GoogleFonts.dmSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.accentGreen,
                    ),
                  ),
                ],
              ),
            )
          else if (user.isPending)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: colors.bgPage,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: colors.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(LucideIcons.clock, size: 14, color: colors.textSecondary),
                  const SizedBox(width: 6),
                  Text(
                    'Enviada',
                    style: GoogleFonts.dmSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            )
          else
            GestureDetector(
              onTap: () => _sendRequest(user),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.gradientStart, AppColors.gradientEnd],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(LucideIcons.userPlus, size: 14, color: Colors.white),
                    const SizedBox(width: 6),
                    Text(
                      'Agregar',
                      style: GoogleFonts.dmSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSearchError() {
    final colors = AppColors.of(context);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: colors.badgeCoral.withAlpha(120),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            LucideIcons.wifiOff,
            size: 36,
            color: AppColors.accentCoral,
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Error en la búsqueda',
          style: GoogleFonts.bricolageGrotesque(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: colors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Text(
            'Revisa tu conexión e inténtalo de nuevo.',
            textAlign: TextAlign.center,
            style: GoogleFonts.dmSans(
              fontSize: 14,
              color: colors.textSecondary,
            ),
          ),
        ),
        const SizedBox(height: 16),
        GestureDetector(
          onTap: () {
            setState(() {
              _searchQuery = _searchController.text.trim();
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            decoration: BoxDecoration(
              color: colors.bgCard,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.border),
            ),
            child: Text(
              'Reintentar',
              style: GoogleFonts.dmSans(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.accentCoral,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    final colors = AppColors.of(context);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: colors.badgeCoral.withAlpha(120),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            LucideIcons.userPlus,
            size: 36,
            color: AppColors.accentCoral,
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Encuentra a tus amigos',
          style: GoogleFonts.bricolageGrotesque(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: colors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Text(
            'Busca por correo electrónico, número de teléfono o nombre para conectar.',
            textAlign: TextAlign.center,
            style: GoogleFonts.dmSans(
              fontSize: 14,
              color: colors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNoResults() {
    final colors = AppColors.of(context);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: colors.bgCard,
            shape: BoxShape.circle,
          ),
          child: Icon(
            LucideIcons.userX,
            size: 28,
            color: colors.textSecondary,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'No se encontraron usuarios',
          style: GoogleFonts.dmSans(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: colors.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Prueba con otro correo, teléfono o nombre',
          style: GoogleFonts.dmSans(
            fontSize: 14,
            color: colors.textSecondary,
          ),
        ),
      ],
    );
  }
}
