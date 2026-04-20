import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/models.dart';
import '../../providers/solo_providers.dart';
import '../widgets/connection_card.dart';

/// Screen showing the user's sent Solo Mode connections in 2 tabs:
/// Pendientes, Aceptadas.
class SentConnectionsScreen extends ConsumerStatefulWidget {
  const SentConnectionsScreen({super.key});

  @override
  ConsumerState<SentConnectionsScreen> createState() =>
      _SentConnectionsScreenState();
}

class _SentConnectionsScreenState extends ConsumerState<SentConnectionsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Scaffold(
      backgroundColor: colors.bgPage,
      appBar: AppBar(
        backgroundColor: colors.bgPage,
        elevation: 0,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, color: colors.textPrimary),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Mis Conexiones',
          style: GoogleFonts.bricolageGrotesque(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: colors.textPrimary,
          ),
        ),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.accentCoral,
          unselectedLabelColor: colors.textSecondary,
          indicatorColor: AppColors.accentCoral,
          labelStyle: GoogleFonts.dmSans(
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
          unselectedLabelStyle: GoogleFonts.dmSans(
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
          tabs: const [
            Tab(text: 'Pendientes'),
            Tab(text: 'Aceptadas'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _ConnectionTab(
            params: (status: 'pending', direction: 'sent'),
            emptyIcon: LucideIcons.clock,
            emptyTitle: 'Sin conexiones pendientes',
            emptySubtitle: 'Tus solicitudes enviadas aparecerán aquí',
          ),
          _ConnectionTab(
            params: (
              status: 'matched,coordinating,ready,started',
              direction: 'sent'
            ),
            emptyIcon: LucideIcons.checkCircle,
            emptyTitle: 'Sin conexiones aceptadas',
            emptySubtitle: 'Cuando alguien acepte tu conexión, la verás aquí',
          ),
        ],
      ),
    );
  }
}

class _ConnectionTab extends ConsumerWidget {
  const _ConnectionTab({
    required this.params,
    required this.emptyIcon,
    required this.emptyTitle,
    required this.emptySubtitle,
  });

  final ({String? status, String? direction}) params;
  final IconData emptyIcon;
  final String emptyTitle;
  final String emptySubtitle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final matchesAsync = ref.watch(soloMatchesProvider(params));

    return matchesAsync.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: AppColors.accentCoral),
      ),
      error: (_, _) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(LucideIcons.alertCircle, size: 40, color: colors.textPlaceholder),
            const SizedBox(height: 12),
            Text(
              'Error loading connections',
              style: GoogleFonts.dmSans(
                fontSize: 14,
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () => ref.invalidate(soloMatchesProvider(params)),
              child: Text(
                'Retry',
                style: GoogleFonts.dmSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.accentCoral,
                ),
              ),
            ),
          ],
        ),
      ),
      data: (matches) {
        if (matches.isEmpty) {
          return _buildEmpty(colors);
        }
        return RefreshIndicator(
          color: AppColors.accentCoral,
          onRefresh: () async {
            ref.invalidate(soloMatchesProvider(params));
          },
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: matches.length,
            itemBuilder: (context, index) {
              final match = matches[index];
              return ConnectionCard(
                match: match,
                onTap: () => _onTap(context, match),
              );
            },
          ),
        );
      },
    );
  }

  void _onTap(BuildContext context, SoloMatchModel match) {
    // Navigate to coordination for actionable statuses
    if (match.isActive && match.id != null) {
      context.push('/solo/coordination/${match.id}');
    }
  }

  Widget _buildEmpty(AppColorSet colors) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: colors.bgCard,
                shape: BoxShape.circle,
              ),
              child: Icon(emptyIcon, size: 28, color: colors.textPlaceholder),
            ),
            const SizedBox(height: 16),
            Text(
              emptyTitle,
              style: GoogleFonts.dmSans(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: colors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              emptySubtitle,
              style: GoogleFonts.dmSans(
                fontSize: 13,
                color: colors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
