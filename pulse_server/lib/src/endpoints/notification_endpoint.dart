import 'package:serverpod/serverpod.dart';
import '../services/conflict_detection_service.dart';
import '../models/notification.dart';

class NotificationEndpoint extends Endpoint {
  final ConflictDetectionService _conflictService = ConflictDetectionService();

  Future<List<Notification>> getActiveNotifications(Session session, String userId) async {
    return await session.db.find<Notification>(
      where: (t) => t.userId.equals(userId) & t.isRead.equals(false),
      orderBy: (t) => t.createdAt,
      orderDescending: true,
    );
  }

  Future<void> markAsRead(Session session, int notificationId) async {
    final notification = await session.db.findById<Notification>(notificationId);
    
    if (notification != null) {
      notification.isRead = true;
      notification.readAt = DateTime.now();
      await session.db.updateRow(notification);
    }
  }

  Future<Map<String, dynamic>> checkForConflicts(
    Session session,
    String repository,
    String filePath,
    String userId,
  ) async {
    final conflicts = await _conflictService.detectConflicts(
      session,
      repository,
      filePath,
      userId,
    );

    if (conflicts.isNotEmpty) {
      for (final conflict in conflicts) {
        final notification = Notification(
          userId: userId,
          title: 'Potential Code Conflict Detected',
          message: conflict['message'],
          notificationType: 'conflict',
          metadata: conflict,
          isRead: false,
          createdAt: DateTime.now(),
        );
        
        await session.db.insertRow(notification);
      }
    }

    return {
      'hasConflicts': conflicts.isNotEmpty,
      'conflicts': conflicts,
    };
  }

  Stream<Notification> watchNotifications(Session session, String userId) async* {
    await for (final notification in session.messages.createStream<Notification>('notifications_$userId')) {
      yield notification;
    }
  }
}
