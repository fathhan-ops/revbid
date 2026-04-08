import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class PlaceBidPage extends StatefulWidget {
  final String requestId;
  final Map<String, dynamic> requestData;

  const PlaceBidPage({
    super.key,
    required this.requestId,
    required this.requestData,
  });

  @override
  State<PlaceBidPage> createState() => _PlaceBidPageState();
}

class _PlaceBidPageState extends State<PlaceBidPage> {
  final amountC = TextEditingController();
  final messageC = TextEditingController();

  bool loading = false;
  String? myBidId; // if seller already has a bid, we update it

  @override
  void initState() {
    super.initState();
    _loadMyExistingBidIfAny();
  }

  @override
  void dispose() {
    amountC.dispose();
    messageC.dispose();
    super.dispose();
  }

  DocumentReference<Map<String, dynamic>> get _requestRef =>
      FirebaseFirestore.instance.collection("requests").doc(widget.requestId);

  CollectionReference<Map<String, dynamic>> get _bidsRef =>
      _requestRef.collection("bids");

  Future<void> _loadMyExistingBidIfAny() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final q =
          await _bidsRef.where("sellerId", isEqualTo: user.uid).limit(1).get();
      if (q.docs.isEmpty) return;

      final doc = q.docs.first;
      myBidId = doc.id;

      final data = doc.data();
      final amount = data["amount"];
      final msg = (data["message"] ?? "").toString();

      if (amount != null) amountC.text = amount.toString();
      messageC.text = msg;
      if (mounted) setState(() {});
    } catch (_) {
      // Prefill is optional; ignore errors here
    }
  }

  Future<void> submitBid() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please login first.")),
      );
      return;
    }

    final amount = double.tryParse(amountC.text.trim());
    final message = messageC.text.trim();

    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Enter a valid bid amount.")),
      );
      return;
    }

    setState(() => loading = true);

    try {
      // ✅ Always re-check request status LIVE from Firestore
      final reqSnap = await _requestRef.get();
      if (!reqSnap.exists || reqSnap.data() == null) {
        throw Exception("Request not found.");
      }

      final req = reqSnap.data()!;
      final status = (req["status"] ?? "open").toString().toLowerCase();

      if (status != "open") {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text("This request is not open (status: $status).")),
        );
        return;
      }

      // ✅ Prevent seller bidding on their own request
      final buyerId = (req["buyerId"] ?? "").toString();
      if (buyerId.isNotEmpty && buyerId == user.uid) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("You can't bid on your own request.")),
        );
        return;
      }

      // ✅ Get seller profile (auto-create is already handled in your RoleRouter)
      final userDoc = await FirebaseFirestore.instance
          .collection("revbid_users")
          .doc(user.uid)
          .get();
      final sellerName = (userDoc.data()?["name"] ?? "Seller").toString();

      // ✅ If seller already bid, update that bid (no duplicates)
      if (myBidId == null) {
        final q = await _bidsRef
            .where("sellerId", isEqualTo: user.uid)
            .limit(1)
            .get();
        if (q.docs.isNotEmpty) myBidId = q.docs.first.id;
      }

      final nowMs = DateTime.now().millisecondsSinceEpoch;

      if (myBidId != null) {
        // UPDATE existing bid
        await _bidsRef.doc(myBidId).update({
          "amount": amount,
          "message": message,
          "sellerName": sellerName,
          "status": "pending", // reset to pending if they edit bid
          "updatedAt": FieldValue.serverTimestamp(),
          "updatedAtMs": nowMs,
        });
      } else {
        // CREATE new bid
        await _bidsRef.add({
          "requestId": widget.requestId, // helpful later
          "sellerId": user.uid,
          "sellerName": sellerName,
          "amount": amount,
          "message": message,
          "status": "pending",
          "createdAt": FieldValue.serverTimestamp(),
          "createdAtMs": nowMs,
        });
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content:
                Text(myBidId == null ? "✅ Bid submitted!" : "✅ Bid updated!")),
      );
      Navigator.pop(context);
    } on FirebaseException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Firebase error: ${e.message ?? e.code}")),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = (widget.requestData["title"] ?? "").toString();
    final desc = (widget.requestData["description"] ?? "").toString();
    final budget = (widget.requestData["budget"] ?? 0).toString();

    return Scaffold(
      appBar: AppBar(title: const Text("Place Bid")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(desc),
            const SizedBox(height: 10),
            Text("Buyer Budget: Rs. $budget"),
            const Divider(height: 30),
            TextField(
              controller: amountC,
              enabled: !loading,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: "Your Bid Amount (Rs.)",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: messageC,
              enabled: !loading,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: "Message (optional)",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: loading ? null : submitBid,
                child: loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(myBidId == null ? "Submit Bid" : "Update Bid"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
