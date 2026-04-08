import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class ViewBidsPage extends StatelessWidget {
  final String requestId;
  final Map<String, dynamic> requestData;

  const ViewBidsPage({
    super.key,
    required this.requestId,
    required this.requestData,
  });

  Future<void> acceptBid({
    required BuildContext context,
    required String bidId,
    required Map<String, dynamic> bidData,
  }) async {
    try {
      final requestRef =
          FirebaseFirestore.instance.collection("requests").doc(requestId);

      final bidsRef = requestRef.collection("bids");

      final sellerId = (bidData["sellerId"] ?? "").toString();
      final sellerName = (bidData["sellerName"] ?? "Seller").toString();

      // ✅ Transaction (safe update)
      await FirebaseFirestore.instance.runTransaction((tx) async {
        // 1) Update request
        tx.update(requestRef, {
          "status": "assigned",
          "assignedSellerId": sellerId,
          "assignedSellerName": sellerName,
          "assignedAt": FieldValue.serverTimestamp(),
        });

        // 2) Set this bid accepted
        tx.update(bidsRef.doc(bidId), {
          "status": "accepted",
          "acceptedAt": FieldValue.serverTimestamp(),
        });
      });

      // ✅ Reject all other bids (optional but best)
      final allBids = await bidsRef.get();
      for (final b in allBids.docs) {
        if (b.id != bidId) {
          await bidsRef.doc(b.id).update({"status": "rejected"});
        }
      }

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("✅ Bid accepted & seller assigned!")),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = (requestData["title"] ?? "").toString();
    final status = (requestData["status"] ?? "open").toString().toLowerCase();

    return Scaffold(
      appBar: AppBar(title: Text("Bids for: $title")),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection("requests")
            .doc(requestId)
            .collection("bids")
            .orderBy("createdAtMs", descending: true) // uses ms fallback
            .snapshots(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snap.hasData || snap.data!.docs.isEmpty) {
            return const Center(child: Text("No bids yet."));
          }

          final bids = snap.data!.docs;

          return ListView.builder(
            itemCount: bids.length,
            itemBuilder: (context, i) {
              final doc = bids[i];
              final d = doc.data() as Map<String, dynamic>;

              final sellerName = (d["sellerName"] ?? "Seller").toString();
              final amount = (d["amount"] ?? 0).toString();
              final message = (d["message"] ?? "").toString();
              final bidStatus = (d["status"] ?? "pending").toString();

              final canAccept = status == "open" && bidStatus != "accepted";

              return Card(
                margin: const EdgeInsets.all(10),
                child: ListTile(
                  title: Text("$sellerName • Rs. $amount"),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (message.isNotEmpty) Text(message),
                      const SizedBox(height: 6),
                      Text("Bid Status: $bidStatus"),
                    ],
                  ),
                  trailing: canAccept
                      ? FilledButton(
                          onPressed: () => acceptBid(
                            context: context,
                            bidId: doc.id,
                            bidData: d,
                          ),
                          child: const Text("Accept"),
                        )
                      : null,
                ),
              );
            },
          );
        },
      ),
    );
  }
}
