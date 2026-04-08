import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'received_bids_page.dart';

class MyRequestsWithBidsPage extends StatelessWidget {
  const MyRequestsWithBidsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text("Please login again.")),
      );
    }

    final uid = user.uid;

    final requestsStream = FirebaseFirestore.instance
        .collection("requests")
        .where("buyerId", isEqualTo: uid)
        .orderBy("createdAt", descending: true)
        .snapshots();

    return Scaffold(
      appBar: AppBar(title: const Text("Received Bids")),
      body: StreamBuilder<QuerySnapshot>(
        stream: requestsStream,
        builder: (context, snap) {
          // Loading
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // Error
          if (snap.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  "Error loading requests:\n${snap.error}\n\n"
                  "If you see 'requires an index', create the Firestore index.",
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          // Empty
          if (!snap.hasData || snap.data!.docs.isEmpty) {
            return const Center(
              child: Text("No requests yet.\nCreate a request first!"),
            );
          }

          final docs = snap.data!.docs;

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, i) {
              final doc = docs[i];
              final d = doc.data() as Map<String, dynamic>;

              final title = (d["title"] ?? "").toString();
              final status = (d["status"] ?? "open").toString();
              final budget = (d["budget"] ?? 0).toString();

              final assignedSellerName =
                  (d["assignedSellerName"] ?? "").toString();

              // ✅ live bids count
              final bidsCountStream = FirebaseFirestore.instance
                  .collection("requests")
                  .doc(doc.id)
                  .collection("bids")
                  .snapshots();

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title + Status chip
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title.isEmpty ? "Untitled Request" : title,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          _StatusChip(status: status),
                        ],
                      ),

                      const SizedBox(height: 8),
                      Text("Budget: Rs. $budget"),

                      if (assignedSellerName.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text("Assigned Seller: $assignedSellerName"),
                      ],

                      const SizedBox(height: 10),

                      // ✅ Bids count (live)
                      StreamBuilder<QuerySnapshot>(
                        stream: bidsCountStream,
                        builder: (context, bidSnap) {
                          final count =
                              bidSnap.hasData ? bidSnap.data!.docs.length : 0;
                          return Text(
                            "Bids received: $count",
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          );
                        },
                      ),

                      const SizedBox(height: 12),

                      Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton.icon(
                          icon: const Icon(Icons.remove_red_eye),
                          label: const Text("View Bids"),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ReceivedBidsPage(
                                  requestId: doc.id,
                                  requestTitle: title,
                                  requestStatus:
                                      status, // ✅ pass status (for accept button later)
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final s = status.toLowerCase().trim();

    IconData icon = Icons.circle_outlined;
    String text = status;

    if (s == "open") {
      icon = Icons.lock_open;
      text = "OPEN";
    } else if (s == "assigned") {
      icon = Icons.verified;
      text = "ASSIGNED";
    } else if (s == "closed") {
      icon = Icons.lock;
      text = "CLOSED";
    }

    return Chip(
      avatar: Icon(icon, size: 18),
      label: Text(text),
    );
  }
}
