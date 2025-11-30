import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/chat_service.dart';
import '../services/auth_service.dart';
import '../services/emotion_service.dart';
import '../models/message.dart';
import 'package:intl/intl.dart';

class PrivateChatScreen extends StatefulWidget {
  final String chatId;
  final String otherUserName;
  final String otherUserId;

  const PrivateChatScreen({
    Key? key,
    required this.chatId,
    required this.otherUserName,
    required this.otherUserId,
  }) : super(key: key);

  @override
  _PrivateChatScreenState createState() => _PrivateChatScreenState();
}

class _PrivateChatScreenState extends State<PrivateChatScreen> {
  final AuthService _authService = AuthService();
  final ChatService _chatService = ChatService();
  final _messageController = TextEditingController();
  
  bool _isTyping = false;

  @override
  void initState() {
    super.initState();
    _messageController.addListener(_onTypingChanged);
    _markMessagesAsRead(); // ← MARCAR MENSAJES COMO LEÍDOS AL ENTRAR
  }

  @override
  void dispose() {
    _messageController.removeListener(_onTypingChanged);
    _messageController.dispose();
    _chatService.setTypingStatus(widget.chatId, false);
    super.dispose();
  }

  void _onTypingChanged() {
    final isCurrentlyTyping = _messageController.text.isNotEmpty;
    if (isCurrentlyTyping != _isTyping) {
      setState(() => _isTyping = isCurrentlyTyping);
      _chatService.setTypingStatus(widget.chatId, isCurrentlyTyping);
    }
  }

  void _sendMessage() {
    if (_messageController.text.trim().isEmpty) return;

    final text = _messageController.text.trim();
    _messageController.clear();
    _chatService.sendPrivateMessage(widget.chatId, text);
  }

  Future<void> _markMessagesAsRead() async {
    final currentUserId = _authService.currentUser?.uid;
    if (currentUserId == null) return;

    // Obtener todos los mensajes no leídos de la otra persona
    final messages = await FirebaseFirestore.instance
        .collection('chats')
        .doc(widget.chatId)
        .collection('messages')
        .get();

    // Marcar como leídos solo los mensajes de la otra persona
    for (var doc in messages.docs) {
      final data = doc.data();
      final senderId = data['userId'] as String?;
      final isRead = data['read'] as bool? ?? false;

      if (senderId != null && senderId != currentUserId && !isRead) {
        await doc.reference.update({'read': true});
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = _authService.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(widget.otherUserId)
              .snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.otherUserName),
                  Text(
                    'Cargando...',
                    style: TextStyle(fontSize: 12, color: Colors.white70),
                  ),
                ],
              );
            }

            final userData = snapshot.data!.data() as Map<String, dynamic>?;
            final isOnline = userData?['isOnline'] ?? false;
            final lastSeen = userData?['lastSeen'] as Timestamp?;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.otherUserName),
                StreamBuilder<DocumentSnapshot>(
                  stream: _chatService.getTypingStatus(widget.chatId),
                  builder: (context, typingSnapshot) {
                    if (typingSnapshot.hasData) {
                      final data = typingSnapshot.data!.data() as Map?;
                      final isOtherUserTyping = data?['typing_${widget.otherUserId}'] ?? false;

                      if (isOtherUserTyping) {
                        return Text(
                          'Escribiendo...',
                          style: TextStyle(fontSize: 12, color: const Color.fromARGB(179, 0, 0, 0)),
                        );
                      }
                    }

                    // Mostrar estado online/offline
                    if (isOnline) {
                      return Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: Colors.green,
                              shape: BoxShape.circle,
                            ),
                          ),
                          SizedBox(width: 4),
                          Text(
                            'En línea',
                            style: TextStyle(fontSize: 12, color: const Color.fromARGB(179, 41, 190, 12)),
                          ),
                        ],
                      );
                    } else if (lastSeen != null) {
                      return Text(
                        'Últ. vez: ${_formatLastSeen(lastSeen.toDate())}',
                        style: TextStyle(fontSize: 12, color: const Color.fromARGB(179, 0, 0, 0)),
                      );
                    } else {
                      return Text(
                        'Desconectado',
                        style: TextStyle(fontSize: 12, color: Colors.white70),
                      );
                    }
                  },
                ),
              ],
            );
          },
        ),
        actions: [
          // Botón de info del usuario
          IconButton(
            icon: Icon(Icons.info_outline),
            onPressed: () {
              _showUserInfoDialog(context);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _chatService.getPrivateMessages(widget.chatId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.chat_bubble_outline,
                          size: 80,
                          color: Colors.grey.shade400,
                        ),
                        SizedBox(height: 16),
                        Text(
                          'No hay mensajes aún',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          '¡Envía el primero!',
                          style: TextStyle(
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                final messages = snapshot.data!.docs
                    .map((doc) => Message.fromFirestore(doc))
                    .toList();

                return ListView.builder(
                  reverse: true,
                  padding: EdgeInsets.all(8),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[index];
                    final isMe = message.userId == currentUser?.uid;
                    
                    // Obtener estilo de emoción
                    final emotionStyle = EmotionService.getEmotionStyle(
                      message.emotion ?? 'neutral'
                    );

                    return Align(
                      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                        padding: EdgeInsets.all(12),
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.7,
                        ),
                        decoration: BoxDecoration(
                          color: isMe 
                            ? Color(emotionStyle['color']) 
                            : Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isMe 
                              ? Color(emotionStyle['color']).withOpacity(0.5)
                              : Colors.grey.shade400,
                            width: 1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Mostrar ícono de emoción
                            if (emotionStyle['icon'].toString().isNotEmpty)
                              Padding(
                                padding: EdgeInsets.only(bottom: 4),
                                child: Text(
                                  emotionStyle['icon'],
                                  style: TextStyle(fontSize: 16),
                                ),
                              ),
                            Text(
                              message.text,
                              style: TextStyle(
                                color: Color(emotionStyle['textColor']),
                                fontSize: 15,
                              ),
                            ),
                            SizedBox(height: 4),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  message.timestamp != null
                                      ? DateFormat('HH:mm').format(message.timestamp!.toDate())
                                      : '',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Colors.black54,
                                  ),
                                ),
                                // Mostrar nombre de emoción detectada
                                if (message.emotion != null && message.emotion != 'neutral')
                                  Padding(
                                    padding: EdgeInsets.only(left: 8),
                                    child: Text(
                                      _getEmotionName(message.emotion ?? ''),
                                      style: TextStyle(
                                        fontSize: 9,
                                        color: Colors.black45,
                                        fontStyle: FontStyle.italic,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          Container(
            padding: EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 4,
                  offset: Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: InputDecoration(
                      hintText: 'Escribe un mensaje...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                SizedBox(width: 8),
                CircleAvatar(
                  backgroundColor: Colors.blue,
                  child: IconButton(
                    icon: Icon(Icons.send, color: Colors.white),
                    onPressed: _sendMessage,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getEmotionName(String emotion) {
    switch (emotion) {
      case 'happy': return 'Feliz';
      case 'sad': return 'Triste';
      case 'angry': return 'Enojado';
      case 'surprised': return 'Sorprendido';
      case 'fear': return 'Asustado';
      case 'love': return 'Amor';
      case 'laugh': return 'Risa';
      case 'thinking': return 'Pensando';
      default: return '';
    }
  }

  String _formatLastSeen(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) {
      return 'Hace un momento';
    } else if (difference.inMinutes < 60) {
      return 'Hace ${difference.inMinutes} min';
    } else if (difference.inHours < 24) {
      return 'Hace ${difference.inHours}h';
    } else if (difference.inDays == 1) {
      return 'Ayer ${DateFormat('HH:mm').format(dateTime)}';
    } else if (difference.inDays < 7) {
      return 'Hace ${difference.inDays} días';
    } else {
      return DateFormat('dd/MM/yy HH:mm').format(dateTime);
    }
  }

  void _showUserInfoDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(widget.otherUserId)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return AlertDialog(
              content: Center(child: CircularProgressIndicator()),
            );
          }

          final userData = snapshot.data!.data() as Map<String, dynamic>?;
          final email = userData?['email'] ?? '';
          final isOnline = userData?['isOnline'] ?? false;
          final lastSeen = userData?['lastSeen'] as Timestamp?;
          final friendsCount = (userData?['friends'] as List?)?.length ?? 0;

          return AlertDialog(
            title: Row(
              children: [
                CircleAvatar(
                  radius: 25,
                  backgroundColor: Colors.blue,
                  child: Text(
                    widget.otherUserName[0].toUpperCase(),
                    style: TextStyle(color: Colors.white, fontSize: 24),
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.otherUserName,
                        style: TextStyle(fontSize: 18),
                      ),
                      if (isOnline)
                        Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: Colors.green,
                                shape: BoxShape.circle,
                              ),
                            ),
                            SizedBox(width: 4),
                            Text(
                              'En línea',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.green,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ListTile(
                  leading: Icon(Icons.email, color: Colors.blue),
                  title: Text('Email'),
                  subtitle: Text(email),
                  contentPadding: EdgeInsets.zero,
                ),
                ListTile(
                  leading: Icon(Icons.people, color: Colors.blue),
                  title: Text('Amigos'),
                  subtitle: Text('$friendsCount amigos'),
                  contentPadding: EdgeInsets.zero,
                ),
                if (!isOnline && lastSeen != null)
                  ListTile(
                    leading: Icon(Icons.access_time, color: const Color.fromARGB(255, 0, 0, 0)),
                    title: Text('Última vez'),
                    subtitle: Text(_formatLastSeen(lastSeen.toDate())),
                    contentPadding: EdgeInsets.zero,
                  ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Cerrar'),
              ),
            ],
          );
        },
      ),
    );
  }
}