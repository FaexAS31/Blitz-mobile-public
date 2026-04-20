import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_colors.dart';

/// A shimmer effect widget for loading states.
class ShimmerBox extends StatefulWidget {
  const ShimmerBox({
    super.key,
    this.width,
    required this.height,
    this.borderRadius = 8,
  });

  final double? width;
  final double height;
  final double borderRadius;

  @override
  State<ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<ShimmerBox> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat();
    _animation = Tween<double>(begin: -2, end: 2).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutSine),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            gradient: LinearGradient(
              begin: Alignment(_animation.value - 1, 0),
              end: Alignment(_animation.value + 1, 0),
              colors: [
                colors.border,
                colors.borderSubtle,
                colors.border,
              ],
              stops: const [0.0, 0.5, 1.0],
            ),
          ),
        );
      },
    );
  }
}

/// Circular shimmer for avatars.
class ShimmerCircle extends StatefulWidget {
  const ShimmerCircle({super.key, required this.size});

  final double size;

  @override
  State<ShimmerCircle> createState() => _ShimmerCircleState();
}

class _ShimmerCircleState extends State<ShimmerCircle> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat();
    _animation = Tween<double>(begin: -2, end: 2).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutSine),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment(_animation.value - 1, 0),
              end: Alignment(_animation.value + 1, 0),
              colors: [
                colors.border,
                colors.borderSubtle,
                colors.border,
              ],
              stops: const [0.0, 0.5, 1.0],
            ),
          ),
        );
      },
    );
  }
}

/// A loading skeleton for profile sections.
class ProfileLoadingSkeleton extends StatelessWidget {
  const ProfileLoadingSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Avatar skeleton
        const Center(child: ShimmerCircle(size: 110)),
        const SizedBox(height: 18),
        // Name skeleton
        const Center(child: ShimmerBox(width: 150, height: 24, borderRadius: 6)),
        const SizedBox(height: 8),
        // Email skeleton
        const Center(child: ShimmerBox(width: 200, height: 16, borderRadius: 6)),
        const SizedBox(height: 36),
        // Interests section
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            ShimmerBox(width: 100, height: 18, borderRadius: 6),
            ShimmerBox(width: 40, height: 18, borderRadius: 6),
          ],
        ),
        const SizedBox(height: 14),
        // Interest tags
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List.generate(
            5,
            (i) => ShimmerBox(
              width: 80 + (i * 10).toDouble(),
              height: 36,
              borderRadius: 18,
            ),
          ),
        ),
        const SizedBox(height: 32),
        // Stats section
        const ShimmerBox(width: 80, height: 18, borderRadius: 6),
        const SizedBox(height: 14),
        const Row(
          children: [
            Expanded(child: ShimmerBox(height: 90, borderRadius: 18)),
            SizedBox(width: 10),
            Expanded(child: ShimmerBox(height: 90, borderRadius: 18)),
            SizedBox(width: 10),
            Expanded(child: ShimmerBox(height: 90, borderRadius: 18)),
          ],
        ),
      ],
    );
  }
}

/// A loading skeleton for list items (friends, groups, etc).
class ListItemLoadingSkeleton extends StatelessWidget {
  const ListItemLoadingSkeleton({super.key, this.count = 3});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
        count,
        (i) => const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              ShimmerCircle(size: 48),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerBox(width: 120, height: 16, borderRadius: 4),
                    SizedBox(height: 6),
                    ShimmerBox(width: 180, height: 12, borderRadius: 4),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Loading skeleton for friend cards with interests.
class FriendCardSkeleton extends StatelessWidget {
  const FriendCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.bgPage,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: const Row(
        children: [
          ShimmerCircle(size: 52),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShimmerBox(width: 140, height: 18, borderRadius: 4),
                SizedBox(height: 8),
                Row(
                  children: [
                    ShimmerBox(width: 70, height: 24, borderRadius: 12),
                    SizedBox(width: 6),
                    ShimmerBox(width: 60, height: 24, borderRadius: 12),
                  ],
                ),
              ],
            ),
          ),
          ShimmerBox(width: 32, height: 32, borderRadius: 8),
        ],
      ),
    );
  }
}

/// Loading skeleton for friend list.
class FriendsListSkeleton extends StatelessWidget {
  const FriendsListSkeleton({super.key, this.count = 4});

  final int count;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: count,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, _) => const FriendCardSkeleton(),
    );
  }
}

/// Loading skeleton for match cards.
class MatchCardSkeleton extends StatelessWidget {
  const MatchCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.bgPage,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with avatars
          Row(
            children: [
              // Avatar stack
              SizedBox(
                width: 80,
                height: 44,
                child: Stack(
                  children: [
                    Positioned(left: 0, child: ShimmerCircle(size: 44)),
                    Positioned(left: 28, child: ShimmerCircle(size: 44)),
                  ],
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerBox(width: 160, height: 18, borderRadius: 4),
                    SizedBox(height: 6),
                    ShimmerBox(width: 100, height: 14, borderRadius: 4),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 14),
          // Status badge
          ShimmerBox(width: 90, height: 28, borderRadius: 14),
          SizedBox(height: 12),
          // Shared interests
          Row(
            children: [
              ShimmerBox(width: 80, height: 28, borderRadius: 14),
              SizedBox(width: 8),
              ShimmerBox(width: 70, height: 28, borderRadius: 14),
              SizedBox(width: 8),
              ShimmerBox(width: 60, height: 28, borderRadius: 14),
            ],
          ),
        ],
      ),
    );
  }
}

/// Loading skeleton for matches list.
class MatchesListSkeleton extends StatelessWidget {
  const MatchesListSkeleton({super.key, this.count = 3});

  final int count;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      itemCount: count,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, _) => const MatchCardSkeleton(),
    );
  }
}

/// Loading skeleton for group cards.
class GroupCardSkeleton extends StatelessWidget {
  const GroupCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.bgPage,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Group icon
              ShimmerBox(width: 48, height: 48, borderRadius: 14),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerBox(width: 120, height: 18, borderRadius: 4),
                    SizedBox(height: 6),
                    ShimmerBox(width: 80, height: 14, borderRadius: 4),
                  ],
                ),
              ),
              ShimmerBox(width: 28, height: 28, borderRadius: 6),
            ],
          ),
          SizedBox(height: 12),
          // Member avatars (stacked/overlapping)
          Row(
            children: [
              SizedBox(
                width: 68,
                height: 28,
                child: Stack(
                  children: [
                    Positioned(left: 0, child: ShimmerCircle(size: 28)),
                    Positioned(left: 20, child: ShimmerCircle(size: 28)),
                    Positioned(left: 40, child: ShimmerCircle(size: 28)),
                  ],
                ),
              ),
              SizedBox(width: 8),
              ShimmerBox(width: 60, height: 14, borderRadius: 4),
            ],
          ),
        ],
      ),
    );
  }
}

/// Loading skeleton for groups list.
class GroupsListSkeleton extends StatelessWidget {
  const GroupsListSkeleton({super.key, this.count = 3});

  final int count;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: count,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, _) => const GroupCardSkeleton(),
    );
  }
}

/// Loading skeleton for chat list items.
class ChatListItemSkeleton extends StatelessWidget {
  const ChatListItemSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      child: const Row(
        children: [
          ShimmerCircle(size: 56),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: ShimmerBox(width: 140, height: 16, borderRadius: 4)),
                    SizedBox(width: 8),
                    ShimmerBox(width: 40, height: 12, borderRadius: 4),
                  ],
                ),
                SizedBox(height: 6),
                ShimmerBox(width: 200, height: 14, borderRadius: 4),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Loading skeleton for chat list.
class ChatsListSkeleton extends StatelessWidget {
  const ChatsListSkeleton({super.key, this.count = 5});

  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: count,
      separatorBuilder: (_, _) => Divider(height: 1, color: colors.border),
      itemBuilder: (_, _) => const ChatListItemSkeleton(),
    );
  }
}

/// Loading skeleton for notification items.
class NotificationItemSkeleton extends StatelessWidget {
  const NotificationItemSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.bgPage,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ShimmerCircle(size: 44),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShimmerBox(height: 16, borderRadius: 4),
                SizedBox(height: 6),
                ShimmerBox(width: 100, height: 12, borderRadius: 4),
              ],
            ),
          ),
          ShimmerBox(width: 8, height: 8, borderRadius: 4),
        ],
      ),
    );
  }
}

/// Loading skeleton for notifications list.
class NotificationsListSkeleton extends StatelessWidget {
  const NotificationsListSkeleton({super.key, this.count = 5});

  final int count;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: count,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, _) => const NotificationItemSkeleton(),
    );
  }
}

/// Loading skeleton for blitz swipe cards.
class BlitzCardSkeleton extends StatelessWidget {
  const BlitzCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      width: double.infinity,
      height: 420,
      margin: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: colors.bgPage,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(20),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: const Column(
        children: [
          // Top section with avatars
          Expanded(
            flex: 3,
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ShimmerCircle(size: 72),
                      SizedBox(width: 16),
                      ShimmerCircle(size: 72),
                    ],
                  ),
                  SizedBox(height: 20),
                  ShimmerBox(width: 180, height: 24, borderRadius: 6),
                  SizedBox(height: 8),
                  ShimmerBox(width: 120, height: 16, borderRadius: 4),
                ],
              ),
            ),
          ),
          // Bottom section with interests
          Expanded(
            flex: 2,
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ShimmerBox(width: 100, height: 14, borderRadius: 4),
                  SizedBox(height: 12),
                  Row(
                    children: [
                      ShimmerBox(width: 80, height: 32, borderRadius: 16),
                      SizedBox(width: 8),
                      ShimmerBox(width: 90, height: 32, borderRadius: 16),
                      SizedBox(width: 8),
                      ShimmerBox(width: 70, height: 32, borderRadius: 16),
                    ],
                  ),
                  SizedBox(height: 8),
                  Row(
                    children: [
                      ShimmerBox(width: 85, height: 32, borderRadius: 16),
                      SizedBox(width: 8),
                      ShimmerBox(width: 75, height: 32, borderRadius: 16),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Loading skeleton for home screen sections.
class HomeSectionSkeleton extends StatelessWidget {
  const HomeSectionSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section header
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 24),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              ShimmerBox(width: 120, height: 20, borderRadius: 4),
              ShimmerBox(width: 60, height: 16, borderRadius: 4),
            ],
          ),
        ),
        const SizedBox(height: 14),
        // Horizontal scroll items
        SizedBox(
          height: 140,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            itemCount: 3,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (_, _) => const ShimmerBox(
              width: 140,
              height: 140,
              borderRadius: 16,
            ),
          ),
        ),
      ],
    );
  }
}

/// Loading skeleton for stats cards (heat map, profile).
class StatsCardSkeleton extends StatelessWidget {
  const StatsCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: const Column(
        children: [
          ShimmerBox(width: 50, height: 32, borderRadius: 6),
          SizedBox(height: 8),
          ShimmerBox(width: 70, height: 14, borderRadius: 4),
        ],
      ),
    );
  }
}

/// A simple centered loading indicator.
class LoadingIndicator extends StatelessWidget {
  const LoadingIndicator({
    super.key,
    this.message,
    this.size = 24,
  });

  final String? message;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: size,
            height: size,
            child: const CircularProgressIndicator(
              strokeWidth: 2.5,
              color: AppColors.accentCoral,
            ),
          ),
          if (message != null) ...[
            const SizedBox(height: 12),
            Text(
              message!,
              style: GoogleFonts.dmSans(
                fontSize: 13,
                color: colors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Inline loading indicator for buttons or small areas.
class InlineLoadingIndicator extends StatelessWidget {
  const InlineLoadingIndicator({super.key, this.size = 16, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CircularProgressIndicator(
        strokeWidth: 2,
        color: color ?? AppColors.accentCoral,
      ),
    );
  }
}

/// Full screen loading overlay.
class LoadingOverlay extends StatelessWidget {
  const LoadingOverlay({
    super.key,
    required this.isLoading,
    required this.child,
    this.message,
  });

  final bool isLoading;
  final Widget child;
  final String? message;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        if (isLoading)
          Container(
            color: Colors.black.withAlpha(100),
            child: LoadingIndicator(message: message, size: 32),
          ),
      ],
    );
  }
}

/// Loading skeleton for chat messages list.
class MessagesListSkeleton extends StatelessWidget {
  const MessagesListSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
      children: const [
        // Date separator skeleton
        Center(
          child: ShimmerBox(width: 80, height: 24, borderRadius: 12),
        ),
        SizedBox(height: 16),
        // Received message
        _MessageBubbleSkeleton(isFromCurrentUser: false),
        SizedBox(height: 8),
        // Sent message
        _MessageBubbleSkeleton(isFromCurrentUser: true),
        SizedBox(height: 8),
        // Received message (longer)
        _MessageBubbleSkeleton(isFromCurrentUser: false, isLong: true),
        SizedBox(height: 8),
        // Sent message
        _MessageBubbleSkeleton(isFromCurrentUser: true),
        SizedBox(height: 8),
        // Received message
        _MessageBubbleSkeleton(isFromCurrentUser: false),
        SizedBox(height: 8),
        // Sent message (longer)
        _MessageBubbleSkeleton(isFromCurrentUser: true, isLong: true),
      ],
    );
  }
}

/// Loading skeleton for a single message bubble.
class _MessageBubbleSkeleton extends StatelessWidget {
  const _MessageBubbleSkeleton({
    required this.isFromCurrentUser,
    this.isLong = false,
  });

  final bool isFromCurrentUser;
  final bool isLong;

  @override
  Widget build(BuildContext context) {
    final width = isLong ? 220.0 : 160.0;
    final height = isLong ? 60.0 : 40.0;

    return Row(
      mainAxisAlignment:
          isFromCurrentUser ? MainAxisAlignment.end : MainAxisAlignment.start,
      children: [
        if (!isFromCurrentUser) ...[
          const ShimmerCircle(size: 28),
          const SizedBox(width: 8),
        ],
        ShimmerBox(
          width: width,
          height: height,
          borderRadius: 18,
        ),
        if (isFromCurrentUser) ...[
          const SizedBox(width: 8),
          const ShimmerCircle(size: 28),
        ],
      ],
    );
  }
}
