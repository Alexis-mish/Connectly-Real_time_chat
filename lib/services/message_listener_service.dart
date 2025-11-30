import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'notification_service.dart';
import 'dart:async';

class MessageListenerService {
  static final MessageListenerService _instance = MessageListenerService._internal();
  factory MessageListenerService() => _instance;
  MessageListenerService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final NotificationService _notificationService = NotificationService();
  
  final Map<String, StreamSubscription> _subscriptions = {};
  bool _isListening = false;

  void startListening() async {
    if (_isListening) return;
    
    final currentUserId = _auth.currentUser?.uid;
    if (currentUserId == null) return;

    _isListening = true;
    print('🔔 Iniciando listener de notificaciones...');

    // Escuchar cambios en todos los chats
    final chatsStream = _firestore
        .collection('chats')
        .where('participants', arrayContains: currentUserId)
        .snapshots();

    chatsStream.listen((chatsSnapshot) {
      for (var chatDoc in chatsSnapshot.docs) {
        final chatId = chatDoc.id;
        
        // Evitar duplicar listeners
        if (_subscriptions.containsKey(chatId)) continue;

        final chatData = chatDoc.data();
        final participants = List<String>.from(chatData['participants'] ?? []);
        final otherUserId = participants.firstWhere((id) => id != currentUserId, orElse: () => '');
        
        if (otherUserId.isEmpty) continue;

        final participantsData = chatData['participantsData'] as Map<String, dynamic>;
        final otherUserName = participantsData[otherUserId]?['name'] ?? 'Usuario';

        // Crear listener para cada chat
        final messagesSubscription = _firestore
            .collection('chats')
            .doc(chatId)
            .collection('messages')
            .orderBy('timestamp', descending: true)
            .limit(1)
            .snapshots()
            .listen((snapshot) {
          if (snapshot.docs.isEmpty) return;
          if (snapshot.metadata.isFromCache) return; // Ignorar cache

          final latestMessage = snapshot.docs.first;
          final messageData = latestMessage.data();
          final senderId = messageData['userId'] ?? '';
          final messageText = messageData['text'] ?? '';
          final isRead = messageData['read'] ?? false;

          // Solo notificar si es de otra persona y no ha sido leído
          if (senderId != currentUserId && !isRead) {
            print('📨 Nuevo mensaje de $otherUserName: $messageText');
            
            _notificationService.showMessageNotification(
              senderName: otherUserName,
              message: messageText,
              chatId: chatId,
              senderId: senderId,
            );
          }
        });

        _subscriptions[chatId] = messagesSubscription;
      }
    });
  }

  void stopListening() {
    print('🔕 Deteniendo listener de notificaciones...');
    for (var subscription in _subscriptions.values) {
      subscription.cancel();
    }
    _subscriptions.clear();
    _isListening = false;
  }
}