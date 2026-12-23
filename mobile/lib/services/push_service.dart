import 'dart:async';
import 'dart:convert';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const String _androidChannelId = 'mitracircle_default';
const String _androidChannelName = 'MitraCircle Alerts';
const String _androidChannelDesc =
    'New messages, connection requests, and accepted connections';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {
    // Already initialized or unsupported platform.
  }
}

class PushService {
  PushService._();
  static final PushService instance = PushService._();

  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  bool _firebaseReady = false;
  String? _currentToken;
  StreamSubscription<String>? _tokenSub;
  StreamSubscription<RemoteMessage>? _msgSub;
  StreamSubscription<RemoteMessage>? _openSub;
  void Function(Map<String, dynamic> data)? _onTap;

  bool get _isSupportedMobile =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  String get _platformName =>
      defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';

  Future<void> init({
    void Function(Map<String, dynamic> data)? onNotificationTap,
  }) async {
    _onTap = onNotificationTap;
    if (_initialized || !_isSupportedMobile) return;
    _initialized = true;

    try {
      await Firebase.initializeApp();
      _firebaseReady = true;
    } catch (e) {
      debugPrint('Firebase init skipped/failed: $e');
      return;
    }

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings();
    await _local.initialize(
      settings: const InitializationSettings(
        android: androidInit,
        iOS: iosInit,
      ),
      onDidReceiveNotificationResponse: (resp) {
        if (resp.payload == null || resp.payload!.isEmpty) return;
        try {
          final map = Map<String, dynamic>.from(
            jsonDecode(resp.payload!) as Map,
          );
          _onTap?.call(map);
        } catch (_) {}
      },
    );

    final androidPlugin =
        _local.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        _androidChannelId,
        _androidChannelName,
        description: _androidChannelDesc,
        importance: Importance.high,
      ),
    );

    _msgSub = FirebaseMessaging.onMessage.listen(_showForegroundBanner);
    _openSub = FirebaseMessaging.onMessageOpenedApp.listen((msg) {
      if (msg.data.isNotEmpty) {
        _onTap?.call(Map<String, dynamic>.from(msg.data));
      }
    });

    final initial = await FirebaseMessaging.instance.getInitialMessage();
    if (initial != null && initial.data.isNotEmpty) {
      _onTap?.call(Map<String, dynamic>.from(initial.data));
    }
  }

  Future<void> _showForegroundBanner(RemoteMessage msg) async {
    final title = msg.notification?.title ?? msg.data['title']?.toString();
    final body = msg.notification?.body ?? msg.data['body']?.toString();
    if (title == null || body == null) return;

    await _local.show(
      id: msg.hashCode,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _androidChannelId,
          _androidChannelName,
          channelDescription: _androidChannelDesc,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      payload: jsonEncode(msg.data),
    );
  }

  Future<void> syncTokenForCurrentUser() async {
    if (!_firebaseReady || !_isSupportedMobile) return;
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    try {
      await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        await _saveToken(user.id, token);
      }

      await _tokenSub?.cancel();
      _tokenSub = FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
        final current = Supabase.instance.client.auth.currentUser;
        if (current != null && newToken.isNotEmpty) {
          _saveToken(current.id, newToken);
        }
      });
    } catch (e) {
      debugPrint('Push token sync failed: $e');
    }
  }

  Future<void> _saveToken(String userId, String token) async {
    _currentToken = token;
    try {
      await Supabase.instance.client.from('device_tokens').upsert(
        {
          'user_id': userId,
          'token': token,
          'platform': _platformName,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        },
        onConflict: 'token',
      );
    } catch (e) {
      debugPrint('Saving device token failed: $e');
    }
  }

  Future<void> unregisterCurrentToken() async {
    await _tokenSub?.cancel();
    _tokenSub = null;
    final token = _currentToken;
    _currentToken = null;
    if (token == null || token.isEmpty) return;

    try {
      await Supabase.instance.client
          .from('device_tokens')
          .delete()
          .eq('token', token);
    } catch (e) {
      debugPrint('Removing device token failed: $e');
    }
  }

  Future<void> dispose() async {
    await _tokenSub?.cancel();
    await _msgSub?.cancel();
    await _openSub?.cancel();
  }
}
