import 'dart:convert';
import 'dart:io' show Platform;

import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:learnpoint_mobile/core/config/api_config.dart';
import 'package:learnpoint_mobile/core/services/storage_service.dart';
import 'package:learnpoint_mobile/core/utils/notification_navigator.dart';

/// Top-level background handler wajib untuk FCM saat aplikasi di background / terminated.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (e) {
    debugPrint('FCM background init warning: $e');
  }
}

/// Layanan Push Notification (FCM + Local Notification) untuk Android & iOS.
class PushNotificationService {
  PushNotificationService._();

  static final PushNotificationService instance = PushNotificationService._();

  static const AndroidNotificationChannel _defaultChannel =
      AndroidNotificationChannel(
    'learnpoint_default',
    'Notifikasi LearnPoint',
    description: 'Pemberitahuan materi, tugas, kuis, ujian, dan pengingat.',
    importance: Importance.high,
    playSound: true,
  );

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool _firebaseReady = false;
  Map<String, dynamic>? _pendingPayload;

  /// Callback opsional saat notifikasi masuk di foreground (mis. refresh badge lonceng).
  VoidCallback? onForegroundNotification;

  bool get isReady => _firebaseReady;

  /// Inisialisasi Firebase, izin notifikasi, local notifications channel, dan listener FCM.
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    if (kIsWeb || !(Platform.isAndroid || Platform.isIOS)) {
      return;
    }

    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      _firebaseReady = true;
    } catch (e) {
      debugPrint('Firebase belum terkonfigurasi sepenuhnya: $e');
      _firebaseReady = false;
      return;
    }

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    await _initializeLocalNotifications();
    await _requestPermissions();
    _setupMessageListeners();

    // Tangkap notifikasi yang membuka aplikasi dari kondisi terminated.
    try {
      final initialMessage =
          await FirebaseMessaging.instance.getInitialMessage();
      if (initialMessage != null && initialMessage.data.isNotEmpty) {
        _pendingPayload = Map<String, dynamic>.from(initialMessage.data);
      }
    } catch (e) {
      debugPrint('Gagal membaca initial FCM message: $e');
    }
  }

  Future<void> _initializeLocalNotifications() async {
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    await _localNotifications.initialize(
      settings: const InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
      ),
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        final rawPayload = response.payload;
        if (rawPayload == null || rawPayload.isEmpty) return;
        try {
          final decoded = jsonDecode(rawPayload);
          if (decoded is Map<String, dynamic>) {
            _handleNotificationTap(decoded);
          }
        } catch (e) {
          debugPrint('Gagal mem-parse payload local notification: $e');
        }
      },
    );

    if (Platform.isAndroid) {
      final androidPlugin =
          _localNotifications.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.createNotificationChannel(_defaultChannel);
    }
  }

  Future<void> _requestPermissions() async {
    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );

    // Tampilkan banner & suara saat aplikasi foreground di iOS.
    if (Platform.isIOS) {
      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );
    }
  }

  void _setupMessageListeners() {
    // 1. Notifikasi masuk saat aplikasi sedang dibuka (Foreground).
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      onForegroundNotification?.call();

      final notification = message.notification;
      if (notification != null && Platform.isAndroid) {
        _showLocalBanner(
          title: notification.title ?? 'LearnPoint',
          body: notification.body ?? '',
          data: message.data,
        );
      }
    });

    // 2. Pengguna mengetuk notifikasi saat aplikasi di Background.
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      onForegroundNotification?.call();
      if (message.data.isNotEmpty) {
        _handleNotificationTap(Map<String, dynamic>.from(message.data));
      }
    });

    // 3. Sinkronkan otomatis jika FCM meregenerasi token perangkat.
    FirebaseMessaging.instance.onTokenRefresh.listen((String newToken) async {
      await _sendTokenToBackend(newToken);
    });
  }

  Future<void> _showLocalBanner({
    required String title,
    required String body,
    required Map<String, dynamic> data,
  }) async {
    final notificationId =
        DateTime.now().millisecondsSinceEpoch.remainder(100000);

    await _localNotifications.show(
      id: notificationId,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _defaultChannel.id,
          _defaultChannel.name,
          channelDescription: _defaultChannel.description,
          importance: Importance.high,
          priority: Priority.high,
          playSound: true,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: jsonEncode(data),
    );
  }

  Future<void> _handleNotificationTap(Map<String, dynamic> payload) async {
    final token = await StorageService.getToken();
    if (token == null || token.isEmpty) {
      _pendingPayload = payload;
      return;
    }

    await NotificationNavigator.openFromPayload(payload);
  }

  /// Jalankan navigasi tertunda (mis. aplikasi dibuka dari tap notifikasi saat terminated).
  Future<void> consumePendingNavigation() async {
    final payload = _pendingPayload;
    if (payload == null) return;
    _pendingPayload = null;
    await NotificationNavigator.openFromPayload(payload);
  }

  /// Ambil FCM token perangkat saat ini (aman mengembalikan null jika belum siap).
  Future<String?> getCurrentToken() async {
    if (!_firebaseReady) return null;
    try {
      return await FirebaseMessaging.instance.getToken();
    } catch (e) {
      debugPrint('Gagal mengambil FCM token: $e');
      return null;
    }
  }

  String get currentPlatform {
    if (kIsWeb) return 'web';
    if (Platform.isIOS) return 'ios';
    return 'android';
  }

  /// Daftarkan FCM token perangkat ke endpoint Laravel `/api/device-tokens`.
  Future<void> registerDeviceToken({String? deviceName}) async {
    if (!_firebaseReady) return;

    final authToken = await StorageService.getToken();
    if (authToken == null || authToken.isEmpty) return;

    final fcmToken = await getCurrentToken();
    if (fcmToken == null || fcmToken.isEmpty) return;

    await _sendTokenToBackend(fcmToken, deviceName: deviceName);
  }

  Future<void> _sendTokenToBackend(
    String fcmToken, {
    String? deviceName,
  }) async {
    final authToken = await StorageService.getToken();
    if (authToken == null || authToken.isEmpty) return;

    try {
      await ApiConfig.dio.post(
        '/device-tokens',
        data: {
          'fcm_token': fcmToken,
          'platform': currentPlatform,
          'device_name': deviceName ??
              (Platform.isIOS ? 'LearnPoint iOS' : 'LearnPoint Android'),
        },
        options: Options(
          sendTimeout: const Duration(seconds: 8),
          receiveTimeout: const Duration(seconds: 8),
        ),
      );
    } catch (e) {
      debugPrint('Gagal mendaftarkan FCM token ke backend: $e');
    }
  }

  /// Hapus FCM token dari backend saat user logout.
  Future<void> unregisterDeviceToken() async {
    if (!_firebaseReady) return;

    final authToken = await StorageService.getToken();
    if (authToken == null || authToken.isEmpty) return;

    try {
      final fcmToken = await getCurrentToken();
      await ApiConfig.dio.delete(
        '/device-tokens',
        data: fcmToken != null ? {'fcm_token': fcmToken} : null,
        options: Options(
          sendTimeout: const Duration(seconds: 5),
          receiveTimeout: const Duration(seconds: 5),
        ),
      );
    } catch (e) {
      debugPrint('Gagal menghapus FCM token dari backend: $e');
    }
  }
}
