import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/constants/interest_emojis.dart';
import '../../../../shared/models/models.dart';
import '../../../../shared/widgets/profile_avatar.dart';

/// Read-only profile view for viewing another user's public info.
class UserProfileViewScreen extends ConsumerStatefulWidget {
  const UserProfileViewScreen({super.key, required this.userId});

  final int userId;

  @override
  ConsumerState<UserProfileViewScreen> createState() =>
      _UserProfileViewScreenState();
}

class _UserProfileViewScreenState
    extends ConsumerState<UserProfileViewScreen> {
  UserModel? _user;
  ProfileModel? _profile;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final api = ref.read(apiClientProvider);
      final userUrl = '/users/${widget.userId}/';
      final user = await api.getUser(userUrl);
      ProfileModel? profile;
      if (user.url != null) {
        profile = await api.getProfileForUser(user.url!);
      }
      if (mounted) {
        setState(() {
          _user = user;
          _profile = profile;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Could not load profile';
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Scaffold(
      backgroundColor: colors.bgPage,
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.accentCoral),
              )
            : _error != null
                ? _buildError(colors)
                : _buildContent(colors),
      ),
    );
  }

  Widget _buildError(AppColorSet colors) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(LucideIcons.userX, size: 48, color: AppColors.accentCoral),
          const SizedBox(height: 16),
          Text(
            _error!,
            style: GoogleFonts.dmSans(
              fontSize: 16,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 24),
          GestureDetector(
            onTap: _loadUser,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.accentCoral,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Reintentar',
                style: GoogleFonts.dmSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () => context.pop(),
            child: Text(
              'Volver',
              style: GoogleFonts.dmSans(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: colors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(AppColorSet colors) {
    final user = _user!;
    final profile = _profile;
    final initials = user.initials.isNotEmpty ? user.initials : '?';
    final interests = profile?.interests ?? [];
    final bio = profile?.bio;

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      children: [
        const SizedBox(height: 8),

        // Header with back button
        Row(
          children: [
            GestureDetector(
              onTap: () => context.pop(),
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
            const SizedBox(width: 12),
            Text(
              'Profile',
              style: GoogleFonts.bricolageGrotesque(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: colors.textPrimary,
              ),
            ),
          ],
        ),

        const SizedBox(height: 32),

        // Avatar + name
        Center(
          child: Column(
            children: [
              ProfileAvatar(
                imageUrl: user.profilePhoto,
                initials: initials,
                size: 110,
              ),
              const SizedBox(height: 18),
              Text(
                user.fullName,
                style: GoogleFonts.bricolageGrotesque(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
              ),
              if (profile?.age != null) ...[
                const SizedBox(height: 4),
                Text(
                  '${profile!.age} years old',
                  style: GoogleFonts.dmSans(
                    fontSize: 14,
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 32),

        // Bio
        if (bio != null && bio.isNotEmpty) ...[
          Text(
            'About',
            style: GoogleFonts.dmSans(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colors.bgCard,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              bio,
              style: GoogleFonts.dmSans(
                fontSize: 14,
                height: 1.5,
                color: colors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],

        // Interests
        if (interests.isNotEmpty) ...[
          Text(
            'Interests',
            style: GoogleFonts.dmSans(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: interests.map((name) {
              final emoji = getInterestEmoji(name);
              return Container(
                padding:
                    const EdgeInsets.symmetric(vertical: 9, horizontal: 16),
                decoration: BoxDecoration(
                  color: colors.bgCard,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Text(
                  '$emoji  $name',
                  style: GoogleFonts.dmSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: colors.textPrimary,
                  ),
                ),
              );
            }).toList(),
          ),
        ],

        const SizedBox(height: 40),
      ],
    );
  }
}
