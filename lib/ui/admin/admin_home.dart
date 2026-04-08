import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:revbid/ui/common/settings_page.dart';
import 'manage_bids_page.dart';
import 'manage_products_page.dart';
import 'manage_requests_page.dart';
import 'manage_users_page.dart';

class AdminHome extends StatelessWidget {
  const AdminHome({super.key});

  Future<String> _getAdminName() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final doc = await FirebaseFirestore.instance
        .collection('revbid_users')
        .doc(uid)
        .get();

    final data = doc.data();
    return (data?['name'] ?? 'Admin').toString();
  }

  Future<Map<String, int>> _getCounts() async {
    final usersSnap =
        await FirebaseFirestore.instance.collection('revbid_users').get();
    final requestsSnap =
        await FirebaseFirestore.instance.collection('requests').get();
    final bidsSnap = await FirebaseFirestore.instance.collection('bids').get();
    final productsSnap =
        await FirebaseFirestore.instance.collection('market_items').get();

    int buyers = 0;
    int sellers = 0;
    int admins = 0;
    int blocked = 0;
    int openRequests = 0;
    int assignedRequests = 0;
    int completedRequests = 0;

    for (final doc in usersSnap.docs) {
      final data = doc.data();
      final role = (data['role'] ?? '').toString().toLowerCase();
      final isBlocked = data['isBlocked'] == true;

      if (role == 'buyer') buyers++;
      if (role == 'seller') sellers++;
      if (role == 'admin') admins++;
      if (isBlocked) blocked++;
    }

    for (final doc in requestsSnap.docs) {
      final data = doc.data();
      final status = (data['status'] ?? '').toString().toLowerCase();

      if (status == 'open') openRequests++;
      if (status == 'assigned') assignedRequests++;
      if (status == 'completed') completedRequests++;
    }

    return {
      'users': usersSnap.docs.length,
      'buyers': buyers,
      'sellers': sellers,
      'admins': admins,
      'blocked': blocked,
      'requests': requestsSnap.docs.length,
      'openRequests': openRequests,
      'assignedRequests': assignedRequests,
      'completedRequests': completedRequests,
      'bids': bidsSnap.docs.length,
      'products': productsSnap.docs.length,
    };
  }

  Future<void> _logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Logged out successfully')),
    );
  }

  Widget _buildCard(String title, String value, IconData icon) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 34),
            const SizedBox(height: 10),
            Text(
              value,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              title,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuButton({
    required BuildContext context,
    required IconData icon,
    required String label,
    required Widget page,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: FilledButton.icon(
        icon: Icon(icon),
        label: Text(label),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => page),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _getAdminName(),
      builder: (context, nameSnap) {
        final adminName = nameSnap.data ?? 'Admin';

        return Scaffold(
          appBar: AppBar(
            title: const Text('RevBid - Admin'),
            actions: [
              IconButton(
                icon: const Icon(Icons.settings),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const SettingsPage(),
                    ),
                  );
                },
              ),
              IconButton(
                icon: const Icon(Icons.logout),
                onPressed: () => _logout(context),
              ),
            ],
          ),
          body: FutureBuilder<Map<String, int>>(
            future: _getCounts(),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snap.hasError) {
                return Center(
                  child: Text('Error: ${snap.error}'),
                );
              }

              final counts = snap.data ??
                  {
                    'users': 0,
                    'buyers': 0,
                    'sellers': 0,
                    'admins': 0,
                    'blocked': 0,
                    'requests': 0,
                    'openRequests': 0,
                    'assignedRequests': 0,
                    'completedRequests': 0,
                    'bids': 0,
                    'products': 0,
                  };

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const SizedBox(height: 10),
                  Text(
                    "Admin Dashboard",
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Center(
                    child: Text(
                      "Welcome, $adminName",
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                  const SizedBox(height: 20),
                  GridView.count(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      _buildCard(
                        'Total Users',
                        '${counts['users']}',
                        Icons.people,
                      ),
                      _buildCard(
                        'Buyers',
                        '${counts['buyers']}',
                        Icons.shopping_bag,
                      ),
                      _buildCard(
                        'Sellers',
                        '${counts['sellers']}',
                        Icons.store,
                      ),
                      _buildCard(
                        'Admins',
                        '${counts['admins']}',
                        Icons.admin_panel_settings,
                      ),
                      _buildCard(
                        'Blocked',
                        '${counts['blocked']}',
                        Icons.block,
                      ),
                      _buildCard(
                        'Requests',
                        '${counts['requests']}',
                        Icons.assignment,
                      ),
                      _buildCard(
                        'Open Requests',
                        '${counts['openRequests']}',
                        Icons.mark_email_unread,
                      ),
                      _buildCard(
                        'Assigned',
                        '${counts['assignedRequests']}',
                        Icons.assignment_turned_in,
                      ),
                      _buildCard(
                        'Completed',
                        '${counts['completedRequests']}',
                        Icons.task_alt,
                      ),
                      _buildCard(
                        'Bids',
                        '${counts['bids']}',
                        Icons.gavel,
                      ),
                      _buildCard(
                        'Products',
                        '${counts['products']}',
                        Icons.inventory,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  _buildMenuButton(
                    context: context,
                    icon: Icons.people,
                    label: 'Manage Users',
                    page: const ManageUsersPage(),
                  ),
                  _buildMenuButton(
                    context: context,
                    icon: Icons.assignment,
                    label: 'Manage Requests',
                    page: const ManageRequestsPage(),
                  ),
                  _buildMenuButton(
                    context: context,
                    icon: Icons.gavel,
                    label: 'Manage Bids',
                    page: const ManageBidsPage(),
                  ),
                  _buildMenuButton(
                    context: context,
                    icon: Icons.inventory,
                    label: 'Manage Products',
                    page: const ManageProductsPage(),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}
