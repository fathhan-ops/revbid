import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class SearchProductsPage extends StatefulWidget {
  const SearchProductsPage({super.key});

  @override
  State<SearchProductsPage> createState() => _SearchProductsPageState();
}

class _SearchProductsPageState extends State<SearchProductsPage> {
  final searchC = TextEditingController();
  final maxPriceC = TextEditingController();

  String searchText = '';
  double? maxPrice;

  bool hasSearched = false; // ✅ IMPORTANT

  @override
  void dispose() {
    searchC.dispose();
    maxPriceC.dispose();
    super.dispose();
  }

  void _applyFilters() {
    setState(() {
      searchText = searchC.text.trim().toLowerCase();
      hasSearched = true; // ✅ trigger result display

      final priceText = maxPriceC.text.trim();
      if (priceText.isEmpty) {
        maxPrice = null;
      } else {
        maxPrice = double.tryParse(priceText);
      }
    });
  }

  String _text(dynamic value, {String fallback = 'Not available'}) {
    if (value == null) return fallback;
    final text = value.toString().trim();
    return text.isEmpty ? fallback : text;
  }

  double _priceValue(dynamic value) {
    if (value == null) return 0;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0;
  }

  String _priceText(dynamic value) {
    final price = _priceValue(value);
    return 'Rs. ${price.toStringAsFixed(0)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Search Products'),
      ),
      body: Column(
        children: [
          // 🔍 SEARCH BOX
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                TextField(
                  controller: searchC,
                  decoration: const InputDecoration(
                    labelText: 'Search by product name',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: maxPriceC,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Maximum price',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.currency_rupee),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _applyFilters,
                    icon: const Icon(Icons.search),
                    label: const Text('Search'),
                  ),
                ),
              ],
            ),
          ),

          // 📦 RESULTS AREA
          Expanded(
            child: hasSearched
                ? StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: FirebaseFirestore.instance
                        .collection('market_items')
                        .snapshots(),
                    builder: (context, snap) {
                      if (snap.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      final docs = snap.data?.docs ?? [];

                      final filteredDocs = docs.where((doc) {
                        final data = doc.data();

                        final name =
                            _text(data['name'], fallback: '').toLowerCase();
                        final category =
                            _text(data['catergory'], // ⚠️ your current field
                                    fallback: '')
                                .toLowerCase();
                        final description =
                            _text(data['description'], fallback: '')
                                .toLowerCase();

                        final price = _priceValue(data['price']);

                        final matchesSearch = searchText.isEmpty ||
                            name.contains(searchText) ||
                            category.contains(searchText) ||
                            description.contains(searchText);

                        final matchesPrice =
                            maxPrice == null ? true : price <= maxPrice!;

                        return matchesSearch && matchesPrice;
                      }).toList();

                      if (filteredDocs.isEmpty) {
                        return const Center(
                          child: Text('No results found'),
                        );
                      }

                      return ListView.builder(
                        itemCount: filteredDocs.length,
                        itemBuilder: (context, index) {
                          final data = filteredDocs[index].data();

                          return Card(
                            margin: const EdgeInsets.all(10),
                            child: ListTile(
                              title: Text(
                                _text(data['name']),
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Price: ${_priceText(data['price'])}'),
                                  Text('Location: ${_text(data['location'])}'),
                                  Text('Seller: ${_text(data['sellerName'])}'),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  )
                : const Center(
                    child: Text(
                      'Search products to see results',
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
