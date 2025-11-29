import 'package:flutter/material.dart';
import '../models/user.dart';
import '../models/donation.dart';
import '../services/database_helper.dart';
import '../widgets/app_drawer.dart';

class DonationHistoryScreen extends StatefulWidget {
  final User user;

  const DonationHistoryScreen({super.key, required this.user});

  @override
  _DonationHistoryScreenState createState() => _DonationHistoryScreenState();
}

class _DonationHistoryScreenState extends State<DonationHistoryScreen> {
  List<Donation> _donations = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDonations();
  }

  Future<void> _loadDonations() async {
    final donations = await DatabaseHelper.instance.getDonationsByUser(widget.user.id!);
    setState(() {
      _donations = donations;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Donation History'),
        backgroundColor: const Color(0xFF007BFF),
      ),
      drawer: AppDrawer(user: widget.user),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _donations.isEmpty
          ? const Center(child: Text('No donations yet'))
          : ListView.builder(
        itemCount: _donations.length,
        itemBuilder: (context, index) {
          final donation = _donations[index];
          return ListTile(
            title: Text('Donated ${donation.bloodType}'),
            subtitle: Text('Date: ${donation.date} - Status: ${donation.status}'),
          );
        },
      ),
    );
  }
}