import 'package:flutter/material.dart';

enum NotificationChannel { matches, friends }

class _QueuedNotification {
  const _QueuedNotification(this.title, this.message);

  final String title;
  final String message;
}

class NotificationCenter extends ChangeNotifier {
  NotificationCenter(this.navigatorKey);

  final GlobalKey<NavigatorState> navigatorKey;
  final Map<NotificationChannel, bool> _badges = {
    NotificationChannel.matches: false,
    NotificationChannel.friends: false,
  };
  final List<_QueuedNotification> _queue = [];
  bool _showingDialog = false;
  int _currentTabIndex = 0;

  bool get hasMatchesBadge => _badges[NotificationChannel.matches] == true;
  bool get hasFriendsBadge => _badges[NotificationChannel.friends] == true;
  bool get isMatchesTabActive =>
      _currentTabIndex == _indexForChannel(NotificationChannel.matches);
  bool get isFriendsTabActive =>
      _currentTabIndex == _indexForChannel(NotificationChannel.friends);

  void updateCurrentTab(int index) {
    _currentTabIndex = index;
    final channel = _channelForIndex(index);
    if (channel != null && _badges[channel] == true) {
      _badges[channel] = false;
    }
    notifyListeners();
  }

  void clearBadge(NotificationChannel channel) {
    if (_badges[channel] == true) {
      _badges[channel] = false;
      notifyListeners();
    }
  }

  void notify(
    NotificationChannel channel, {
    required String title,
    required String message,
  }) {
    final channelIndex = _indexForChannel(channel);
    if (channelIndex == null || channelIndex != _currentTabIndex) {
      if (_badges[channel] != true) {
        _badges[channel] = true;
        notifyListeners();
      }
    }
    _queue.add(_QueuedNotification(title, message));
    _showNext();
  }

  NotificationChannel? _channelForIndex(int index) {
    switch (index) {
      case 0:
        return NotificationChannel.matches;
      case 1:
        return NotificationChannel.friends;
      default:
        return null;
    }
  }

  int? _indexForChannel(NotificationChannel channel) {
    switch (channel) {
      case NotificationChannel.matches:
        return 0;
      case NotificationChannel.friends:
        return 1;
    }
  }

  void _showNext() {
    if (_showingDialog || _queue.isEmpty) {
      return;
    }
    final context = navigatorKey.currentContext;
    if (context == null) {
      // Esperar al siguiente frame si aun no hay contexto disponible.
      WidgetsBinding.instance.addPostFrameCallback((_) => _showNext());
      return;
    }
    final notification = _queue.removeAt(0);
    _showingDialog = true;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(notification.title),
        content: Text(notification.message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    ).then((_) {
      _showingDialog = false;
      WidgetsBinding.instance.addPostFrameCallback((_) => _showNext());
    });
  }
}
