import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../blitz/providers/blitz_providers.dart';
import '../../providers/chat_providers.dart';

/// Fetches the current Blitz proposal state for a Solo Mode chat.
final soloBlitzProposalProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, int>((ref, soloMatchId) async {
  final api = ref.watch(apiClientProvider);
  return api.getSoloBlitzProposal(soloMatchId);
});

/// Banner shown at the top of Solo Mode chats with a CTA to start a shared
/// Blitz. When both users propose the same activity, a public Blitz is created
/// and appears in Blitz discovery.
class SoloBlitzCta extends ConsumerWidget {
  const SoloBlitzCta({
    super.key,
    required this.chatId,
    required this.soloMatchId,
  });

  final int chatId;
  final int soloMatchId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final proposalAsync = ref.watch(soloBlitzProposalProvider(soloMatchId));

    return proposalAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => _buildPropose(context, ref, colors),
      data: (data) {
        final blitzId = data['blitz_id'] as int?;
        final proposal = data['proposal'] as Map?;

        if (blitzId != null) {
          return _buildStarted(context, ref, colors, blitzId);
        }

        if (proposal != null) {
          return _buildPending(
            context,
            ref,
            colors,
            proposerId: proposal['proposer_id'] as int?,
            activityType: proposal['activity_type'] as String? ?? '',
            durationMinutes: (proposal['duration_minutes'] as num?)?.toInt() ?? 60,
          );
        }

        return _buildPropose(context, ref, colors);
      },
    );
  }

  Widget _buildPropose(BuildContext context, WidgetRef ref, AppColorSet colors) {
    return _BannerShell(
      colors: colors,
      icon: LucideIcons.zap,
      iconColor: AppColors.accentCoral,
      title: 'Crea un Blitz juntos',
      subtitle:
          'Propongan una actividad. Cuando ambos confirmen, su Blitz aparecerá en el descubrimiento.',
      actionLabel: 'Proponer Blitz',
      onAction: () => _openProposeSheet(context, ref),
    );
  }

  Widget _buildPending(
    BuildContext context,
    WidgetRef ref,
    AppColorSet colors, {
    int? proposerId,
    required String activityType,
    required int durationMinutes,
  }) {
    final currentUserId = ref.watch(currentUserProvider).valueOrNull?.id;
    final isMyProposal = proposerId != null && currentUserId == proposerId;

    if (isMyProposal) {
      return _BannerShell(
        colors: colors,
        icon: LucideIcons.clock,
        iconColor: AppColors.accentIndigo,
        title: 'Esperando confirmación',
        subtitle:
            'Propusiste $activityType ($durationMinutes min). Cuando tu conexión confirme, el Blitz se creará.',
        actionLabel: null,
      );
    }

    return _BannerShell(
      colors: colors,
      icon: LucideIcons.heartHandshake,
      iconColor: AppColors.accentIndigo,
      title: 'Tu conexión propuso un Blitz',
      subtitle:
          'Actividad: $activityType ($durationMinutes min). Confirma para iniciarlo.',
      actionLabel: 'Confirmar e iniciar',
      onAction: () => _confirm(
        context,
        ref,
        activityType: activityType,
        durationMinutes: durationMinutes,
      ),
    );
  }

  Widget _buildStarted(BuildContext context, WidgetRef ref, AppColorSet colors, int blitzId) {
    return _BannerShell(
      colors: colors,
      icon: LucideIcons.flame,
      iconColor: AppColors.accentCoral,
      title: '¡Blitz activo!',
      subtitle:
          'Su Blitz ya aparece en el descubrimiento. Otros grupos podrán hacer match con ustedes.',
      actionLabel: 'Ver Blitz',
      onAction: () {
        // BlitzTabScreen watches activeBlitzProvider and auto-renders
        // BlitzLiveScreen when a blitz is active. There is no
        // /blitz/live/:id route by design — invalidate + switch tabs.
        ref.invalidate(activeBlitzProvider);
        context.go('/blitz');
      },
    );
  }

  Future<void> _openProposeSheet(BuildContext context, WidgetRef ref) async {
    final result = await showModalBottomSheet<_ProposalForm>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const _ProposeSheet(),
    );

    if (result == null) return;

    await _propose(
      context,
      ref,
      activityType: result.activityType,
      durationMinutes: result.durationMinutes,
    );
  }

  Future<void> _propose(
    BuildContext context,
    WidgetRef ref, {
    required String activityType,
    required int durationMinutes,
  }) async {
    final api = ref.read(apiClientProvider);
    try {
      final result = await api.proposeSoloBlitz(
        soloMatchId,
        activityType: activityType,
        durationMinutes: durationMinutes,
      );
      ref.invalidate(soloBlitzProposalProvider(soloMatchId));
      ref.invalidate(chatMessagesProvider);
      final status = result['status'] as String?;
      if (status == 'started') {
        ref.invalidate(activeBlitzProvider);
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('¡Blitz creado! Abriendo swipes...'),
            backgroundColor: AppColors.accentIndigo,
            duration: Duration(seconds: 2),
          ),
        );
        context.go('/blitz');
        return;
      }
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Propuesta enviada. Esperando confirmación.'),
          backgroundColor: AppColors.accentIndigo,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo enviar la propuesta: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _confirm(
    BuildContext context,
    WidgetRef ref, {
    required String activityType,
    required int durationMinutes,
  }) async {
    await _propose(
      context,
      ref,
      activityType: activityType,
      durationMinutes: durationMinutes,
    );
  }
}

class _BannerShell extends StatelessWidget {
  const _BannerShell({
    required this.colors,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final AppColorSet colors;
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 4),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: iconColor.withValues(alpha: 0.4), width: 1),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.bricolageGrotesque(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: GoogleFonts.dmSans(
                    fontSize: 12,
                    color: colors.textSecondary,
                    height: 1.3,
                  ),
                ),
                if (actionLabel != null && onAction != null) ...[
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: onAction,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: iconColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        actionLabel!,
                        style: GoogleFonts.dmSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProposalForm {
  const _ProposalForm({required this.activityType, required this.durationMinutes});
  final String activityType;
  final int durationMinutes;
}

class _ProposeSheet extends StatefulWidget {
  const _ProposeSheet();

  @override
  State<_ProposeSheet> createState() => _ProposeSheetState();
}

class _ProposeSheetState extends State<_ProposeSheet> {
  static const _activities = [
    'Café',
    'Comida',
    'Cena',
    'Drinks',
    'Caminar',
    'Cine',
    'Deporte',
    'Música',
    'Estudiar',
    'Aventura',
  ];

  static const _durations = [
    (label: '30 min', minutes: 30),
    (label: '1 hora', minutes: 60),
    (label: '3 horas', minutes: 180),
    (label: '1 día', minutes: 60 * 24),
  ];

  String? _activity;
  int _durationMinutes = 60;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final canSubmit = _activity != null;

    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.5,
      maxChildSize: 0.92,
      expand: false,
      builder: (context, scrollController) => Container(
        decoration: BoxDecoration(
          color: colors.bgPage,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: colors.textSecondary.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Text(
              'Proponer Blitz',
              style: GoogleFonts.bricolageGrotesque(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Cuando tu conexión confirme la misma actividad, su Blitz se publicará automáticamente.',
              textAlign: TextAlign.center,
              style: GoogleFonts.dmSans(
                fontSize: 12,
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: ListView(
                controller: scrollController,
                children: [
                  Text(
                    'Actividad',
                    style: GoogleFonts.dmSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _activities.map((a) {
                      final selected = _activity == a;
                      return GestureDetector(
                        onTap: () => setState(() => _activity = a),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.accentCoral
                                : colors.bgCard,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: selected
                                  ? AppColors.accentCoral
                                  : colors.textSecondary.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Text(
                            a,
                            style: GoogleFonts.dmSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: selected ? Colors.white : colors.textPrimary,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Duración',
                    style: GoogleFonts.dmSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _durations.map((d) {
                      final selected = _durationMinutes == d.minutes;
                      return GestureDetector(
                        onTap: () =>
                            setState(() => _durationMinutes = d.minutes),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.accentIndigo
                                : colors.bgCard,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: selected
                                  ? AppColors.accentIndigo
                                  : colors.textSecondary.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Text(
                            d.label,
                            style: GoogleFonts.dmSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: selected ? Colors.white : colors.textPrimary,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: canSubmit
                    ? () => Navigator.of(context).pop(
                          _ProposalForm(
                            activityType: _activity!,
                            durationMinutes: _durationMinutes,
                          ),
                        )
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accentCoral,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  'Enviar propuesta',
                  style: GoogleFonts.dmSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
