import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class ManageBidsPage extends StatelessWidget {
  const ManageBidsPage({super.key});

  String _text(dynamic value, {String fallback = 'Not available'}) {
    if (value == null) return fallback;
    final text = value.toString().trim();
    return text.isEmpty ? fallback : text;
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.orange;
      case 'accepted':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Future<String> _getRequestTitle(String requestId) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('requests')
          .doc(requestId)
          .get();

      if (!doc.exists || doc.data() == null) return 'Request not found';

      return (doc.data()!['title'] ?? 'Untitled Request').toString();
    } catch (_) {
      return 'Request not found';
    }
  }

  Future<void> _deleteBid(BuildContext context, String bidId) async {
    try {
      await FirebaseFirestore.instance.collection('bids').doc(bidId).delete();

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bid deleted successfully')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Delete failed: $e')),
      );
    }
  }

  void _confirmDelete(BuildContext context, String bidId) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Bid'),
        content: const Text('Are you sure you want to delete this bid?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(context);
              await _deleteBid(context, bidId);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bidsStream = FirebaseFirestore.instance
        .collection('bids')
        .orderBy('createdAt', descending: true)
        .snapshots();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Bids'),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: bidsStream,
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(child: Text('Error: ${snap.error}'));
          }

          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snap.data?.docs ?? [];

          if (docs.isEmpty) {
            return const Center(child: Text('No bids found'));
          }

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data();

              final bidId = doc.id;
              final amount = _text(data['amount']);
              final message = _text(data['message']);
              final sellerId = _text(data['sellerId']);
              final sellerName = _text(data['sellerName'], fallback: 'Seller');
              final requestId = _text(data['requestId']);
              final status = _text(data['status'], fallback: 'pending');

              return FutureBuilder<String>(
                future: _getRequestTitle(requestId),
                builder: (context, requestSnap) {
                  final requestTitle = requestSnap.data ?? 'Loading request...';

                  return Card(
                    margin:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: ExpansionTile(
                      leading: const Icon(Icons.gavel),
                      title: Text(
                        'Bid Amount: Rs. $amount',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            Chip(label: Text('Seller: $sellerName')),
                            Chip(label: Text(status)),
                            Chip(
                              label: Text(requestTitle),
                              backgroundColor:
                                  _statusColor(status).withValues(alpha: 0.12),
                            ),
                          ],
                        ),
                      ),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text('Bid ID: $bidId'),
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text('Seller ID: $sellerId'),
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text('Request ID: $requestId'),
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text('Message: $message'),
                        ),
                        const SizedBox(height: 14),
                        Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton.icon(
                            onPressed: () => _confirmDelete(context, bidId),
                            icon: const Icon(Icons.delete),
                            label: const Text('Delete Bid'),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
