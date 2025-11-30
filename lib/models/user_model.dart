import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String name;
  final String email;
  final bool isOnline;
  final Timestamp? lastSeen;
  final List<String> friends;

  UserModel({
    required this.uid,
    required this.name,
    required this.email,
    this.isOnline = false,
    this.lastSeen,
    this.friends = const [],
  });

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map;
    return UserModel(
      uid: doc.id,
      name: data['name'] ?? 'Usuario',
      email: data['email'] ?? '',
      isOnline: data['isOnline'] ?? false,
      lastSeen: data['lastSeen'],
      friends: List<String>.from(data['friends'] ?? []),
    );
  }
}