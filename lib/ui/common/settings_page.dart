import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final nameC = TextEditingController();

  bool loading = true;
  bool saving = false;

  String email = '';
  String role = '';
  String currentName = '';
  String createdAtText = 'Not available';

  int requestCount = 0;
  int bidCount = 0;
  int assignedCount = 0;
  int completedCount = 0;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  String _capitalize(String value) {
    if (value.isEmpty) return value;
    return value[0].toUpperCase() + value.substring(1);
  }

  String _formatTimestamp(dynamic value) {
    if (value is Timestamp) {
      final date = value.toDate();
      return "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
    }
    return 'Not available';
  }

  Future<void> _loadProfile() async {
    try {
      setState(() => loading = true);

      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final userDoc = await FirebaseFirestore.instance
          .collection('revbid_users')
          .doc(user.uid)
          .get();

      final data = userDoc.data() ?? {};

      currentName = (data['name'] ?? '').toString();
      email = (data['email'] ?? user.email ?? '').toString();
      role = (data['role'] ?? '').toString().toLowerCase();
      createdAtText = _formatTimestamp(data['createdAt']);

      nameC.text = currentName;

      if (role == 'buyer') {
        final requestSnap = await FirebaseFirestore.instance
            .collection('requests')
            .where('buyerId', isEqualTo: user.uid)
            .get();

        requestCount = requestSnap.docs.length;

        int completed = 0;
        for (final doc in requestSnap.docs) {
          final status = (doc.data()['status'] ?? '').toString().toLowerCase();
          if (status == 'completed') {
            completed++;
          }
        }
        completedCount = completed;
      } else if (role == 'seller') {
        final bidsSnap = await FirebaseFirestore.instance
            .collection('bids')
            .where('sellerId', isEqualTo: user.uid)
            .get();

        bidCount = bidsSnap.docs.length;

        int assigned = 0;
        int completed = 0;

        final requestsSnap =
            await FirebaseFirestore.instance.collection('requests').get();

        for (final doc in requestsSnap.docs) {
          final d = doc.data();
          final assignedSellerId = (d['assignedSellerId'] ?? '').toString();
          final status = (d['status'] ?? '').toString().toLowerCase();

          if (assignedSellerId == user.uid) {
            assigned++;
            if (status == 'completed') {
              completed++;
            }
          }
        }

        assignedCount = assigned;
        completedCount = completed;
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load settings: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  Future<void> _saveName() async {
    final newName = nameC.text.trim();

    if (newName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your name')),
      );
      return;
    }

    setState(() => saving = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      await FirebaseFirestore.instance
          .collection('revbid_users')
          .doc(user.uid)
          .update({
        'name': newName,
      });

      currentName = newName;

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Name updated successfully')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update name: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  Future<void> _sendPasswordReset() async {
    try {
      final userEmail = FirebaseAuth.instance.currentUser?.email;

      if (userEmail == null || userEmail.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No email found for this account')),
        );
        return;
      }

      await FirebaseAuth.instance.sendPasswordResetEmail(email: userEmail);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Password reset email sent to $userEmail')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to send reset email: $e')),
      );
    }
  }

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Logged out successfully')),
    );
  }

  void _showAboutDialogBox() {
    showAboutDialog(
      context: context,
      applicationName: 'RevBid',
      applicationVersion: '1.0.0',
      applicationIcon: const Icon(Icons.gavel),
      children: const [
        SizedBox(height: 8),
        Text(
          'RevBid is a reverse bidding marketplace app where buyers post requests and sellers place bids.',
        ),
      ],
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 6),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _infoTile(String label, String value, IconData icon) {
    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(label),
        subtitle: Text(value.isEmpty ? 'Not available' : value),
      ),
    );
  }

  Widget _statCard(String title, String value, IconData icon) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Icon(icon, size: 28),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsSection() {
    if (role == 'buyer') {
      return GridView.count(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          _statCard('My Requests', '$requestCount', Icons.assignment),
          _statCard('Completed Requests', '$completedCount', Icons.task_alt),
        ],
      );
    }

    if (role == 'seller') {
      return GridView.count(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          _statCard('My Bids', '$bidCount', Icons.gavel),
          _statCard('Assigned Jobs', '$assignedCount', Icons.assignment_ind),
          _statCard('Completed Jobs', '$completedCount', Icons.check_circle),
        ],
      );
    }

    return Card(
      child: ListTile(
        leading: const Icon(Icons.admin_panel_settings),
        title: const Text('Administrator Account'),
        subtitle: const Text('You can manage users, requests, and bids.'),
      ),
    );
  }

  @override
  void dispose() {
    nameC.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final niceRole = role.isEmpty ? 'Not available' : _capitalize(role);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loadProfile,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const SizedBox(height: 10),
                const CircleAvatar(
                  radius: 38,
                  child: Icon(Icons.person, size: 40),
                ),
                const SizedBox(height: 14),
                Text(
                  currentName.isEmpty ? 'User' : currentName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  email,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 14),
                ),
                const SizedBox(height: 20),
                _sectionTitle('Account Information'),
                _infoTile('Email', email, Icons.email_outlined),
                _infoTile('Role', niceRole, Icons.badge_outlined),
                _infoTile('Joined Date', createdAtText, Icons.calendar_month),
                const SizedBox(height: 14),
                _sectionTitle('Edit Profile'),
                TextField(
                  controller: nameC,
                  decoration: const InputDecoration(
                    labelText: 'Update Name',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.edit),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: saving ? null : _saveName,
                    icon: const Icon(Icons.save),
                    label: Text(saving ? 'Saving...' : 'Save Name'),
                  ),
                ),
                const SizedBox(height: 20),
                _sectionTitle('My Activity'),
                _buildStatsSection(),
                const SizedBox(height: 20),
                _sectionTitle('Security'),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _sendPasswordReset,
                    icon: const Icon(Icons.lock_reset),
                    label: const Text('Send Password Reset Email'),
                  ),
                ),
                const SizedBox(height: 12),
                _sectionTitle('App'),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.info_outline),
                        title: const Text('About RevBid'),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                        onTap: _showAboutDialogBox,
                      ),
                      const Divider(height: 1),
                      const ListTile(
                        leading: Icon(Icons.verified_outlined),
                        title: Text('Version'),
                        subtitle: Text('1.0.0'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                _sectionTitle('Session'),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _logout,
                    icon: const Icon(Icons.logout),
                    label: const Text('Logout'),
                  ),
                ),
              ],
            ),
    );
  }
}
