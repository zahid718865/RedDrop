import 'package:flutter/material.dart';
import '../models/user.dart';
import '../models/chat_message.dart';
import '../services/database_helper.dart';
import 'chat_screen.dart';
import '../widgets/app_drawer.dart';

class ChatListScreen extends StatefulWidget {
  final User user;

  const ChatListScreen({super.key, required this.user});

  @override
  _ChatListScreenState createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  List<Map<String, dynamic>> _conversations = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadConversations();
  }

  Future<void> _loadConversations() async {
    final db = await DatabaseHelper.instance.database;
    final messages = await db.rawQuery('''
      SELECT DISTINCT CASE 
        WHEN senderId = ? THEN receiverId 
        ELSE senderId 
      END AS otherUserId
      FROM chat_messages 
      WHERE senderId = ? OR receiverId = ?
    ''', [widget.user.id!, widget.user.id!, widget.user.id!]);

    List<Map<String, dynamic>> conversations = [];
    for (var message in messages) {
      int otherUserId = message['otherUserId'] as int;
      final otherUser = await DatabaseHelper.instance.getUserById(otherUserId);
      if (otherUser != null) {
        // Fetch the last message between the current user and the other user
        final lastMessage = await DatabaseHelper.instance.getLastMessage(widget.user.id!, otherUserId);
        conversations.add({
          'otherUser': otherUser,
          'lastMessage': lastMessage,
        });
      }
    }

    setState(() {
      _conversations = conversations;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chats'),
        backgroundColor: const Color(0xFF007BFF),
      ),
      drawer: AppDrawer(user: widget.user),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _conversations.isEmpty
          ? const Center(child: Text('No conversations yet'))
          : ListView.builder(
        itemCount: _conversations.length,
        itemBuilder: (context, index) {
          final otherUser = _conversations[index]['otherUser'] as User;
          final lastMessage = _conversations[index]['lastMessage'] as ChatMessage?;
          return ListTile(
            leading: CircleAvatar(
              child: Text(otherUser.name[0]),
            ),
            title: Text(otherUser.name),
            subtitle: lastMessage != null
                ? Text(
              lastMessage.message,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            )
                : const Text('No messages'),
            trailing: lastMessage != null
                ? Text(
              lastMessage.timestamp.split('.')[0],
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            )
                : null,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ChatScreen(
                    currentUser: widget.user,
                    otherUser: otherUser,
                  ),
                ),
              ).then((_) {
                // Refresh the conversation list when returning from ChatScreen
                _loadConversations();
              });
            },
          );
        },
      ),
    );
  }
}