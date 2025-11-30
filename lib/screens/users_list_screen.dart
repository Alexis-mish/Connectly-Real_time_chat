import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/chat_service.dart';
import '../services/auth_service.dart';
import '../services/friends_service.dart';
import '../models/user_model.dart';
import '../models/friend_request.dart';
import 'private_chat_screen.dart';

class UsersListScreen extends StatefulWidget {
  const UsersListScreen({super.key});

  @override
  _UsersListScreenState createState() => _UsersListScreenState();
}

class _UsersListScreenState extends State<UsersListScreen> with SingleTickerProviderStateMixin {
  final ChatService _chatService = ChatService();
  final AuthService _authService = AuthService();
  final FriendsService _friendsService = FriendsService();
  
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TabBar(
          controller: _tabController,
          labelColor: Colors.blue,
          unselectedLabelColor: Colors.grey,
          tabs: [
            Tab(text: 'Todos'),
            Tab(text: 'Amigos'),
            Tab(
              child: StreamBuilder<QuerySnapshot>(
                stream: _friendsService.getPendingRequests(),
                builder: (context, snapshot) {
                  final count = snapshot.hasData ? snapshot.data!.docs.length : 0;
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Solicitudes'),
                      if (count > 0)
                        Container(
                          margin: EdgeInsets.only(left: 4),
                          padding: EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '$count',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildAllUsersTab(),
              _buildFriendsTab(),
              _buildRequestsTab(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAllUsersTab() {
    final currentUserId = _authService.currentUser!.uid;

    return StreamBuilder<QuerySnapshot>(
      stream: _chatService.getUsers(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(child: Text('No hay usuarios'));
        }

        final users = snapshot.data!.docs
            .map((doc) => UserModel.fromFirestore(doc))
            .where((user) => user.uid != currentUserId)
            .toList();

        return ListView.builder(
          itemCount: users.length,
          itemBuilder: (context, index) {
            final user = users[index];

            return FutureBuilder<bool>(
              future: _friendsService.areFriends(user.uid),
              builder: (context, friendSnapshot) {
                final isFriend = friendSnapshot.data ?? false;

                return FutureBuilder<bool>(
                  future: _friendsService.hasPendingRequest(user.uid),
                  builder: (context, requestSnapshot) {
                    final hasPendingRequest = requestSnapshot.data ?? false;

                    return ListTile(
                      leading: Stack(
                        children: [
                          CircleAvatar(
                            backgroundColor: Colors.blue,
                            child: Text(
                              user.name[0].toUpperCase(),
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                          if (user.isOnline)
                            Positioned(
                              right: 0,
                              bottom: 0,
                              child: Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  color: Colors.green,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 2),
                                ),
                              ),
                            ),
                        ],
                      ),
                      title: Row(
                        children: [
                          Text(user.name),
                          if (isFriend)
                            Padding(
                              padding: EdgeInsets.only(left: 8),
                              child: Icon(
                                Icons.check_circle,
                                size: 16,
                                color: Colors.green,
                              ),
                            ),
                        ],
                      ),
                      subtitle: Text(
                        user.isOnline ? 'En línea' : 'Desconectado',
                        style: TextStyle(
                          color: user.isOnline ? Colors.green : Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                      trailing: isFriend
                          ? IconButton(
                              icon: Icon(Icons.chat, color: Colors.blue),
                              onPressed: () async {
                                final chatId = await _chatService.getOrCreateChat(user.uid);
                                if (mounted) {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => PrivateChatScreen(
                                        chatId: chatId,
                                        otherUserName: user.name,
                                        otherUserId: user.uid,
                                      ),
                                    ),
                                  );
                                }
                              },
                            )
                          : hasPendingRequest
                              ? Chip(
                                  label: Text('Pendiente', style: TextStyle(fontSize: 12)),
                                  backgroundColor: Colors.orange.shade100,
                                )
                              : TextButton(
                                  onPressed: () async {
                                    await _friendsService.sendFriendRequest(
                                      user.uid,
                                      user.name,
                                    );
                                    if (mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text('Solicitud enviada a ${user.name}')),
                                      );
                                    }
                                  },
                                  child: Text('Agregar'),
                                ),
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildFriendsTab() {
    final currentUserId = _authService.currentUser!.uid;

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('users').doc(currentUserId).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData) {
          return Center(child: Text('No hay datos'));
        }

        final userData = snapshot.data!.data() as Map<String, dynamic>?;
        final friendIds = List<String>.from(userData?['friends'] ?? []);

        if (friendIds.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.people_outline, size: 80, color: Colors.grey.shade400),
                SizedBox(height: 16),
                Text(
                  'No tienes amigos aún',
                  style: TextStyle(fontSize: 18, color: Colors.grey.shade600),
                ),
                SizedBox(height: 8),
                Text(
                  'Envía solicitudes en la pestaña "Todos"',
                  style: TextStyle(color: Colors.grey.shade500),
                ),
              ],
            ),
          );
        }

        return StreamBuilder<QuerySnapshot>(
          stream: _chatService.getUsers(),
          builder: (context, usersSnapshot) {
            if (!usersSnapshot.hasData) {
              return Center(child: CircularProgressIndicator());
            }

            final friends = usersSnapshot.data!.docs
                .map((doc) => UserModel.fromFirestore(doc))
                .where((user) => friendIds.contains(user.uid))
                .toList();

            return ListView.builder(
              itemCount: friends.length,
              itemBuilder: (context, index) {
                final friend = friends[index];

                return ListTile(
                  leading: Stack(
                    children: [
                      CircleAvatar(
                        backgroundColor: Colors.blue,
                        child: Text(
                          friend.name[0].toUpperCase(),
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                      if (friend.isOnline)
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: Colors.green,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                          ),
                        ),
                    ],
                  ),
                  title: Text(friend.name),
                  subtitle: Text(
                    friend.isOnline ? 'En línea' : 'Desconectado',
                    style: TextStyle(
                      color: friend.isOnline ? Colors.green : Colors.grey,
                      fontSize: 12,
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: Icon(Icons.chat, color: Colors.blue),
                        onPressed: () async {
                          final chatId = await _chatService.getOrCreateChat(friend.uid);
                          if (mounted) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => PrivateChatScreen(
                                  chatId: chatId,
                                  otherUserName: friend.name,
                                  otherUserId: friend.uid,
                                ),
                              ),
                            );
                          }
                        },
                      ),
                      IconButton(
                        icon: Icon(Icons.person_remove, color: Colors.red),
                        onPressed: () async {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: Text('Eliminar amigo'),
                              content: Text('¿Eliminar a ${friend.name} de tus amigos?'),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context, false),
                                  child: Text('Cancelar'),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  child: Text('Eliminar', style: TextStyle(color: Colors.red)),
                                ),
                              ],
                            ),
                          );

                          if (confirm == true && mounted) {
                            await _friendsService.removeFriend(friend.uid);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('${friend.name} eliminado de amigos')),
                              );
                            }
                          }
                        },
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildRequestsTab() {
    return StreamBuilder<QuerySnapshot>(
      stream: _friendsService.getPendingRequests(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.notifications_none, size: 80, color: Colors.grey.shade400),
                SizedBox(height: 16),
                Text(
                  'No tienes solicitudes',
                  style: TextStyle(fontSize: 18, color: Colors.grey.shade600),
                ),
              ],
            ),
          );
        }

        final requests = snapshot.data!.docs
            .map((doc) => FriendRequest.fromFirestore(doc))
            .toList();

        return ListView.builder(
          itemCount: requests.length,
          itemBuilder: (context, index) {
            final request = requests[index];

            return Card(
              margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.blue,
                  child: Text(
                    request.fromUserName[0].toUpperCase(),
                    style: TextStyle(color: Colors.white),
                  ),
                ),
                title: Text(request.fromUserName),
                subtitle: Text('Quiere ser tu amigo'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: Icon(Icons.check, color: Colors.green),
                      onPressed: () async {
                        try {
                          await _friendsService.acceptFriendRequest(
                            request.id,
                            request.fromUserId,
                          );
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('¡Ahora son amigos!')),
                            );
                          }
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Error: ${e.toString()}')),
                            );
                          }
                        }
                      },
                    ),
                    IconButton(
                      icon: Icon(Icons.close, color: Colors.red),
                      onPressed: () async {
                        try {
                          await _friendsService.rejectFriendRequest(request.id);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Solicitud rechazada')),
                            );
                          }
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Error: ${e.toString()}')),
                            );
                          }
                        }
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}