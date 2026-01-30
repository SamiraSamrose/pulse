import 'package:flutter/foundation.dart';
import 'package:pulse_client/pulse_client.dart';

class NotificationProvider extends ChangeNotifier {
  final Client _client;
  
  List<Notification> _notifications = [];
  bool _isLoading = false;

  List<Notification> get notifications => _notifications;
  bool get isLoading => _isLoading;
  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  NotificationProvider(this._client) {
    _loadNotifications();
    _setupWebSocket();
  }

  Future<void> _loadNotifications() async {
    _isLoading = true;
    notifyListeners();

    try {
      _notifications = await _client.notification.getActiveNotifications('current_user');
    } catch (e) {
      debugPrint('Error loading notifications: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _setupWebSocket() {
    _client.notification.watchNotifications('current_user').listen((notification) {
      _notifications.insert(0, notification);
      notifyListeners();
    });
  }

  Future<void> markAsRead(int notificationId) async {
    try {
      await _client.notification.markAsRead(notificationId);
      
      final index = _notifications.indexWhere((n) => n.id == notificationId);
      if (index != -1) {
        _notifications[index].isRead = true;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error marking notification as read: $e');
    }
  }

  Future<void> refresh() async {
    await _loadNotifications();
  }
}
