import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../core/exceptions/exceptions.dart';
import '../../core/theme/app_colors.dart';
import 'error_state.dart';

/// Standardized builder for [AsyncValue] that provides consistent
/// loading, error, and data states across the app.
///
/// Replaces the repetitive `.when(loading: ..., error: ..., data: ...)` pattern
/// with a single widget that handles all cases with proper UI.
///
/// Usage:
/// ```dart
/// final groupAsync = ref.watch(groupDetailProvider(groupId));
///
/// AsyncValueBuilder<GroupModel>(
///   value: groupAsync,
///   loading: const GroupCardSkeleton(),
///   onRetry: () => ref.invalidate(groupDetailProvider(groupId)),
///   builder: (group) => GroupDetailContent(group: group),
/// )
/// ```
class AsyncValueBuilder<T> extends StatelessWidget {
  const AsyncValueBuilder({
    super.key,
    required this.value,
    required this.builder,
    this.loading,
    this.errorMessage,
    this.onRetry,
    this.onBack,
    this.compact = false,
    this.skipLoadingOnRefresh = true,
  });

  /// The [AsyncValue] to observe.
  final AsyncValue<T> value;

  /// Builder for the data state. Called with non-null data.
  final Widget Function(T data) builder;

  /// Custom loading widget (e.g., a shimmer skeleton).
  /// If null, shows a centered [CircularProgressIndicator].
  final Widget? loading;

  /// Custom error message. If null, uses the exception's message.
  final String? errorMessage;

  /// Retry callback shown on error. If null, no retry button is shown.
  final VoidCallback? onRetry;

  /// Back callback shown on error. If null, no back button is shown.
  final VoidCallback? onBack;

  /// Whether to use compact error layout.
  final bool compact;

  /// Whether to skip showing loading state when refreshing (has previous data).
  /// Defaults to true so data stays visible during refresh.
  final bool skipLoadingOnRefresh;

  @override
  Widget build(BuildContext context) {
    return value.when(
      skipLoadingOnRefresh: skipLoadingOnRefresh,
      loading: () {
        return loading ??
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: CircularProgressIndicator(
                  color: AppColors.accentCoral,
                ),
              ),
            );
      },
      error: (error, _) {
        final appError = mapError(error);
        return ErrorState(
          message: errorMessage ?? appError.message,
          details: appError.details,
          onRetry: appError.isRecoverable ? onRetry : null,
          onBack: onBack,
          compact: compact,
        );
      },
      data: (data) => builder(data),
    );
  }
}

/// A variant that handles nullable data with a custom empty state.
///
/// Usage:
/// ```dart
/// AsyncValueBuilderNullable<ProfileModel>(
///   value: profileAsync,
///   loading: const ProfileLoadingSkeleton(),
///   emptyMessage: 'No profile found',
///   onRetry: () => ref.invalidate(currentProfileProvider),
///   builder: (profile) => ProfileContent(profile: profile),
/// )
/// ```
class AsyncValueBuilderNullable<T> extends StatelessWidget {
  const AsyncValueBuilderNullable({
    super.key,
    required this.value,
    required this.builder,
    this.loading,
    this.emptyWidget,
    this.emptyMessage = 'Nothing here yet',
    this.emptyIcon = LucideIcons.inbox,
    this.errorMessage,
    this.onRetry,
    this.onBack,
    this.compact = false,
  });

  /// The [AsyncValue] to observe.
  final AsyncValue<T?> value;

  /// Builder for the data state. Only called when data is non-null.
  final Widget Function(T data) builder;

  /// Custom loading widget.
  final Widget? loading;

  /// Custom empty state widget. Takes priority over [emptyMessage].
  final Widget? emptyWidget;

  /// Message when data is null.
  final String emptyMessage;

  /// Icon for the empty state.
  final IconData emptyIcon;

  /// Custom error message.
  final String? errorMessage;

  /// Retry callback.
  final VoidCallback? onRetry;

  /// Back callback.
  final VoidCallback? onBack;

  /// Compact layout.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return value.when(
      skipLoadingOnRefresh: true,
      loading: () {
        return loading ??
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: CircularProgressIndicator(
                  color: AppColors.accentCoral,
                ),
              ),
            );
      },
      error: (error, _) {
        final appError = mapError(error);
        return ErrorState(
          message: errorMessage ?? appError.message,
          details: appError.details,
          onRetry: appError.isRecoverable ? onRetry : null,
          onBack: onBack,
          compact: compact,
        );
      },
      data: (data) {
        if (data == null) {
          return emptyWidget ?? _buildDefaultEmpty(context);
        }
        return builder(data);
      },
    );
  }

  Widget _buildDefaultEmpty(BuildContext context) {
    final colors = AppColors.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: colors.bgCard,
                shape: BoxShape.circle,
              ),
              child: Icon(emptyIcon, color: colors.textPlaceholder, size: 28),
            ),
            const SizedBox(height: 16),
            Text(
              emptyMessage,
              textAlign: TextAlign.center,
              style: GoogleFonts.dmSans(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: colors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A variant for lists that includes empty state handling.
///
/// Usage:
/// ```dart
/// AsyncValueListBuilder<GroupModel>(
///   value: groupsAsync,
///   loading: const GroupsListSkeleton(),
///   emptyMessage: 'No groups yet',
///   emptyIcon: LucideIcons.users,
///   onRetry: () => ref.invalidate(userGroupsProvider),
///   itemBuilder: (group) => GroupCard(group: group),
/// )
/// ```
class AsyncValueListBuilder<T> extends StatelessWidget {
  const AsyncValueListBuilder({
    super.key,
    required this.value,
    required this.itemBuilder,
    this.loading,
    this.emptyWidget,
    this.emptyMessage = 'Nothing here yet',
    this.emptyIcon = LucideIcons.inbox,
    this.errorMessage,
    this.onRetry,
    this.separator,
    this.padding,
    this.compact = false,
  });

  /// The [AsyncValue] containing a list.
  final AsyncValue<List<T>> value;

  /// Builder for each item in the list.
  final Widget Function(T item) itemBuilder;

  /// Custom loading widget.
  final Widget? loading;

  /// Custom empty state widget.
  final Widget? emptyWidget;

  /// Message when list is empty.
  final String emptyMessage;

  /// Icon for the empty state.
  final IconData emptyIcon;

  /// Custom error message.
  final String? errorMessage;

  /// Retry callback.
  final VoidCallback? onRetry;

  /// Separator between items.
  final Widget? separator;

  /// Padding around the list.
  final EdgeInsets? padding;

  /// Compact error layout.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return value.when(
      skipLoadingOnRefresh: true,
      loading: () {
        return loading ??
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: CircularProgressIndicator(
                  color: AppColors.accentCoral,
                ),
              ),
            );
      },
      error: (error, _) {
        final appError = mapError(error);
        return ErrorState(
          message: errorMessage ?? appError.message,
          details: appError.details,
          onRetry: appError.isRecoverable ? onRetry : null,
          compact: compact,
        );
      },
      data: (items) {
        if (items.isEmpty) {
          return emptyWidget ?? _buildDefaultEmpty(context);
        }
        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: padding ?? EdgeInsets.zero,
          itemCount: items.length,
          separatorBuilder: (_, _) =>
              separator ?? const SizedBox(height: 12),
          itemBuilder: (_, index) => itemBuilder(items[index]),
        );
      },
    );
  }

  Widget _buildDefaultEmpty(BuildContext context) {
    final colors = AppColors.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: colors.bgCard,
                shape: BoxShape.circle,
              ),
              child: Icon(emptyIcon, color: colors.textPlaceholder, size: 28),
            ),
            const SizedBox(height: 16),
            Text(
              emptyMessage,
              textAlign: TextAlign.center,
              style: GoogleFonts.dmSans(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: colors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
