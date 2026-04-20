import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../shared/models/models.dart';

/// Carousel showing member photos with a random starting index.
/// Users can swipe horizontally to see other members.
class MemberPhotosCarousel extends StatefulWidget {
  const MemberPhotosCarousel({
    super.key,
    required this.members,
    this.height = 260,
  });

  final List<({UserModel user, GroupMembershipModel membership})> members;
  final double height;

  @override
  State<MemberPhotosCarousel> createState() => _MemberPhotosCarouselState();
}

class _MemberPhotosCarouselState extends State<MemberPhotosCarousel> {
  late PageController _pageController;
  int _currentPage = 0;
  late List<({UserModel user, GroupMembershipModel membership})> _shuffledMembers;

  static const _gradientColors = [
    [Color(0xFF6366F1), Color(0xFF8B5CF6)], // Indigo-violet
    [Color(0xFFFF6B6B), Color(0xFFFF8E53)], // Coral-orange
    [Color(0xFF22C55E), Color(0xFF10B981)], // Green
    [Color(0xFFFCD34D), Color(0xFFF59E0B)], // Yellow-amber
  ];

  @override
  void initState() {
    super.initState();
    // Shuffle the members list to start with a random member
    _shuffledMembers = List.from(widget.members)..shuffle();
    _pageController = PageController();
  }

  @override
  void didUpdateWidget(MemberPhotosCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.members != widget.members) {
      _shuffledMembers = List.from(widget.members)..shuffle();
      _currentPage = 0;
      _pageController.jumpToPage(0);
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_shuffledMembers.isEmpty) {
      return Container(
        height: widget.height,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: _gradientColors[0],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: Icon(
            Icons.group,
            size: 64,
            color: Colors.white.withValues(alpha: 0.5),
          ),
        ),
      );
    }

    return SizedBox(
      height: widget.height,
      child: Stack(
        children: [
          // Page view of member photos
          PageView.builder(
            controller: _pageController,
            itemCount: _shuffledMembers.length,
            onPageChanged: (index) => setState(() => _currentPage = index),
            itemBuilder: (context, index) {
              final member = _shuffledMembers[index];
              final colors = _gradientColors[index % _gradientColors.length];

              return Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: colors,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: member.user.profilePhoto != null &&
                        member.user.profilePhoto!.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: member.user.profilePhoto!,
                        fit: BoxFit.cover,
                        placeholder: (_, _) => const Center(child: CircularProgressIndicator()),
                        errorWidget: (_, _, _) =>
                            _buildInitialsPlaceholder(member.user, colors),
                      )
                    : _buildInitialsPlaceholder(member.user, colors),
              );
            },
          ),

          // Page indicator dots
          if (_shuffledMembers.length > 1)
            Positioned(
              left: 0,
              right: 0,
              bottom: 16,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  _shuffledMembers.length,
                  (index) => Container(
                    width: index == _currentPage ? 20 : 8,
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: index == _currentPage
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
            ),

          // Member name overlay
          Positioned(
            left: 16,
            bottom: 40,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                _shuffledMembers[_currentPage].user.fullName,
                style: GoogleFonts.dmSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInitialsPlaceholder(UserModel user, List<Color> colors) {
    return Center(
      child: Text(
        user.initials,
        style: GoogleFonts.dmSans(
          fontSize: 64,
          fontWeight: FontWeight.w700,
          color: Colors.white.withValues(alpha: 0.6),
        ),
      ),
    );
  }
}
