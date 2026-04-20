import 'package:isar/isar.dart';

import '../../../shared/models/notification_model.dart';
import '../collections/cached_notification.dart';

class NotificationCacheRepository {
  NotificationCacheRepository(this._isar);
  final Isar _isar;

  Future<List<NotificationModel>> getAll() async {
    final cached = await _isar.cachedNotifications.where().findAll();
    return cached.map((c) => c.toModel()).toList();
  }

  Future<void> putAll(List<NotificationModel> notifications) async {
    await _isar.writeTxn(() async {
      await _isar.cachedNotifications.putAll(
        notifications.map((n) => CachedNotification.fromModel(n)).toList(),
      );
    });
  }

  Future<void> clear() async {
    await _isar.writeTxn(() => _isar.cachedNotifications.clear());
  }
}
