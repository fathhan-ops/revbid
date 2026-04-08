import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'received_bids_page.dart';

class MyRequestsPage extends StatelessWidget {
  const MyRequestsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      appBar: AppBar(title: const Text("Received Bids")),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection("requests")
            .where("buyerId", isEqualTo: uid)
            .orderBy("createdAt", descending: true)
            .snapshots(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snap.hasError) {
            return Center(
              child: Text("Error: ${snap.error}"),
            );
          }

          final docs = snap.data?.docs ?? [];
          if (docs.isEmpty) {
            return const Center(child: Text("No requests yet."));
          }

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, i) {
              final doc = docs[i]; // ✅ QueryDocumentSnapshot
              final d = doc.data();

              final title = (d["title"] ?? "").toString();
              final budget = (d["budget"] ?? 0).toString();
              final status = (d["status"] ?? "open").toString();

              return Card(
                margin: const EdgeInsets.all(10),
                child: ListTile(
                  title: Text(title),
                  subtitle: Text("Budget: Rs. $budget\nStatus: $status"),
                  trailing: const Icon(Icons.arrow_forward_ios),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ReceivedBidsPage(
                          requestId: doc.id, // ✅ correct way
                          requestTitle: title,
                          requestStatus: status, // ✅ REQUIRED for Accept Bid UI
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
    );
  }
}
