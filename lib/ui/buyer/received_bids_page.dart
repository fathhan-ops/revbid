import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class ReceivedBidsPage extends StatelessWidget {
  final String requestId;
  final String requestTitle;
  final String requestStatus;

  const ReceivedBidsPage({
    super.key,
    required this.requestId,
    required this.requestTitle,
    required this.requestStatus,
  });

  /// ✅ Accept bid safely using Firestore transaction
  Future<void> _acceptBid({
    required BuildContext context,
    required String bidId,
    required Map<String, dynamic> bidData,
  }) async {
    final requestRef =
        FirebaseFirestore.instance.collection("requests").doc(requestId);

    final bidsRef = requestRef.collection("bids");

    try {
      await FirebaseFirestore.instance.runTransaction((tx) async {
        final requestSnap = await tx.get(requestRef);

        if (!requestSnap.exists) {
          throw Exception("Request not found");
        }

        final currentStatus =
            (requestSnap.data()?["status"] ?? "open").toString();

        // ❌ Prevent double-assign
        if (currentStatus != "open") {
          throw Exception("Request already assigned");
        }

        // ✅ Update request
        tx.update(requestRef, {
          "status": "assigned",
          "assignedSellerId": bidData["sellerId"],
          "assignedSellerName": bidData["sellerName"],
          "assignedBidId": bidId,
          "assignedAmount": bidData["amount"],
          "assignedAt": FieldValue.serverTimestamp(),
        });

        // ✅ Accept selected bid
        tx.update(bidsRef.doc(bidId), {
          "status": "accepted",
        });

        // ❌ Reject all other bids
        final otherBids = await bidsRef
            .where(FieldPath.documentId, isNotEqualTo: bidId)
            .get();

        for (final d in otherBids.docs) {
          tx.update(d.reference, {"status": "rejected"});
        }
      });

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("✅ Bid accepted successfully")),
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
    final isAssigned = requestStatus.toLowerCase() != "open";

    final bidsStream = FirebaseFirestore.instance
        .collection("requests")
        .doc(requestId)
        .collection("bids")
        .orderBy("createdAt", descending: true)
        .snapshots();

    return Scaffold(
      appBar: AppBar(title: const Text("Received Bids")),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  requestTitle,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  "Status: ${requestStatus.toUpperCase()}",
                  style: TextStyle(
                    color: isAssigned ? Colors.green : Colors.orange,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: bidsStream,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snap.hasData || snap.data!.docs.isEmpty) {
                  return const Center(child: Text("No bids received yet."));
                }

                final bids = snap.data!.docs;

                return ListView.builder(
                  itemCount: bids.length,
                  itemBuilder: (context, i) {
                    final doc = bids[i];
                    final b = doc.data() as Map<String, dynamic>;

                    final sellerName = (b["sellerName"] ?? "Seller").toString();
                    final amount = (b["amount"] ?? 0).toString();
                    final message = (b["message"] ?? "").toString();
                    final bidStatus =
                        (b["status"] ?? "pending").toString().toLowerCase();

                    final isAccepted = bidStatus == "accepted";

                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              sellerName,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text("Bid Amount: Rs. $amount"),
                            if (message.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(message),
                            ],
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _BidStatusChip(status: bidStatus),
                                if (!isAssigned && bidStatus == "pending")
                                  FilledButton(
                                    onPressed: () => _acceptBid(
                                      context: context,
                                      bidId: doc.id,
                                      bidData: b,
                                    ),
                                    child: const Text("Accept Bid"),
                                  ),
                                if (isAccepted)
                                  const Icon(Icons.verified,
                                      color: Colors.green),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _BidStatusChip extends StatelessWidget {
  final String status;
  const _BidStatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    IconData icon = Icons.hourglass_top;
    Color color = Colors.orange;
    String text = "PENDING";

    if (status == "accepted") {
      icon = Icons.check_circle;
      color = Colors.green;
      text = "ACCEPTED";
    } else if (status == "rejected") {
      icon = Icons.cancel;
      color = Colors.red;
      text = "REJECTED";
    }

    return Chip(
      avatar: Icon(icon, color: color, size: 18),
      label: Text(text),
    );
  }
}
