import 'package:flutter/material.dart';
import '../models/notification.dart' as CustomNotification;
import '../services/database_helper.dart';
import '../models/user.dart';
import '../widgets/app_drawer.dart';

class NotificationScreen extends StatefulWidget {
  final User user; // Changed from userId to user

  const NotificationScreen({super.key, required this.user});

  @override
  _NotificationScreenState createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  List<CustomNotification.Notification> _notifications = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  void _loadNotifications() async {
    final notifications = await DatabaseHelper.instance.getNotificationsByUser(widget.user.id!);
    setState(() {
      _notifications = notifications;
      _isLoading = false;
    });
  }

  void _markAsRead(int id) async {
    await DatabaseHelper.instance.markNotificationAsRead(id);
    _loadNotifications();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        backgroundColor: const Color(0xFF007BFF),
      ),
      drawer: AppDrawer(user: widget.user), // Added AppDrawer
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _notifications.isEmpty
          ? const Center(child: Text('No notifications yet'))
          : ListView.builder(
        itemCount: _notifications.length,
        itemBuilder: (context, index) {
          final notification = _notifications[index];
          return ListTile(
            title: Text(
              notification.message,
              style: TextStyle(
                fontWeight: notification.isRead ? FontWeight.normal : FontWeight.bold,
              ),
            ),
            subtitle: Text(notification.createdAt),
            trailing: !notification.isRead
                ? IconButton(
              icon: const Icon(Icons.mark_chat_read, color: Color(0xFF007BFF)),
              onPressed: () => _markAsRead(notification.id!),
            )
                : null,
            onTap: () {
              if (!notification.isRead) {
                _markAsRead(notification.id!);
              }
            },
          );
        },
      ),
    );
  }
}