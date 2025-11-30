import 'package:cloud_firestore/cloud_firestore.dart';

class Chat {
  final String id;
  final List<String> participants;
  final String lastMessage;
  final Timestamp? lastMessageTime;
  final Map<String, dynamic> participantsData;

  Chat({
    required this.id,
    required this.participants,
    required this.lastMessage,
    this.lastMessageTime,
    required this.participantsData,
  });

  factory Chat.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map;
    return Chat(
      id: doc.id,
      participants: List<String>.from(data['participants'] ?? []),
      lastMessage: data['lastMessage'] ?? '',
      lastMessageTime: data['lastMessageTime'],
      participantsData: Map<String, dynamic>.from(data['participantsData'] ?? {}),
    );
  }
}