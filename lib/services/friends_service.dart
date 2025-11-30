import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FriendsService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Enviar solicitud de amistad
  Future<void> sendFriendRequest(String toUserId, String toUserName) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return;

    final currentUserDoc = await _firestore.collection('users').doc(currentUser.uid).get();
    final currentUserName = currentUserDoc.data()?['name'] ?? 'Usuario';

    // Verificar si ya existe una solicitud
    final existingRequest = await _firestore
        .collection('friendRequests')
        .where('fromUserId', isEqualTo: currentUser.uid)
        .where('toUserId', isEqualTo: toUserId)
        .where('status', isEqualTo: 'pending')
        .get();

    if (existingRequest.docs.isEmpty) {
      await _firestore.collection('friendRequests').add({
        'fromUserId': currentUser.uid,
        'fromUserName': currentUserName,
        'toUserId': toUserId,
        'toUserName': toUserName,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  // Aceptar solicitud de amistad
  Future<void> acceptFriendRequest(String requestId, String fromUserId) async {
    final currentUserId = _auth.currentUser!.uid;

    // Actualizar solicitud
    await _firestore.collection('friendRequests').doc(requestId).update({
      'status': 'accepted',
    });

    // Agregar a la lista de amigos de ambos usuarios
    await _firestore.collection('users').doc(currentUserId).update({
      'friends': FieldValue.arrayUnion([fromUserId]),
    });

    await _firestore.collection('users').doc(fromUserId).update({
      'friends': FieldValue.arrayUnion([currentUserId]),
    });
  }

  // Rechazar solicitud
  Future<void> rejectFriendRequest(String requestId) async {
    await _firestore.collection('friendRequests').doc(requestId).update({
      'status': 'rejected',
    });
  }

  // Obtener solicitudes pendientes
  Stream<QuerySnapshot> getPendingRequests() {
    final userId = _auth.currentUser!.uid;
    return _firestore
        .collection('friendRequests')
        .where('toUserId', isEqualTo: userId)
        .where('status', isEqualTo: 'pending')
        .snapshots();
  }

  // Verificar si son amigos
  Future<bool> areFriends(String userId) async {
    final currentUserId = _auth.currentUser!.uid;
    final userDoc = await _firestore.collection('users').doc(currentUserId).get();
    final friends = List<String>.from(userDoc.data()?['friends'] ?? []);
    return friends.contains(userId);
  }

  // Verificar si ya envió solicitud
  Future<bool> hasPendingRequest(String toUserId) async {
    final currentUserId = _auth.currentUser!.uid;
    final request = await _firestore
        .collection('friendRequests')
        .where('fromUserId', isEqualTo: currentUserId)
        .where('toUserId', isEqualTo: toUserId)
        .where('status', isEqualTo: 'pending')
        .get();
    return request.docs.isNotEmpty;
  }

  // Eliminar amigo
  Future<void> removeFriend(String friendId) async {
    final currentUserId = _auth.currentUser!.uid;

    await _firestore.collection('users').doc(currentUserId).update({
      'friends': FieldValue.arrayRemove([friendId]),
    });

    await _firestore.collection('users').doc(friendId).update({
      'friends': FieldValue.arrayRemove([currentUserId]),
    });
  }
}