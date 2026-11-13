import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;

import '../../firebase_options.dart';
import '../network/api_config.dart';
import '../network/session_store.dart';

/// Invoked by Firebase when an FCM data message arrives in the background.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  if (kDebugMode) {
    debugPrint('CareNest FCM background message received: ${message.messageId}');
  }
}

class PushNotificationService {
  PushNotificationService._();

  static final instance = PushNotificationService._();

  static const _channel = AndroidNotificationChannel(
    'care_task_reminders',
    'Nhac nho cong viec cham soc',
    description: 'Thong bao nhac nho cac cong viec cham soc can thuc hien.',
    importance: Importance.high,
  );

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  GlobalKey<NavigatorState>? _navigatorKey;
  bool _initialized = false;
  String? _registrationId;

  static bool get isSupportedPlatform =>
      kIsWeb || defaultTargetPlatform == TargetPlatform.android;

  Future<void> initialize(GlobalKey<NavigatorState> navigatorKey) async {
    if (!isSupportedPlatform || _initialized) return;
    _initialized = true;
    _navigatorKey = navigatorKey;

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    await _localNotifications.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (response) {
        _openNotificationDestination(response.payload);
      },
    );

    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidPlugin?.createNotificationChannel(_channel);

    await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    FirebaseMessaging.onMessage.listen(_showForegroundNotification);
    FirebaseMessaging.onMessageOpenedApp.listen(_openRemoteMessage);

    final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) _openRemoteMessage(initialMessage);

    FirebaseMessaging.instance.onRegistered.listen((registrationId) {
      _registrationId = registrationId;
      unawaited(SessionStore.savePushRegistrationId(registrationId));
      if (kDebugMode) {
        debugPrint('CareNest FCM registration ID received.');
      }
      unawaited(_registerDevice(registrationId));
    });
    FirebaseMessaging.instance.onUnregistered.listen((registrationId) {
      if (_registrationId == registrationId) _registrationId = null;
      unawaited(SessionStore.clearPushRegistrationId());
    });
    await FirebaseMessaging.instance.register();
    if (kDebugMode) {
      debugPrint('CareNest FCM registration requested.');
    }
  }

  /// Registers the device token for the authenticated CareNest account.
  /// The token is deliberately associated with one account only on the API.
  Future<void> registerCurrentDevice() async {
    if (!isSupportedPlatform || !_initialized) return;

    try {
      final registrationId =
          _registrationId ?? await SessionStore.readPushRegistrationId();
      if (registrationId != null && registrationId.isNotEmpty) {
        await _registerDevice(registrationId);
      }
      await FirebaseMessaging.instance.register();
    } catch (error) {
      if (kDebugMode) {
        debugPrint('Unable to register CareNest FCM device: $error');
      }
    }
  }

  /// Stops delivery to the current account before its local session is removed.
  Future<void> unregisterCurrentDevice() async {
    if (!isSupportedPlatform || !_initialized) return;

    try {
      final registrationId =
          _registrationId ?? await SessionStore.readPushRegistrationId();
      if (registrationId != null && registrationId.isNotEmpty) {
        await _sendDeviceRequest('DELETE', registrationId);
      }
    } catch (error) {
      if (kDebugMode) {
        debugPrint('Unable to unregister CareNest FCM device: $error');
      }
    } finally {
      // A new registration ID will be registered after the next login.
      try {
        await FirebaseMessaging.instance.unregister();
      } catch (error) {
        if (kDebugMode) {
          debugPrint('Unable to clear CareNest FCM token: $error');
        }
      }
    }
  }

  Future<void> _registerDevice(String registrationId) async {
    try {
      await _sendDeviceRequest('POST', registrationId);
    } catch (error) {
      if (kDebugMode) {
        debugPrint('Unable to register CareNest FCM device: $error');
      }
    }
  }

  Future<void> _sendDeviceRequest(String method, String token) async {
    final session = await SessionStore.read();
    final accessToken = session?['accessToken']?.toString();
    if (accessToken == null || accessToken.isEmpty) {
      if (kDebugMode) {
        debugPrint('CareNest push-device registration deferred until login.');
      }
      return;
    }

    final request =
        http.Request(method, Uri.parse('${ApiConfig.baseUrl}/push-devices'))
          ..headers['Authorization'] = 'Bearer $accessToken'
          ..headers['Content-Type'] = 'application/json'
          ..body = jsonEncode({
            'token': token,
            if (method == 'POST') 'platform': kIsWeb ? 'web' : 'android',
          });
    final response = await request.send().timeout(const Duration(seconds: 10));
    await response.stream.drain();
    if (response.statusCode < 200 || response.statusCode >= 300) {
      if (kDebugMode) {
        debugPrint(
          'CareNest FCM device request failed: ${response.statusCode}',
        );
      }
    } else if (kDebugMode) {
      debugPrint('CareNest FCM device registration saved by API.');
    }
  }

  Future<void> _showForegroundNotification(RemoteMessage message) async {
    if (kDebugMode) {
      debugPrint('CareNest FCM foreground message received: ${message.messageId}');
    }
    final title =
        message.notification?.title ?? message.data['title']?.toString();
    final body = message.notification?.body ?? message.data['body']?.toString();
    if (title == null && body == null) return;

    await _localNotifications.show(
      id: message.messageId?.hashCode ?? DateTime.now().millisecondsSinceEpoch,
      title: title ?? 'CareNest',
      body: body ?? '',
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          icon: '@mipmap/ic_launcher',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      payload: jsonEncode(message.data),
    );
  }

  void _openRemoteMessage(RemoteMessage message) =>
      _openNotificationDestination(jsonEncode(message.data));

  void _openNotificationDestination(String? payload) {
    String route = '/notifications';
    if (payload != null && payload.isNotEmpty) {
      try {
        final data = jsonDecode(payload);
        if (data is Map) {
          final type = data['type']?.toString();
          final occurrenceId = data['occurrenceId']?.toString();
          if (type == 'care_task_reminder' &&
              occurrenceId != null &&
              occurrenceId.isNotEmpty) {
            route =
                '/care-tasks?occurrenceId=${Uri.encodeComponent(occurrenceId)}';
          } else if (data['route'] is String) {
            final candidate = data['route'] as String;
            if (candidate.startsWith('/')) route = candidate;
          }
        }
      } on FormatException {
        // A malformed payload should still lead users to the notifications page.
      }
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _navigatorKey?.currentState?.pushNamed(route);
    });
  }
}
