import 'package:cloud_firestore/cloud_firestore.dart';

class FriendRequest {
  final String id;
  final String fromUserId;
  final String fromUserName;
  final String toUserId;
  final String status; // 'pending', 'accepted', 'rejected'
  final Timestamp? createdAt;

  FriendRequest({
    required this.id,
    required this.fromUserId,
    required this.fromUserName,
    required this.toUserId,
    required this.status,
    this.createdAt,
  });

  factory FriendRequest.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map;
    return FriendRequest(
      id: doc.id,
      fromUserId: data['fromUserId'] ?? '',
      fromUserName: data['fromUserName'] ?? 'Usuario',
      toUserId: data['toUserId'] ?? '',
      status: data['status'] ?? 'pending',
      createdAt: data['createdAt'],
    );
  }
}