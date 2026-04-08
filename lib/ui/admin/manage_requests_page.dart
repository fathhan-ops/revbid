import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class ManageRequestsPage extends StatelessWidget {
  const ManageRequestsPage({super.key});

  String _text(dynamic value, {String fallback = 'Not available'}) {
    if (value == null) return fallback;
    final text = value.toString().trim();
    return text.isEmpty ? fallback : text;
  }

  String _formatDate(dynamic value) {
    if (value is Timestamp) {
      final date = value.toDate();
      return "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
    }
    return "Not available";
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'open':
        return Colors.blue;
      case 'assigned':
        return Colors.orange;
      case 'completed':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Future<int> _getBidCount(String requestId) async {
    final snap = await FirebaseFirestore.instance
        .collection('bids')
        .where('requestId', isEqualTo: requestId)
        .get();
    return snap.docs.length;
  }

  Future<void> _deleteRequestAndItsBids(
    BuildContext context,
    String requestId,
    String title,
  ) async {
    try {
      final bidsSnap = await FirebaseFirestore.instance
          .collection('bids')
          .where('requestId', isEqualTo: requestId)
          .get();

      final batch = FirebaseFirestore.instance.batch();

      for (final bidDoc in bidsSnap.docs) {
        batch.delete(bidDoc.reference);
      }

      batch.delete(
        FirebaseFirestore.instance.collection('requests').doc(requestId),
      );

      await batch.commit();

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text('Request "$title" and related bids deleted successfully'),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Delete failed: $e')),
      );
    }
  }

  void _confirmDelete(
    BuildContext context,
    String requestId,
    String title,
  ) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Request'),
        content: Text(
          'Are you sure you want to delete "$title"?\n\nThis will also delete all bids related to this request.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(context);
              await _deleteRequestAndItsBids(context, requestId, title);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final requestsStream = FirebaseFirestore.instance
        .collection('requests')
        .orderBy('createdAt', descending: true)
        .snapshots();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Requests'),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: requestsStream,
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(child: Text('Error: ${snap.error}'));
          }

          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snap.data?.docs ?? [];

          if (docs.isEmpty) {
            return const Center(child: Text('No requests found'));
          }

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data();

              final title = _text(data['title'], fallback: 'Untitled Request');
              final description = _text(data['description']);
              final budget = _text(data['budget']);
              final category = _text(data['category'], fallback: 'Other');
              final buyerName = _text(data['buyerName'], fallback: 'Buyer');
              final buyerId = _text(data['buyerId']);
              final status = _text(data['status'], fallback: 'unknown');
              final deadline = _formatDate(data['deadline']);
              final createdAt = _formatDate(data['createdAt']);

              return FutureBuilder<int>(
                future: _getBidCount(doc.id),
                builder: (context, bidSnap) {
                  final bidCount = bidSnap.data ?? 0;

                  return Card(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    child: ExpansionTile(
                      leading: const Icon(Icons.assignment),
                      title: Text(
                        title,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            Chip(label: Text('Buyer: $buyerName')),
                            Chip(label: Text('Category: $category')),
                            Chip(label: Text('Budget: Rs. $budget')),
                            Chip(label: Text('Bids: $bidCount')),
                            Chip(
                              label: Text(status),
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
                          child: Text('Buyer ID: $buyerId'),
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text('Created At: $createdAt'),
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text('Deadline: $deadline'),
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text('Description: $description'),
                        ),
                        const SizedBox(height: 14),
                        Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton.icon(
                            onPressed: () =>
                                _confirmDelete(context, doc.id, title),
                            icon: const Icon(Icons.delete),
                            label: const Text('Delete Request'),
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
