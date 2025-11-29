import 'package:flutter/material.dart';
import '../models/user.dart';
import '../models/blood_request.dart';
import '../models/notification.dart' as CustomNotification;
import '../services/database_helper.dart';
import '../widgets/app_drawer.dart';
import 'notification_screen.dart';
import 'chat_screen.dart';

class DonorSearchScreen extends StatefulWidget {
  final User user;

  const DonorSearchScreen({super.key, required this.user});

  @override
  _DonorSearchScreenState createState() => _DonorSearchScreenState();
}

class _DonorSearchScreenState extends State<DonorSearchScreen> {
  String? _bloodType;
  List<User> _donors = [];
  bool _isLoading = false;
  int _unreadCount = 0;
  final List<String> _bloodTypes = ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'];

  @override
  void initState() {
    super.initState();
    _loadUnreadCount();
  }

  Future<void> _loadUnreadCount() async {
    final count = await DatabaseHelper.instance.getUnreadNotificationCount(widget.user.id!);
    setState(() {
      _unreadCount = count;
    });
  }

  void _searchDonors() async {
    setState(() {
      _isLoading = true;
    });

    if (_bloodType != null) {
      final donors = await DatabaseHelper.instance.getUsersByBloodType(_bloodType!);
      setState(() {
        _donors = donors.where((donor) => donor.id != widget.user.id).toList();
        _isLoading = false;
      });
    } else {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _sendRequest(User donor) async {
    final request = BloodRequest(
      userId: widget.user.id!,
      bloodType: donor.bloodType,
      status: 'Pending',
      requestDate: DateTime.now().toIso8601String(),
    );

    await DatabaseHelper.instance.createBloodRequestForDonor(request, donor.id!);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Blood request sent to ${donor.name}!'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Find Donors'),
        backgroundColor: const Color(0xFF007BFF),
        actions: [
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.notifications),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => NotificationScreen(user: widget.user),
                    ),
                  ).then((_) {
                    _loadUnreadCount();
                  });
                },
              ),
              if (_unreadCount > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: CircleAvatar(
                    radius: 8,
                    backgroundColor: Colors.red,
                    child: Text(
                      '$_unreadCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      drawer: AppDrawer(user: widget.user),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            DropdownButtonFormField<String>(
              decoration: InputDecoration(
                labelText: 'Blood Type',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              value: _bloodType,
              items: _bloodTypes.map((type) {
                return DropdownMenuItem(
                  value: type,
                  child: Text(type),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _bloodType = value;
                });
                _searchDonors();
              },
            ),
            const SizedBox(height: 20),
            _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _donors.isEmpty
                ? const Center(child: Text('No donors found'))
                : Expanded(
              child: ListView.builder(
                itemCount: _donors.length,
                itemBuilder: (context, index) {
                  final donor = _donors[index];
                  return ListTile(
                    title: Text(donor.name),
                    subtitle: Text('Blood Type: ${donor.bloodType}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.bloodtype, color: Colors.red),
                          onPressed: () => _sendRequest(donor),
                          tooltip: 'Send Request',
                        ),
                        IconButton(
                          icon: const Icon(Icons.chat, color: Color(0xFF007BFF)),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => ChatScreen(
                                  currentUser: widget.user,
                                  otherUser: donor,
                                ),
                              ),
                            );
                          },
                          tooltip: 'Message',
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}