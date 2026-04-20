import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/exceptions/exceptions.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/meetup_plan_model.dart';
import '../../providers/meetup_plan_providers.dart';

class MeetupPlansSection extends ConsumerWidget {
  const MeetupPlansSection({super.key, required this.matchId});

  final int matchId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plansAsync = ref.watch(meetupPlansForMatchProvider(matchId));
    final colors = AppColors.of(context);

    final header = Row(
      children: [
        Icon(LucideIcons.calendar, size: 16, color: colors.textSecondary),
        const SizedBox(width: 6),
        Text(
          'Planes de encuentro',
          style: GoogleFonts.dmSans(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: colors.textSecondary,
          ),
        ),
      ],
    );

    return plansAsync.when(
      loading: () => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          header,
          const SizedBox(height: 12),
          Container(
            height: 80,
            decoration: BoxDecoration(
              color: colors.bgCard,
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ],
      ),
      error: (_, _) => const SizedBox.shrink(),
      data: (plans) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            header,
            const SizedBox(height: 12),
            if (plans.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colors.bgCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: colors.border),
                ),
                child: Text(
                  'Aún no hay planes propuestos. Toca "Planear encuentro" para sugerir uno.',
                  style: GoogleFonts.dmSans(
                    fontSize: 13,
                    color: colors.textSecondary,
                  ),
                ),
              )
            else
              ...plans.map((plan) => _MeetupPlanCard(
                    plan: plan,
                    matchId: matchId,
                  )),
          ],
        );
      },
    );
  }
}

class _MeetupPlanCard extends ConsumerStatefulWidget {
  const _MeetupPlanCard({
    required this.plan,
    required this.matchId,
  });

  final MeetupPlanModel plan;
  final int matchId;

  @override
  ConsumerState<_MeetupPlanCard> createState() => _MeetupPlanCardState();
}

class _MeetupPlanCardState extends ConsumerState<_MeetupPlanCard> {
  bool _isUpdating = false;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final plan = widget.plan;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title + status
          Row(
            children: [
              Expanded(
                child: Text(
                  plan.title,
                  style: GoogleFonts.dmSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: colors.textPrimary,
                  ),
                ),
              ),
              _StatusBadge(status: plan.status),
            ],
          ),
          const SizedBox(height: 8),

          // Date/time
          if (plan.scheduledAt != null) ...[
            Row(
              children: [
                Icon(LucideIcons.calendar,
                    size: 14, color: colors.textSecondary),
                const SizedBox(width: 6),
                Text(
                  plan.scheduledAtDisplay,
                  style: GoogleFonts.dmSans(
                    fontSize: 13,
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
          ],

          // Location
          if (plan.locationName.isNotEmpty) ...[
            Row(
              children: [
                Icon(LucideIcons.mapPin,
                    size: 14, color: colors.textSecondary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    plan.locationName,
                    style: GoogleFonts.dmSans(
                      fontSize: 13,
                      color: colors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
          ],

          // Notes
          if (plan.notes.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              plan.notes,
              style: GoogleFonts.dmSans(
                fontSize: 13,
                color: colors.textSecondary,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],

          // Action buttons
          if (plan.isActionable && !_isUpdating) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                if (plan.status == MeetupPlanStatus.proposed)
                  _ActionChip(
                    label: 'Aceptar',
                    color: AppColors.accentGreen,
                    onTap: () => _updateStatus('accepted'),
                  ),
                if (plan.status == MeetupPlanStatus.accepted) ...[
                  _ActionChip(
                    label: 'Confirmar',
                    color: AppColors.accentGreen,
                    onTap: () => _updateStatus('confirmed'),
                  ),
                ],
                const SizedBox(width: 8),
                _ActionChip(
                  label: 'Cancelar',
                  color: AppColors.accentCoral,
                  onTap: () => _updateStatus('cancelled'),
                ),
              ],
            ),
          ],
          if (_isUpdating) ...[
            const SizedBox(height: 12),
            const Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _updateStatus(String status) async {
    if (widget.plan.url == null) return;
    setState(() => _isUpdating = true);

    try {
      final api = ref.read(apiClientProvider);
      await api.updateMeetupPlanStatus(widget.plan.url!, status);
      ref.invalidate(meetupPlansForMatchProvider(widget.matchId));
    } catch (e) {
      if (mounted) {
        ErrorHandler.showError(context, mapError(e));
      }
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final MeetupPlanStatus status;

  @override
  Widget build(BuildContext context) {
    Color color;
    Color bgColor;
    switch (status) {
      case MeetupPlanStatus.proposed:
        color = AppColors.accentIndigo;
        bgColor = AppColors.of(context).badgeIndigo;
        break;
      case MeetupPlanStatus.accepted:
        color = AppColors.accentGreen;
        bgColor = AppColors.of(context).badgeGreen;
        break;
      case MeetupPlanStatus.confirmed:
        color = AppColors.accentGreen;
        bgColor = AppColors.of(context).badgeGreen;
        break;
      case MeetupPlanStatus.completed:
        color = AppColors.accentGreen;
        bgColor = AppColors.of(context).badgeGreen;
        break;
      case MeetupPlanStatus.cancelled:
        color = AppColors.accentCoral;
        bgColor = AppColors.of(context).badgeCoral;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        _label(status),
        style: GoogleFonts.dmSans(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  String _label(MeetupPlanStatus status) {
    switch (status) {
      case MeetupPlanStatus.proposed:
        return 'Propuesto';
      case MeetupPlanStatus.accepted:
        return 'Aceptado';
      case MeetupPlanStatus.confirmed:
        return 'Confirmado';
      case MeetupPlanStatus.completed:
        return 'Completado';
      case MeetupPlanStatus.cancelled:
        return 'Cancelado';
    }
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({
    required this.label,
    required this.color,
    required this.onTap,
  });

  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: color.withAlpha(25),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withAlpha(60)),
        ),
        child: Text(
          label,
          style: GoogleFonts.dmSans(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ),
    );
  }
}
