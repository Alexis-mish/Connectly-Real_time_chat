import 'package:cloud_firestore/cloud_firestore.dart';

class Message {
  final String id;
  final String text;
  final String userId;
  final String userName;
  final String? userEmail;
  final String? emotion; // ← ESTE CAMPO ES NUEVO
  final Timestamp? timestamp;

  Message({
    required this.id,
    required this.text,
    required this.userId,
    required this.userName,
    this.userEmail,
    this.emotion, // ← AGREGAR AQUÍ
    this.timestamp,
  });

  factory Message.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map;
    return Message(
      id: doc.id,
      text: data['text'] ?? '',
      userId: data['userId'] ?? '',
      userName: data['userName'] ?? 'Usuario',
      userEmail: data['userEmail'],
      emotion: data['emotion'], // ← AGREGAR AQUÍ
      timestamp: data['timestamp'],
    );
  }
}