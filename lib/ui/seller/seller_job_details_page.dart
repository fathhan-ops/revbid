import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'chat_page.dart';
import 'proof_upload.dart';

class SellerJobDetailsPage extends StatelessWidget {
  final String requestId;

  const SellerJobDetailsPage({
    super.key,
    required this.requestId,
  });

  DocumentReference<Map<String, dynamic>> get _reqRef =>
      FirebaseFirestore.instance.collection("requests").doc(requestId);

  String _fmtDate(dynamic ts) {
    if (ts is Timestamp) {
      final d = ts.toDate();
      return "${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";
    }
    return "-";
  }

  String _money(dynamic v) {
    final n = (v is num) ? v.toDouble() : double.tryParse(v.toString());
    return n == null ? "0.00" : n.toStringAsFixed(2);
  }

  Future<void> _markCompleted(BuildContext context) async {
    try {
      await _reqRef.update({
        "status": "completed",
        "completedAt": FieldValue.serverTimestamp(),
        "completedAtMs": DateTime.now().millisecondsSinceEpoch,
      });

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("✅ Job marked as completed")),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final myId = FirebaseAuth.instance.currentUser?.uid ?? "";

    return Scaffold(
      appBar: AppBar(title: const Text("Job Details")),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _reqRef.snapshots(),
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(child: Text("Error: ${snap.error}"));
          }
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snap.hasData || !snap.data!.exists) {
            return const Center(child: Text("Request not found"));
          }

          final d = snap.data!.data()!;
          final status = (d["status"] ?? "assigned").toString().toLowerCase();

          Color statusColor() {
            if (status == "completed") return Colors.green;
            if (status == "assigned") return Colors.orange;
            return Colors.grey;
          }

          final assignedSellerId = d["assignedSellerId"] ?? "";
          final buyerId = d["buyerId"] ?? "";
          final buyerName = d["buyerName"] ?? "Buyer";

          final isMyJob = assignedSellerId == myId && myId.isNotEmpty;
          final canChat = isMyJob && buyerId.toString().isNotEmpty;
          final canComplete = isMyJob && status == "assigned";

          return Padding(
            padding: const EdgeInsets.all(16),
            child: ListView(
              children: [
                Text(
                  d["title"] ?? "",
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),

                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Buyer: $buyerName"),
                        const SizedBox(height: 6),
                        Text("Category: ${d["category"] ?? "Other"}"),
                        const SizedBox(height: 6),
                        Text(
                          "Agreed Amount: Rs. ${_money(d["assignedAmount"] ?? d["budget"] ?? 0)}",
                        ),
                        const SizedBox(height: 6),
                        Text("Deadline: ${_fmtDate(d["deadline"])}"),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Text("Status: "),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: statusColor().withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: statusColor()),
                              ),
                              child: Text(
                                status.toUpperCase(),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: statusColor(),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // ✅ CHAT WITH BUYER
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.chat),
                    label: const Text("Chat with Buyer"),
                    onPressed: canChat
                        ? () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ChatPage(
                                  requestId: requestId,
                                  buyerId: buyerId,
                                  sellerId: myId,
                                ),
                              ),
                            );
                          }
                        : null,
                  ),
                ),

                const SizedBox(height: 16),

                // ✅ PROOF UPLOAD
                if (isMyJob) ...[
                  const Text(
                    "Proof / Images",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ProofUploader(requestId: requestId),
                ],

                const SizedBox(height: 20),

                // ✅ MARK COMPLETED
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    icon: const Icon(Icons.check_circle),
                    label: const Text("Mark as Completed"),
                    onPressed:
                        canComplete ? () => _markCompleted(context) : null,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
