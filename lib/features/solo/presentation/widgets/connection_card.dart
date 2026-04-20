import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/models.dart';

/// Card displaying a Solo Mode connection (sent/received match).
class ConnectionCard extends StatelessWidget {
  const ConnectionCard({
    super.key,
    required this.match,
    this.onTap,
  });

  final SoloMatchModel match;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final statusInfo = _statusInfo(match.status);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: colors.bgCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.border),
        ),
        child: Row(
          children: [
            // Partner avatar
            _buildPartnerAvatar(statusInfo),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    match.userBName ?? 'Connection #${match.id ?? 0}',
                    style: GoogleFonts.dmSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _relativeTime(match.createdAt),
                    style: GoogleFonts.dmSans(
                      fontSize: 12,
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            // Status badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: statusInfo.color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                statusInfo.label,
                style: GoogleFonts.dmSans(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: statusInfo.color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static ({String label, Color color}) _statusInfo(SoloMatchStatus status) {
    switch (status) {
      case SoloMatchStatus.pending:
        return (label: 'Pendiente', color: AppColors.accentYellow);
      case SoloMatchStatus.matched:
        return (label: 'Match', color: AppColors.accentGreen);
      case SoloMatchStatus.coordinating:
        return (label: 'Coordinando', color: const Color(0xFF3B82F6));
      case SoloMatchStatus.ready:
        return (label: 'Listo', color: AppColors.accentIndigo);
      case SoloMatchStatus.started:
        return (label: 'Iniciado', color: const Color(0xFF10B981));
      case SoloMatchStatus.expired:
        return (label: 'Expirado', color: const Color(0xFF6B7280));
      case SoloMatchStatus.cancelled:
        return (label: 'Cancelado', color: const Color(0xFFEF4444));
    }
  }

  Widget _buildPartnerAvatar(({String label, Color color}) statusInfo) {
    final photoUrl = match.userBPhoto;
    final hasPhoto = photoUrl != null && photoUrl.isNotEmpty;
    final partnerName = match.userBName ?? '';
    final initials = partnerName.isNotEmpty
        ? partnerName
            .split(' ')
            .where((w) => w.isNotEmpty)
            .take(2)
            .map((w) => w[0].toUpperCase())
            .join()
        : '?';

    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: hasPhoto ? null : statusInfo.color.withValues(alpha: 0.15),
        shape: BoxShape.circle,
      ),
      clipBehavior: Clip.antiAlias,
      child: hasPhoto
          ? CachedNetworkImage(
              imageUrl: photoUrl,
              width: 48,
              height: 48,
              fit: BoxFit.cover,
              placeholder: (_, __) => Container(
                color: statusInfo.color.withValues(alpha: 0.15),
                child: Center(
                  child: Text(
                    initials,
                    style: GoogleFonts.dmSans(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: statusInfo.color,
                    ),
                  ),
                ),
              ),
              errorWidget: (_, __, ___) => Container(
                color: statusInfo.color.withValues(alpha: 0.15),
                child: Center(
                  child: Text(
                    initials,
                    style: GoogleFonts.dmSans(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: statusInfo.color,
                    ),
                  ),
                ),
              ),
            )
          : Center(
              child: Text(
                initials,
                style: GoogleFonts.dmSans(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: statusInfo.color,
                ),
              ),
            ),
    );
  }

  String _relativeTime(DateTime? dateTime) {
    if (dateTime == null) return '';
    final diff = DateTime.now().difference(dateTime);
    if (diff.inMinutes < 1) return 'Ahora';
    if (diff.inMinutes < 60) return 'Hace ${diff.inMinutes}m';
    if (diff.inHours < 24) return 'Hace ${diff.inHours}h';
    if (diff.inDays < 7) return 'Hace ${diff.inDays}d';
    return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
  }
}
