import 'package:flutter/material.dart';
import '../models/user.dart';
import '../models/blood_request.dart';
import '../services/database_helper.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/app_drawer.dart';
import 'notification_screen.dart';

class BloodRequestScreen extends StatefulWidget {
  final User user;

  const BloodRequestScreen({super.key, required this.user});

  @override
  _BloodRequestScreenState createState() => _BloodRequestScreenState();
}

class _BloodRequestScreenState extends State<BloodRequestScreen> {
  String? _bloodType;
  bool _isLoading = false;
  String? _errorMessage;
  final List<String> _bloodTypes = ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'];
  int _unreadCount = 0;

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

  void _requestBlood() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    if (_bloodType == null) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Please select a blood type';
      });
      return;
    }

    final request = BloodRequest(
      userId: widget.user.id!,
      bloodType: _bloodType!,
      status: 'Pending',
      requestDate: DateTime.now().toIso8601String(),
    );

    await DatabaseHelper.instance.createBloodRequest(request);
    setState(() {
      _isLoading = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Blood request submitted')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Request Blood'),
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
                      builder: (context) => NotificationScreen(user: widget.user), // Updated to pass user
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
              },
            ),
            const SizedBox(height: 20),
            if (_errorMessage != null)
              Text(
                _errorMessage!,
                style: const TextStyle(color: Colors.red),
              ),
            const SizedBox(height: 20),
            CustomButton(
              text: 'Submit Request',
              onPressed: _requestBlood,
              isLoading: _isLoading,
            ),
          ],
        ),
      ),
    );
  }
}