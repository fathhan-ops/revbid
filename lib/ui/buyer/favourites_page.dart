import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class FavouritesPage extends StatelessWidget {
  const FavouritesPage({super.key});

  String _text(dynamic value, {String fallback = 'Not available'}) {
    if (value == null) return fallback;
    final text = value.toString().trim();
    return text.isEmpty ? fallback : text;
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Favourites'),
      ),
      body: user == null
          ? const Center(child: Text('User not logged in'))
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('favourites')
                  .where('userId', isEqualTo: user.uid)
                  .snapshots(),
              builder: (context, favSnap) {
                if (favSnap.hasError) {
                  return Center(child: Text('Error: ${favSnap.error}'));
                }

                if (favSnap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final favDocs = favSnap.data?.docs ?? [];

                if (favDocs.isEmpty) {
                  return const Center(child: Text('No favourite items yet'));
                }

                final itemIds =
                    favDocs.map((e) => e.data()['itemId'].toString()).toList();

                return FutureBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  future: FirebaseFirestore.instance
                      .collection('market_items')
                      .where(FieldPath.documentId, whereIn: itemIds)
                      .get(),
                  builder: (context, itemSnap) {
                    if (itemSnap.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (!itemSnap.hasData || itemSnap.data!.docs.isEmpty) {
                      return const Center(child: Text('No items found'));
                    }

                    final items = itemSnap.data!.docs;

                    return ListView.builder(
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final doc = items[index];
                        final data = doc.data();

                        return Card(
                          margin: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          child: ListTile(
                            leading: const CircleAvatar(
                              child: Icon(Icons.favorite),
                            ),
                            title: Text(_text(data['name'])),
                            subtitle: Text(
                              'Price: Rs. ${_text(data['price'])}\nLocation: ${_text(data['location'])}',
                            ),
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
