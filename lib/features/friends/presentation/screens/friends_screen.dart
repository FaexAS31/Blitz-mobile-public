import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/exceptions/exceptions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/error_messages.dart';
import '../../../../shared/widgets/error_state.dart';
import '../../../../shared/widgets/loading_state.dart';
import '../../providers/friends_providers.dart';
import '../widgets/friend_card.dart';
import '../widgets/friend_profile_sheet.dart';
import '../widgets/friend_request_card.dart';

class FriendsScreen extends ConsumerStatefulWidget {
  const FriendsScreen({super.key});

  @override
  ConsumerState<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends ConsumerState<FriendsScreen>
    with SingleTickerProviderStateMixin {
  final _searchController = TextEditingController();
  String _query = '';
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final friendsAsync = ref.watch(enrichedFriendsProvider);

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
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                    Text(
                      'Mis amigos',
                      style: GoogleFonts.bricolageGrotesque(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: colors.textPrimary,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => context.push('/friends/add'),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.accentCoral,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(LucideIcons.userPlus,
                            color: AppColors.textWhite, size: 20),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Search bar
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
              child: Container(
                height: 48,
                decoration: BoxDecoration(
                  color: colors.bgCard,
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Icon(LucideIcons.search,
                        color: colors.textPlaceholder, size: 18),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        onChanged: (v) => setState(() => _query = v),
                        style: GoogleFonts.dmSans(
                          fontSize: 15,
                          color: colors.textPrimary,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Buscar amigos...',
                          hintStyle: GoogleFonts.dmSans(
                            fontSize: 15,
                            color: colors.textPlaceholder,
                          ),
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                    if (_query.isNotEmpty)
                      GestureDetector(
                        onTap: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                        child: Icon(LucideIcons.x,
                            color: colors.textPlaceholder, size: 18),
                      ),
                  ],
                ),
              ),
            ),

            // Tabs
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: friendsAsync.when(
                data: (data) => _buildTabs(colors, data.friends),
                loading: () => _buildTabs(colors, []),
                error: (_, __) => _buildTabs(colors, []),
              ),
            ),

            // Content
            Expanded(
              child: friendsAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(24),
                  child: FriendsListSkeleton(count: 5),
                ),
                error: (error, _) {
                  final appError = mapError(error);
                  return ErrorState(
                    message: ErrorMessages.friendsLoadFailed,
                    details: appError.message,
                    icon: LucideIcons.userX,
                    onRetry: appError.isRecoverable
                        ? () => ref.invalidate(enrichedFriendsProvider)
                        : null,
                    onBack: () => context.pop(),
                  );
                },
                data: (data) {
                  final directFriends =
                      data.friends.where((f) => !f.isSolo).toList();
                  final soloFriends =
                      data.friends.where((f) => f.isSolo).toList();

                  return TabBarView(
                    controller: _tabController,
                    children: [
                      _buildFriendList(
                        directFriends,
                        data.requests,
                        colors,
                        isDirectTab: true,
                      ),
                      _buildFriendList(
                        soloFriends,
                        const [],
                        colors,
                        isDirectTab: false,
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabs(AppColorSet colors, List<FriendDisplay> allFriends) {
    final directCount = allFriends.where((f) => !f.isSolo).length;
    final soloCount = allFriends.where((f) => f.isSolo).length;

    return TabBar(
      controller: _tabController,
      labelColor: AppColors.accentCoral,
      unselectedLabelColor: colors.textSecondary,
      indicatorColor: AppColors.accentCoral,
      indicatorSize: TabBarIndicatorSize.label,
      labelStyle: GoogleFonts.dmSans(
        fontSize: 14,
        fontWeight: FontWeight.w700,
      ),
      unselectedLabelStyle: GoogleFonts.dmSans(
        fontSize: 14,
        fontWeight: FontWeight.w500,
      ),
      tabs: [
        Tab(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(LucideIcons.users, size: 16),
              const SizedBox(width: 6),
              Text('Directos${directCount > 0 ? ' ($directCount)' : ''}'),
            ],
          ),
        ),
        Tab(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(LucideIcons.heartHandshake, size: 16),
              const SizedBox(width: 6),
              Text('Solo${soloCount > 0 ? ' ($soloCount)' : ''}'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFriendList(
    List<FriendDisplay> allFriends,
    List<FriendDisplay> requests,
    AppColorSet colors, {
    required bool isDirectTab,
  }) {
    final friends = _query.isEmpty
        ? allFriends
        : allFriends
            .where((f) => f.name.toLowerCase().contains(_query.toLowerCase()))
            .toList();

    return RefreshIndicator(
      color: AppColors.accentCoral,
      onRefresh: () async {
        ref.invalidate(enrichedFriendsProvider);
        await ref.read(enrichedFriendsProvider.future);
      },
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          // Pending requests section (only in direct tab)
          if (isDirectTab && requests.isNotEmpty && _query.isEmpty) ...[
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(vertical: 8, horizontal: 14),
                  decoration: BoxDecoration(
                    color: colors.badgeCoral,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(LucideIcons.userCheck,
                          color: AppColors.accentCoral, size: 14),
                      const SizedBox(width: 6),
                      Text(
                        '${requests.length} solicitud${requests.length > 1 ? 'es' : ''}',
                        style: GoogleFonts.dmSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.accentCoral,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...requests.map(
              (r) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: FriendRequestCard(
                  name: r.name,
                  initials: r.initials,
                  avatarColor: r.avatarColor,
                  profilePhoto: r.profilePhoto,
                  onAccept: () => _acceptRequest(r),
                  onDecline: () => _declineRequest(r),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],

          // Friends list
          ...friends.map(
            (f) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: FriendCard(
                name: f.name,
                initials: f.initials,
                avatarColor: f.avatarColor,
                profilePhoto: f.profilePhoto,
                isSolo: f.isSolo,
                onTap: () => showFriendProfileSheet(context, f),
                onMore: () => _showFriendOptions(f),
              ),
            ),
          ),

          if (friends.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 40),
              child: Center(
                child: Column(
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: isDirectTab
                            ? colors.badgeIndigo
                            : colors.badgeCoral,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isDirectTab
                            ? LucideIcons.users
                            : LucideIcons.heartHandshake,
                        size: 36,
                        color: isDirectTab
                            ? AppColors.accentIndigo
                            : AppColors.accentCoral,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _query.isEmpty
                          ? (isDirectTab
                              ? 'Sin amigos directos aún'
                              : 'Sin conexiones de Solo Mode aún')
                          : 'No se encontraron amigos',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.bricolageGrotesque(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: Text(
                        _query.isEmpty
                            ? (isDirectTab
                                ? '¡Toca + para agregar tu primer amigo!'
                                : 'Cuando conectes con alguien en Solo Mode, aparecerán aquí.')
                            : '',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.dmSans(
                          fontSize: 14,
                          color: colors.textSecondary,
                        ),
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

  Future<void> _acceptRequest(FriendDisplay request) async {
    final notifier = ref.read(friendsNotifierProvider.notifier);
    final success = await notifier.acceptRequest(request.friendship);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success
              ? '¡${request.name} ahora es tu amigo!'
              : 'Error al aceptar solicitud'),
          backgroundColor:
              success ? AppColors.accentGreen : Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  Future<void> _declineRequest(FriendDisplay request) async {
    final notifier = ref.read(friendsNotifierProvider.notifier);
    final success = await notifier.declineRequest(request.friendship);
    if (mounted) {
      final colors = AppColors.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              success ? 'Solicitud rechazada' : 'Error al rechazar solicitud'),
          backgroundColor: success ? colors.textSecondary : Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  void _showFriendOptions(FriendDisplay friend) {
    final colors = AppColors.of(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: colors.bgPage,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: colors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              friend.name,
              style: GoogleFonts.bricolageGrotesque(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: Icon(LucideIcons.userMinus,
                  color: colors.textSecondary),
              title: Text(
                'Eliminar amigo',
                style: GoogleFonts.dmSans(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: colors.textPrimary,
                ),
              ),
              onTap: () async {
                Navigator.pop(ctx);
                _confirmRemoveFriend(friend);
              },
            ),
            ListTile(
              leading: const Icon(LucideIcons.ban, color: AppColors.accentCoral),
              title: Text(
                'Bloquear usuario',
                style: GoogleFonts.dmSans(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: AppColors.accentCoral,
                ),
              ),
              onTap: () {
                Navigator.pop(ctx);
                _confirmBlockUser(friend);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _confirmRemoveFriend(FriendDisplay friend) {
    final colors = AppColors.of(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          '¿Eliminar amigo?',
          style: GoogleFonts.bricolageGrotesque(fontWeight: FontWeight.w700),
        ),
        content: Text(
          '¿Estás seguro de que quieres eliminar a ${friend.name} de tus amigos?',
          style: GoogleFonts.dmSans(color: colors.textSecondary),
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
            onPressed: () async {
              Navigator.of(ctx).pop();
              final notifier = ref.read(friendsNotifierProvider.notifier);
              final success = await notifier.removeFriend(friend.friendship);
              if (mounted) {
                final snackColors = AppColors.of(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      success ? 'Amigo eliminado' : 'Error al eliminar amigo',
                      style: GoogleFonts.dmSans(color: Colors.white),
                    ),
                    backgroundColor: success ? snackColors.textSecondary : AppColors.accentCoral,
                  ),
                );
              }
            },
            child: Text(
              'Eliminar',
              style: GoogleFonts.dmSans(
                fontWeight: FontWeight.w600,
                color: AppColors.accentCoral,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmBlockUser(FriendDisplay friend) {
    final colors = AppColors.of(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          '¿Bloquear usuario?',
          style: GoogleFonts.bricolageGrotesque(fontWeight: FontWeight.w700),
        ),
        content: Text(
          '¿Estás seguro de que quieres bloquear a ${friend.name}? Será eliminado de tus amigos y no podrá contactarte.',
          style: GoogleFonts.dmSans(color: colors.textSecondary),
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
            onPressed: () async {
              Navigator.of(ctx).pop();
              final notifier = ref.read(friendsNotifierProvider.notifier);
              final success = await notifier.blockUser(friend.friendship);
              if (mounted) {
                final snackColors = AppColors.of(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      success ? 'Usuario bloqueado' : 'Error al bloquear usuario',
                      style: GoogleFonts.dmSans(color: Colors.white),
                    ),
                    backgroundColor: success ? snackColors.textSecondary : AppColors.accentCoral,
                  ),
                );
              }
            },
            child: Text(
              'Bloquear',
              style: GoogleFonts.dmSans(
                fontWeight: FontWeight.w600,
                color: AppColors.accentCoral,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
