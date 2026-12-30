import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:workmanager/workmanager.dart';

import '../config/app_config.dart';
import '../models/grievance_models.dart';
import 'api_client.dart';

const String kBackgroundSyncTaskName = 'samadhan.notifications.sync';
const String kBackgroundSyncUniqueName = 'samadhan_notification_sync';

const String _kSeenIdsKey = 'samadhan_seen_notification_ids';
const String _kAlertsChannelId = 'samadhan_alerts';
const String _kAlertsChannelName = 'Complaint Alerts';
const String _kUrgentChannelId = 'samadhan_urgent';
const String _kUrgentChannelName = 'Urgent Complaints';

/// Top-level entrypoint invoked by Android WorkManager even when the app is
/// minimized or completely closed.
@pragma('vm:entry-point')
void notificationBackgroundDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      await NotificationService.instance.initLocalNotifications();
      await NotificationService.instance.syncFromServer(showNew: true);
      return true;
    } catch (e) {
      debugPrint('Background notification sync failed: $e');
      return true;
    }
  });
}

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  final StreamController<List<NotificationItem>> _updatesController =
      StreamController<List<NotificationItem>>.broadcast();

  bool _localInitDone = false;
  bool _workmanagerInitDone = false;
  bool _syncing = false;
  Timer? _pollTimer;
  void Function(String? payload)? onNotificationTap;

  Stream<List<NotificationItem>> get onNotificationsUpdated =>
      _updatesController.stream;

  bool get _isMobileNative =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> initialize({void Function(String? payload)? onTap}) async {
    if (onTap != null) {
      onNotificationTap = onTap;
    }
    if (!_isMobileNative) return;
    await initLocalNotifications();
    await _initWorkmanager();
  }

  Future<void> initLocalNotifications() async {
    if (!_isMobileNative || _localInitDone) return;

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const settings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
    );

    try {
      await _plugin.initialize(
        settings: settings,
        onDidReceiveNotificationResponse: (response) {
          onNotificationTap?.call(response.payload);
        },
      );

      if (_isAndroid) {
        final androidImpl = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        await androidImpl?.createNotificationChannel(
          const AndroidNotificationChannel(
            _kAlertsChannelId,
            _kAlertsChannelName,
            description: 'New complaint assignments and status updates',
            importance: Importance.high,
            playSound: true,
            enableVibration: true,
            showBadge: true,
          ),
        );
        await androidImpl?.createNotificationChannel(
          const AndroidNotificationChannel(
            _kUrgentChannelId,
            _kUrgentChannelName,
            description: 'High-priority and urgent complaint alerts',
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
            showBadge: true,
            enableLights: true,
          ),
        );
      }

      _localInitDone = true;
    } catch (e) {
      debugPrint('Local notifications init skipped: $e');
    }
  }

  Future<void> _initWorkmanager() async {
    if (!_isAndroid || _workmanagerInitDone) return;
    try {
      await Workmanager().initialize(notificationBackgroundDispatcher);
      _workmanagerInitDone = true;
    } catch (e) {
      debugPrint('Workmanager init skipped: $e');
    }
  }

  /// Requests OS notification permission (required on Android 13+ and iOS).
  Future<bool> requestPermission() async {
    if (!_isMobileNative) return false;
    await initLocalNotifications();
    if (!_localInitDone) return false;

    if (_isAndroid) {
      final androidImpl = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final granted = await androidImpl?.requestNotificationsPermission();
      return granted ?? false;
    }

    final iosImpl = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    final granted = await iosImpl?.requestPermissions(
      alert: true,
      badge: true,
      sound: true,
    );
    return granted ?? false;
  }

  /// Schedules a periodic background worker so alerts arrive even when the app
  /// is minimized or closed.
  Future<void> registerBackgroundWorker() async {
    if (!_isAndroid) return;
    await _initWorkmanager();
    if (!_workmanagerInitDone) return;
    try {
      await Workmanager().registerPeriodicTask(
        kBackgroundSyncUniqueName,
        kBackgroundSyncTaskName,
        frequency: const Duration(minutes: 15),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
        constraints: Constraints(networkType: NetworkType.connected),
        backoffPolicy: BackoffPolicy.exponential,
        backoffPolicyDelay: const Duration(minutes: 1),
      );
    } catch (e) {
      debugPrint('Could not register background worker: $e');
    }
  }

  /// Stops polling and cancels background sync (call on sign out).
  Future<void> stopAndReset() async {
    stopPolling();
    if (_isAndroid && _workmanagerInitDone) {
      try {
        await Workmanager().cancelByUniqueName(kBackgroundSyncUniqueName);
      } catch (_) {}
    }
    try {
      await _storage.delete(key: _kSeenIdsKey);
    } catch (_) {}
  }

  void startPolling({Duration interval = const Duration(seconds: 20)}) {
    stopPolling();
    unawaited(syncFromServer(showNew: true));
    _pollTimer = Timer.periodic(interval, (_) {
      unawaited(syncFromServer(showNew: true));
    });
  }

  void stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  /// Fetches notifications from the backend and displays real OS notifications
  /// for any unread item that has not been shown before.
  Future<List<NotificationItem>> syncFromServer({bool showNew = true}) async {
    if (_syncing) return const [];
    _syncing = true;
    try {
      final token = await SecureTokenStorage().readToken();
      if (token == null || token.isEmpty) return const [];

      final response = await http
          .get(
            Uri.parse('${AppConfig.apiBaseUrl}/notifications'),
            headers: {
              'Authorization': 'Bearer $token',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return const [];
      }

      final rawList = jsonDecode(response.body) as List<dynamic>;
      final items = rawList
          .map((e) => NotificationItem.fromJson(e as Map<String, dynamic>))
          .toList();

      if (!_updatesController.isClosed) {
        _updatesController.add(items);
      }

      if (showNew && _isMobileNative) {
        await _showUnseenNotifications(items);
      }
      return items;
    } catch (e) {
      debugPrint('Notification sync error: $e');
      return const [];
    } finally {
      _syncing = false;
    }
  }

  Future<void> _showUnseenNotifications(List<NotificationItem> items) async {
    await initLocalNotifications();
    final seenIds = await _readSeenIds();
    final isFirstRun = seenIds.isEmpty;

    final updatedSeen = <String>{...seenIds};
    var shownCount = 0;

    // Show newest unread items first (capped on first run to avoid spamming).
    for (final item in items) {
      if (item.isRead) {
        updatedSeen.add(item.id);
        continue;
      }
      if (updatedSeen.contains(item.id)) continue;

      final shouldShow = !isFirstRun || shownCount < 3;
      if (shouldShow) {
        await showComplaintNotification(
          id: item.id.hashCode & 0x7FFFFFFF,
          message: item.message,
          grievanceId: item.grievanceId,
        );
        shownCount++;
      }
      updatedSeen.add(item.id);
    }

    if (updatedSeen.length != seenIds.length) {
      await _writeSeenIds(updatedSeen);
    }
  }

  Future<void> showComplaintNotification({
    required int id,
    required String message,
    String? grievanceId,
    String? titleOverride,
  }) async {
    if (!_isMobileNative) return;
    await initLocalNotifications();

    final upper = message.toUpperCase();
    final isUrgent =
        upper.contains('URGENT') ||
        upper.contains('CRITICAL') ||
        upper.contains('[HIGH]');

    final title =
        titleOverride ??
        (isUrgent
            ? 'Urgent Complaint Assigned'
            : (upper.contains('ASSIGNED')
                  ? 'New Complaint Assigned'
                  : 'JanSparsh Update'));

    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        isUrgent ? _kUrgentChannelId : _kAlertsChannelId,
        isUrgent ? _kUrgentChannelName : _kAlertsChannelName,
        channelDescription: isUrgent
            ? 'High-priority and urgent complaint alerts'
            : 'New complaint assignments and status updates',
        importance: isUrgent ? Importance.max : Importance.high,
        priority: isUrgent ? Priority.max : Priority.high,
        playSound: true,
        enableVibration: true,
        ticker: title,
        styleInformation: BigTextStyleInformation(
          message,
          contentTitle: title,
          summaryText: 'JanSparsh',
        ),
        icon: '@mipmap/ic_launcher',
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    await _plugin.show(
      id: id,
      title: title,
      body: message,
      notificationDetails: details,
      payload: grievanceId,
    );
  }

  /// Fires a realistic sample notification immediately so the user can verify
  /// sound, vibration, and heads-up banner on their device.
  Future<void> showTestNotification() async {
    await requestPermission();
    await showComplaintNotification(
      id: DateTime.now().millisecondsSinceEpoch & 0x7FFFFFFF,
      titleOverride: 'New Complaint Assigned',
      message:
          'New complaint SS-DEMO-1024 auto-assigned to you. Please review and start action in SamadhanSetu.',
    );
  }

  Future<Set<String>> _readSeenIds() async {
    try {
      final raw = await _storage.read(key: _kSeenIdsKey);
      if (raw == null || raw.isEmpty) return {};
      final list = jsonDecode(raw) as List<dynamic>;
      return list.map((e) => e.toString()).toSet();
    } catch (_) {
      return {};
    }
  }

  Future<void> _writeSeenIds(Set<String> ids) async {
    try {
      final trimmed = ids.length > 150
          ? ids.toList().sublist(ids.length - 150)
          : ids.toList();
      await _storage.write(key: _kSeenIdsKey, value: jsonEncode(trimmed));
    } catch (_) {}
  }
}
