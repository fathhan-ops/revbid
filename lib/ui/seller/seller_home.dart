import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:revbid/ui/common/settings_page.dart';
import 'place_bid_page.dart';
import 'seller_assigned_jobs_page.dart';

class SellerHome extends StatelessWidget {
  const SellerHome({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('RevBid - Seller'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.storefront), text: "Open Requests"),
              Tab(icon: Icon(Icons.assignment_turned_in), text: "My Jobs"),
            ],
          ),
          actions: [
            IconButton(
              tooltip: "Settings",
              icon: const Icon(Icons.settings),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SettingsPage()),
                );
              },
            ),
            IconButton(
              tooltip: "Logout",
              icon: const Icon(Icons.logout),
              onPressed: () => FirebaseAuth.instance.signOut(),
            ),
          ],
        ),
        body: const TabBarView(
          children: [
            _OpenRequestsTab(),
            SellerAssignedJobsPage(),
          ],
        ),
      ),
    );
  }
}

class _OpenRequestsTab extends StatelessWidget {
  const _OpenRequestsTab();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection("requests")
          .where("status", isEqualTo: "open")
          .orderBy("createdAt", descending: true)
          .snapshots(),
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                "Error loading requests:\n${snap.error}",
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty) {
          return const Center(
            child: Text(
              "No open requests yet.\nCheck back later!",
              textAlign: TextAlign.center,
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: docs.length,
          itemBuilder: (context, i) {
            final doc = docs[i];
            final d = doc.data();

            final title = (d["title"] ?? "").toString();
            final desc = (d["description"] ?? "").toString();
            final budget = (d["budget"] ?? 0).toString();
            final category = (d["category"] ?? "Other").toString();
            final buyerName = (d["buyerName"] ?? "Buyer").toString();

            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: ListTile(
                title: Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    "Buyer: $buyerName\nCategory: $category\nBudget: Rs. $budget\n$desc",
                  ),
                ),
                trailing: const Icon(Icons.arrow_forward_ios),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PlaceBidPage(
                        requestId: doc.id,
                        requestData: d,
                      ),
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }
}
