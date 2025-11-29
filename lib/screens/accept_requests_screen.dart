import 'package:flutter/material.dart';
import '../models/user.dart';
import '../models/blood_request.dart';
import '../models/donation.dart';
import '../models/notification.dart' as CustomNotification;
import '../services/database_helper.dart';
import '../widgets/app_drawer.dart';
import 'chat_screen.dart';

class AcceptRequestsScreen extends StatefulWidget {
  final User user;

  const AcceptRequestsScreen({super.key, required this.user});

  @override
  _AcceptRequestsScreenState createState() => _AcceptRequestsScreenState();
}

class _AcceptRequestsScreenState extends State<AcceptRequestsScreen> {
  List<BloodRequest> _pendingRequests = [];
  List<BloodRequest> _acceptedRequests = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRequests();
  }

  void _loadRequests() async {
    final allRequests = await DatabaseHelper.instance.getAllBloodRequests();
    final matchingRequests = allRequests.where((request) {
      return request.bloodType == widget.user.bloodType && request.userId != widget.user.id;
    }).toList();

    setState(() {
      _pendingRequests = matchingRequests.where((request) => request.status == 'Pending').toList();
      _acceptedRequests = matchingRequests.where((request) => request.status == 'Fulfilled').toList();
      _isLoading = false;
    });

    print('Pending Requests: ${_pendingRequests.length}');
    print('Accepted Requests: ${_acceptedRequests.length}');
  }

  void _acceptRequest(BloodRequest request) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Donation'),
        content: Text('Are you sure you want to donate ${request.bloodType} blood for this request?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Donate'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    // Update the request status to "Fulfilled"
    final updatedRequest = BloodRequest(
      id: request.id,
      userId: request.userId,
      bloodType: request.bloodType,
      status: 'Fulfilled',
      requestDate: request.requestDate,
    );
    await DatabaseHelper.instance.updateBloodRequest(updatedRequest);

    // Create a donation record for the current user
    final donation = Donation(
      userId: widget.user.id!,
      bloodType: widget.user.bloodType,
      date: DateTime.now().toIso8601String(),
      status: 'Completed',
    );
    await DatabaseHelper.instance.createDonation(donation);

    // Notify the requester
    final requester = await DatabaseHelper.instance.getUserById(request.userId);
    if (requester != null) {
      await DatabaseHelper.instance.createNotification(CustomNotification.Notification(
        userId: request.userId,
        message: '${widget.user.name} has donated ${request.bloodType} blood for your request.',
        createdAt: DateTime.now().toIso8601String(),
      ));
    }

    _loadRequests();

    // Show a SnackBar to inform the user they can now chat
    if (requester != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Donation recorded! You can now chat with ${requester.name}.'),
          action: SnackBarAction(
            label: 'Chat Now',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ChatScreen(
                    currentUser: widget.user,
                    otherUser: requester,
                  ),
                ),
              );
            },
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Accept Blood Requests'),
        backgroundColor: const Color(0xFF007BFF),
      ),
      drawer: AppDrawer(user: widget.user),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Pending Requests Section
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                'Pending Requests',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            _pendingRequests.isEmpty
                ? const Padding(
              padding: EdgeInsets.all(16.0),
              child: Text('No pending requests matching your blood type'),
            )
                : ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _pendingRequests.length,
              itemBuilder: (context, index) {
                final request = _pendingRequests[index];
                return FutureBuilder<User?>(
                  future: DatabaseHelper.instance.getUserById(request.userId),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const ListTile(
                        title: Text('Loading...'),
                      );
                    }
                    final requester = snapshot.data!;
                    return ListTile(
                      title: Text('${requester.name} needs ${request.bloodType}'),
                      subtitle: Text('Requested on: ${request.requestDate}'),
                      trailing: IconButton(
                        icon: const Icon(Icons.check, color: Colors.green),
                        onPressed: () => _acceptRequest(request),
                      ),
                    );
                  },
                );
              },
            ),
            // Fulfilled Requests Section
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                'Fulfilled Requests',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            _acceptedRequests.isEmpty
                ? const Padding(
              padding: EdgeInsets.all(16.0),
              child: Text('No fulfilled requests yet'),
            )
                : ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _acceptedRequests.length,
              itemBuilder: (context, index) {
                final request = _acceptedRequests[index];
                return FutureBuilder<User?>(
                  future: DatabaseHelper.instance.getUserById(request.userId),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const ListTile(
                        title: Text('Loading...'),
                      );
                    }
                    final requester = snapshot.data!;
                    return ListTile(
                      title: Text('${requester.name} - ${request.bloodType}'),
                      subtitle: Text('Fulfilled on: ${request.requestDate}'),
                      trailing: IconButton(
                        icon: const Icon(Icons.chat, color: Color(0xFF007BFF)),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ChatScreen(
                                currentUser: widget.user,
                                otherUser: requester,
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}