import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class ManageProductsPage extends StatefulWidget {
  const ManageProductsPage({super.key});

  @override
  State<ManageProductsPage> createState() => _ManageProductsPageState();
}

class _ManageProductsPageState extends State<ManageProductsPage> {
  Future<void> _openProductForm(
      {DocumentSnapshot<Map<String, dynamic>>? doc}) async {
    final nameC =
        TextEditingController(text: doc?.data()?['name']?.toString() ?? '');
    final categoryC =
        TextEditingController(text: doc?.data()?['category']?.toString() ?? '');
    final priceC =
        TextEditingController(text: doc?.data()?['price']?.toString() ?? '');
    final locationC =
        TextEditingController(text: doc?.data()?['location']?.toString() ?? '');
    final descriptionC = TextEditingController(
        text: doc?.data()?['description']?.toString() ?? '');
    final sellerNameC = TextEditingController(
        text: doc?.data()?['sellerName']?.toString() ?? '');
    final imageUrlC =
        TextEditingController(text: doc?.data()?['imageUrl']?.toString() ?? '');

    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(doc == null ? 'Add Product' : 'Edit Product'),
        content: SingleChildScrollView(
          child: Column(
            children: [
              TextField(
                  controller: nameC,
                  decoration: const InputDecoration(labelText: 'Name')),
              TextField(
                  controller: categoryC,
                  decoration: const InputDecoration(labelText: 'Category')),
              TextField(
                  controller: priceC,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Price')),
              TextField(
                  controller: locationC,
                  decoration: const InputDecoration(labelText: 'Location')),
              TextField(
                  controller: sellerNameC,
                  decoration: const InputDecoration(labelText: 'Seller Name')),
              TextField(
                  controller: imageUrlC,
                  decoration: const InputDecoration(labelText: 'Image URL')),
              TextField(
                  controller: descriptionC,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Description')),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final data = {
                'name': nameC.text.trim(),
                'category': categoryC.text.trim(),
                'price': double.tryParse(priceC.text.trim()) ?? 0,
                'location': locationC.text.trim(),
                'description': descriptionC.text.trim(),
                'sellerName': sellerNameC.text.trim(),
                'imageUrl': imageUrlC.text.trim(),
                'createdAt':
                    doc?.data()?['createdAt'] ?? FieldValue.serverTimestamp(),
              };

              if (doc == null) {
                await FirebaseFirestore.instance
                    .collection('market_items')
                    .add(data);
              } else {
                await doc.reference.update(data);
              }

              if (!mounted) return;
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteProduct(String id) async {
    await FirebaseFirestore.instance
        .collection('market_items')
        .doc(id)
        .delete();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Product deleted')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final stream = FirebaseFirestore.instance
        .collection('market_items')
        .orderBy('createdAt', descending: true)
        .snapshots();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Products'),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openProductForm(),
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: stream,
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(child: Text('Error: ${snap.error}'));
          }

          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snap.data?.docs ?? [];

          if (docs.isEmpty) {
            return const Center(child: Text('No products found'));
          }

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data();

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ListTile(
                  title: Text((data['name'] ?? '').toString()),
                  subtitle: Text(
                    'Price: Rs. ${data['price']}\nLocation: ${data['location']}',
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') {
                        _openProductForm(doc: doc);
                      } else if (value == 'delete') {
                        _deleteProduct(doc.id);
                      }
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(value: 'delete', child: Text('Delete')),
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
