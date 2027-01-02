import 'dart:async';
import 'dart:convert';

import 'package:cash_flow/core/result/result.dart';
import 'package:cash_flow/core/utils/debt_reminders.dart';
import 'package:cash_flow/core/utils/home_widget_snapshot.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

@immutable
class RawBankNotification {
  const RawBankNotification({
    required this.packageName,
    required this.title,
    required this.body,
    this.receivedAt,
    this.eventId,
  });

  final String packageName;
  final String title;
  final String body;
  final DateTime? receivedAt;
  final String? eventId;
}

/// Platform bridge to Android `BankNotificationListenerService`.
class BankNotificationBridge {
  static bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static const _methodChannel = MethodChannel(
    'com.xtsoft.cashflow/notifications',
  );
  static const _eventChannel = EventChannel(
    'com.xtsoft.cashflow/notification_stream',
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

  Future<bool> requestPostNotificationPermission() async {
    try {
      return await _methodChannel.invokeMethod<bool>(
            'requestPostNotificationPermission',
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> isPostNotificationGranted() async {
    try {
      return await _methodChannel.invokeMethod<bool>(
            'isPostNotificationGranted',
          ) ??
          !_isAndroid;
    } catch (_) {
      return !_isAndroid;
    }
  }

  Future<bool> isCameraPermissionGranted() async {
    try {
      return await _methodChannel.invokeMethod<bool>(
            'isCameraPermissionGranted',
          ) ??
          !_isAndroid;
    } catch (_) {
      return !_isAndroid;
    }
  }

  Future<bool> requestCameraPermission() async {
    try {
      return await _methodChannel.invokeMethod<bool>(
            'requestCameraPermission',
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<void> openAppSettings() async {
    try {
      await _methodChannel.invokeMethod<bool>('openAppSettings');
    } catch (_) {}
  }

  Future<bool> isIgnoringBatteryOptimizations() async {
    try {
      return await _methodChannel.invokeMethod<bool>(
            'isIgnoringBatteryOptimizations',
          ) ??
          true;
    } catch (_) {
      return true;
    }
  }

  Future<bool> requestIgnoreBatteryOptimizations() async {
    try {
      return await _methodChannel.invokeMethod<bool>(
            'requestIgnoreBatteryOptimizations',
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<String> getDeviceBrand() async {
    try {
      return await _methodChannel.invokeMethod<String>('getDeviceBrand') ?? '';
    } catch (_) {
      return '';
    }
  }

  /// What the user said, or null when they backed out. Fails on a device
  /// without speech recognition.
  Future<Result<String?, Exception>> startVoiceInput() async {
    try {
      final text = await _methodChannel.invokeMethod<String>('startVoiceInput');
      final trimmed = text?.trim();
      return Ok((trimmed == null || trimmed.isEmpty) ? null : trimmed);
    } on Exception catch (e) {
      return Err(e);
    }
  }

  static final StreamController<String> _tapController =
      StreamController<String>.broadcast();
  static final StreamController<String> _widgetActionController =
      StreamController<String>.broadcast();
  static bool _methodHandlerRegistered = false;

  void _ensureMethodHandler() {
    if (_methodHandlerRegistered) return;
    _methodHandlerRegistered = true;
    _methodChannel.setMethodCallHandler((call) async {
      if (call.method == 'onTransactionNotificationTapped') {
        final id = call.arguments?.toString().trim();
        if (id != null && id.isNotEmpty) {
          _tapController.add(id);
        }
      } else if (call.method == 'onWidgetAction') {
        final action = call.arguments?.toString().trim();
        if (action != null && action.isNotEmpty) {
          _widgetActionController.add(action);
        }
      }
    });
  }

  Stream<String> get tappedTransactionIds {
    _ensureMethodHandler();
    return _tapController.stream;
  }

  Stream<String> get widgetActions {
    _ensureMethodHandler();
    return _widgetActionController.stream;
  }

  Future<String?> consumeTappedTransactionId() async {
    _ensureMethodHandler();
    try {
      final id = await _methodChannel.invokeMethod<String>(
        'consumeTappedTransactionId',
      );
      final trimmed = id?.trim();
      return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
    } catch (_) {
      return null;
    }
  }

  Future<String?> consumeWidgetAction() async {
    _ensureMethodHandler();
    try {
      final action = await _methodChannel.invokeMethod<String>(
        'consumeWidgetAction',
      );
      final trimmed = action?.trim();
      return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
    } catch (_) {
      return null;
    }
  }

  Future<void> updateHomeWidgets(HomeWidgetSnapshot snapshot) async {
    try {
      await _methodChannel.invokeMethod<void>(
        'updateHomeWidgets',
        snapshot.toMap(),
      );
    } catch (_) {}
  }

  /// Replaces every pending due-date reminder with [reminders].
  Future<void> scheduleDebtReminders(List<DebtReminder> reminders) async {
    try {
      await _methodChannel.invokeMethod<bool>('scheduleDebtReminders', [
        // shortcut: the 100 nearest, Android caps an app at 500 alarms; page
        // them if someone ever keeps that many dated loans.
        for (final r in reminders.take(100))
          {
            'id': r.id,
            'title': r.title,
            'body': r.body,
            'atMs': r.at.millisecondsSinceEpoch,
          },
      ]);
    } catch (_) {
      // Android only; the app still shows due loans on its own screens.
    }
  }

  Future<void> showLocalNotification({
    required String title,
    required String body,
    String? entryId,
  }) async {
    try {
      await _methodChannel.invokeMethod<bool>('showLocalNotification', {
        'title': title,
        'body': body,
        if (entryId != null && entryId.isNotEmpty) 'entryId': entryId,
      });
    } catch (_) {}
  }

  Future<({bool enabled, Map<String, String> packages})?>
  loadCaptureConfiguration() async {
    try {
      final data = await _methodChannel.invokeMapMethod<String, Object?>(
        'notificationCaptureConfig',
      );
      if (data == null) return null;
      final packages =
          jsonDecode(data['packages'] as String) as Map<String, dynamic>;
      return (
        enabled: data['enabled'] == true,
        packages: packages.cast<String, String>(),
      );
    } on Exception {
      return null;
    }
  }

  Future<void> saveCaptureConfiguration(
    bool enabled,
    Map<String, String> packages, {
    List<String> knownPackages = const [],
  }) async {
    try {
      await _methodChannel.invokeMethod<void>('setNotificationCaptureConfig', {
        'enabled': enabled,
        'packages': jsonEncode(packages),
        'knownPackages': knownPackages,
      });
    } on MissingPluginException {
      // Android-only bridge.
    }
  }

  static const pendingPageSize = 64;

  Future<bool> isListenerConnected() async {
    try {
      return await _methodChannel.invokeMethod<bool>(
            'isNotificationListenerConnected',
          ) ??
          false;
    } on Exception {
      return false;
    }
  }

  Future<void> acknowledgeAll(List<String> eventIds) async {
    if (eventIds.isEmpty) return;
    await _methodChannel.invokeMethod<void>('acknowledgeNotifications', {
      'ids': eventIds,
    });
  }

  Future<List<RawBankNotification>> pendingPage({
    RawBankNotification? after,
  }) async {
    try {
      final rawList = await _methodChannel.invokeListMethod<dynamic>(
        'pendingNotificationPage',
        {
          if (after != null)
            'afterTime': after.receivedAt?.millisecondsSinceEpoch ?? 0,
          if (after != null) 'afterId': after.eventId,
          'limit': pendingPageSize,
        },
      );
      return (rawList ?? const [])
          .whereType<Map<Object?, Object?>>()
          .map(_decode)
          .toList();
    } on MissingPluginException {
      return const [];
    }
  }

  Stream<RawBankNotification> get notifications => _eventChannel
      .receiveBroadcastStream()
      .where((event) => event is Map<Object?, Object?>)
      .cast<Map<Object?, Object?>>()
      .map(_decode);

  static RawBankNotification _decode(Map<Object?, Object?> values) {
    final ms = values['receivedAtMs'];
    return RawBankNotification(
      packageName: (values['packageName'] ?? '').toString(),
      title: (values['title'] ?? '').toString(),
      body: (values['body'] ?? '').toString(),
      receivedAt: ms is int && ms > 0
          ? DateTime.fromMillisecondsSinceEpoch(ms)
          : null,
      eventId: values['eventId'] as String?,
    );
  }
}
