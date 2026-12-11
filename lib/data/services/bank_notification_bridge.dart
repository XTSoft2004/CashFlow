import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

@immutable
class RawBankNotification {
  const RawBankNotification({
    required this.packageName,
    required this.title,
    required this.body,
  });

  final String packageName;
  final String title;
  final String body;
}

/// Platform bridge to Android `BankNotificationListenerService`.
class BankNotificationBridge {
  static const _methodChannel = MethodChannel(
    'com.xuantruong.cash_flow/notifications',
  );
  static const _eventChannel = EventChannel(
    'com.xuantruong.cash_flow/notification_stream',
  );

  Future<bool> isPermissionGranted() async {
    try {
      final granted = await _methodChannel.invokeMethod<bool>(
        'isPermissionGranted',
      );
      return granted ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> openNotificationSettings() async {
    try {
      await _methodChannel.invokeMethod<bool>('openNotificationSettings');
    } catch (_) {
      // Ignored on non-Android platforms or widget tests.
    }
  }

  Future<List<RawBankNotification>> drainPending() async {
    try {
      final rawList = await _methodChannel.invokeListMethod<dynamic>(
        'drainPendingNotifications',
      );
      if (rawList == null) return const [];
      return rawList
          .whereType<Map<dynamic, dynamic>>()
          .map(
            (m) => RawBankNotification(
              packageName: (m['packageName'] ?? '').toString(),
              title: (m['title'] ?? '').toString(),
              body: (m['body'] ?? '').toString(),
            ),
          )
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Stream<RawBankNotification> get notifications {
    try {
      return _eventChannel.receiveBroadcastStream().map((event) {
        final m = event as Map<dynamic, dynamic>;
        return RawBankNotification(
          packageName: (m['packageName'] ?? '').toString(),
          title: (m['title'] ?? '').toString(),
          body: (m['body'] ?? '').toString(),
        );
      });
    } catch (_) {
      return const Stream<RawBankNotification>.empty();
    }
  }
}
