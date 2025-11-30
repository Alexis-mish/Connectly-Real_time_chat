import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_auth/firebase_auth.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();
  bool _isInitialized = false;

  Future<void> initialize() async {
    if (_isInitialized) return;

    print('🔔 Inicializando servicio de notificaciones...');

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    final initialized = await _notifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (details) {
        print('🔔 Notificación tocada: ${details.payload}');
      },
    );

    if (initialized == true) {
      print('✅ Notificaciones inicializadas correctamente');
      
      // Solicitar permisos en Android 13+
      await _requestPermissions();
      
      _isInitialized = true;
    } else {
      print('❌ Error al inicializar notificaciones');
    }
  }

  Future<void> _requestPermissions() async {
    final androidPlugin = _notifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    
    if (androidPlugin != null) {
      final granted = await androidPlugin.requestNotificationsPermission();
      print(granted == true 
        ? '✅ Permisos de notificaciones concedidos' 
        : '❌ Permisos de notificaciones denegados');
    }
  }

  Future<void> showMessageNotification({
    required String senderName,
    required String message,
    required String chatId,
    required String senderId,
  }) async {
    // No mostrar notificación si es el mismo usuario
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    if (currentUserId == senderId) {
      print('⏭️ No mostrar notificación propia');
      return;
    }

    await initialize();

    print('📨 Mostrando notificación de $senderName: $message');

    const androidDetails = AndroidNotificationDetails(
      'messages_channel',
      'Mensajes',
      channelDescription: 'Notificaciones de mensajes nuevos',
      importance: Importance.high,
      priority: Priority.high,
      showWhen: true,
      icon: '@mipmap/ic_launcher',
      playSound: true,
      enableVibration: true,
      channelShowBadge: true,
    );

    const notificationDetails = NotificationDetails(android: androidDetails);

    // Usar el chatId como ID único
    final notificationId = chatId.hashCode.abs();

    try {
      await _notifications.show(
        notificationId,
        senderName,
        message.length > 100 ? '${message.substring(0, 100)}...' : message,
        notificationDetails,
        payload: chatId,
      );
      print('✅ Notificación mostrada correctamente');
    } catch (e) {
      print('❌ Error mostrando notificación: $e');
    }
  }

  Future<void> cancelNotification(int id) async {
    await _notifications.cancel(id);
  }

  Future<void> cancelAllNotifications() async {
    await _notifications.cancelAll();
  }
}