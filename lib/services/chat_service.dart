import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'emotion_service.dart';

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Usuarios
  Stream<QuerySnapshot> getUsers() {
    return _firestore.collection('users').snapshots();
  }

  Future<void> updateUserStatus(bool isOnline) async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _firestore.collection('users').doc(user.uid).update({
      'isOnline': isOnline,
      'lastSeen': FieldValue.serverTimestamp(),
    });
  }

  // Chats Privados
  Future<String> getOrCreateChat(String otherUserId) async {
    final currentUserId = _auth.currentUser!.uid;
    
    // IDs ordenados para consistencia
    final participants = [currentUserId, otherUserId]..sort();
    final chatId = participants.join('_');

    final chatDoc = await _firestore.collection('chats').doc(chatId).get();

    if (!chatDoc.exists) {
      // Obtener datos de ambos usuarios
      final currentUserDoc = await _firestore.collection('users').doc(currentUserId).get();
      final otherUserDoc = await _firestore.collection('users').doc(otherUserId).get();

      await _firestore.collection('chats').doc(chatId).set({
        'participants': participants,
        'participantsData': {
          currentUserId: {
            'name': currentUserDoc.data()?['name'] ?? 'Usuario',
            'email': currentUserDoc.data()?['email'] ?? '',
          },
          otherUserId: {
            'name': otherUserDoc.data()?['name'] ?? 'Usuario',
            'email': otherUserDoc.data()?['email'] ?? '',
          },
        },
        'lastMessage': '',
        'lastMessageTime': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    return chatId;
  }

  Stream<QuerySnapshot> getPrivateMessages(String chatId) {
    return _firestore
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .limit(100)
        .snapshots();
  }

  Future<void> sendPrivateMessage(String chatId, String text) async {
    final user = _auth.currentUser;
    if (user == null) return;

    final userData = await _firestore.collection('users').doc(user.uid).get();
    final userName = userData.data()?['name'] ?? 'Usuario';
    
    // Detectar emoción del mensaje
    final emotion = EmotionService.detectEmotion(text);

    // Agregar mensaje
    await _firestore
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .add({
      'text': text,
      'userId': user.uid,
      'userName': userName,
      'emotion': emotion,
      'read': false, // ← NUEVO: marcar como no leído
      'timestamp': FieldValue.serverTimestamp(),
    });

    // Actualizar último mensaje del chat
    await _firestore.collection('chats').doc(chatId).update({
      'lastMessage': text,
      'lastMessageTime': FieldValue.serverTimestamp(),
    });
  }

  Stream<QuerySnapshot> getUserChats() {
    final userId = _auth.currentUser!.uid;
    return _firestore
        .collection('chats')
        .where('participants', arrayContains: userId)
        .orderBy('lastMessageTime', descending: true)
        .snapshots();
  }

  // Indicador "escribiendo..."
  Future<void> setTypingStatus(String chatId, bool isTyping) async {
    final userId = _auth.currentUser!.uid;
    await _firestore.collection('chats').doc(chatId).update({
      'typing_$userId': isTyping,
    });
  }

  Stream<DocumentSnapshot> getTypingStatus(String chatId) {
    return _firestore.collection('chats').doc(chatId).snapshots();
  }
}