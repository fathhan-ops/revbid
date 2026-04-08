import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AssignedJobDetailsPage extends StatelessWidget {
  final String requestId;

  const AssignedJobDetailsPage({
    super.key,
    required this.requestId,
  });

  String _fmtTimestamp(dynamic t) {
    if (t == null) return "-";
    if (t is Timestamp) {
      final dt = t.toDate();
      return "${dt.year}-${dt.month.toString().padLeft(2, "0")}-${dt.day.toString().padLeft(2, "0")}";
    }
    return t.toString();
  }

  @override
  Widget build(BuildContext context) {
    final reqRef =
        FirebaseFirestore.instance.collection("requests").doc(requestId);

    return Scaffold(
      appBar: AppBar(title: const Text("Job Details")),
      body: FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        future: reqRef.get(),
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(child: Text("Error: ${snap.error}"));
          }
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snap.hasData || !snap.data!.exists) {
            return const Center(child: Text("Job not found."));
          }

          final d = snap.data!.data() ?? {};

          final title = (d["title"] ?? "").toString();
          final desc = (d["description"] ?? "").toString();
          final category = (d["category"] ?? "Other").toString();
          final budget = (d["budget"] ?? 0).toString();
          final status = (d["status"] ?? "").toString();

          final buyerName = (d["buyerName"] ?? "Buyer").toString();
          final buyerId = (d["buyerId"] ?? "").toString();

          final assignedAmount = (d["assignedAmount"] ?? "").toString();
          final assignedBidId = (d["assignedBidId"] ?? "").toString();

          final createdAt = _fmtTimestamp(d["createdAt"]);
          final deadline = _fmtTimestamp(d["deadline"]);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                title,
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Status: $status"),
                      const SizedBox(height: 6),
                      Text("Category: $category"),
                      const SizedBox(height: 6),
                      Text("Budget: Rs. $budget"),
                      if (assignedAmount.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text("Accepted Bid: Rs. $assignedAmount"),
                      ],
                      if (deadline != "-") ...[
                        const SizedBox(height: 6),
                        Text("Deadline: $deadline"),
                      ],
                      const SizedBox(height: 6),
                      Text("Created: $createdAt"),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Buyer",
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),
                      Text("Name: $buyerName"),
                      Text("BuyerId: $buyerId"),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Description",
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text(desc.isEmpty ? "-" : desc),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (assignedBidId.isNotEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Accepted Bid Info",
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Text("Bid ID: $assignedBidId"),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
