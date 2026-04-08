import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class CreateRequestPage extends StatefulWidget {
  const CreateRequestPage({super.key});

  @override
  State<CreateRequestPage> createState() => _CreateRequestPageState();
}

class _CreateRequestPageState extends State<CreateRequestPage> {
  final titleC = TextEditingController();
  final descC = TextEditingController();
  final budgetC = TextEditingController();

  String category = "Electronics";
  DateTime? deadline;
  bool loading = false;

  Future<void> pickDeadline() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      firstDate: now,
      lastDate: DateTime(now.year + 2),
      initialDate: now.add(const Duration(days: 7)),
    );

    if (!mounted) return;
    if (picked != null) setState(() => deadline = picked);
  }

  Future<String> _getOrCreateBuyerName(User user) async {
    final ref =
        FirebaseFirestore.instance.collection("revbid_users").doc(user.uid);
    final snap = await ref.get();

    if (snap.exists && snap.data() != null) {
      final name = (snap.data()!["name"] ?? "Buyer").toString().trim();
      return name.isEmpty ? "Buyer" : name;
    }

    final data = <String, dynamic>{
      "name": "Buyer",
      "email": (user.email ?? "").toLowerCase(),
      "role": "buyer",
      "avgRating": 0,
      "totalRatings": 0,
      "createdAt": FieldValue.serverTimestamp(),
    };

    await ref.set(data);
    return "Buyer";
  }

  Future<void> createRequest() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please login first.")),
      );
      return;
    }

    final title = titleC.text.trim();
    final desc = descC.text.trim();
    final budget = double.tryParse(budgetC.text.trim());

    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter a title.")),
      );
      return;
    }
    if (desc.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter a description.")),
      );
      return;
    }
    if (budget == null || budget <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter a valid budget.")),
      );
      return;
    }
    if (deadline == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select a deadline date.")),
      );
      return;
    }

    setState(() => loading = true);

    try {
      final buyerName = await _getOrCreateBuyerName(user);
      final deadlineTs = Timestamp.fromDate(deadline!);

      await FirebaseFirestore.instance.collection("requests").add({
        "buyerId": user.uid,
        "buyerName": buyerName,
        "title": title,
        "description": desc,
        "category": category,
        "budget": budget,
        "deadline": deadlineTs,
        "deadlineAt": deadlineTs,
        "status": "open",
        "createdAt": FieldValue.serverTimestamp(),
        "createdAtMs": DateTime.now().millisecondsSinceEpoch,
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("✅ Request created successfully!")),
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
  void dispose() {
    titleC.dispose();
    descC.dispose();
    budgetC.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final deadlineText = deadline == null
        ? "Select deadline"
        : "${deadline!.year}-${deadline!.month.toString().padLeft(2, "0")}-${deadline!.day.toString().padLeft(2, "0")}";

    return PopScope(
      canPop: !loading,

      // ✅ new API (instead of onPopInvoked)
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && loading) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Please wait… posting request")),
          );
        }
      },

      child: Scaffold(
        appBar: AppBar(
          title: const Text("Create Request"),
          automaticallyImplyLeading: !loading,
        ),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: ListView(
            children: [
              TextField(
                controller: titleC,
                enabled: !loading,
                decoration: const InputDecoration(
                  labelText: "Title",
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: descC,
                enabled: !loading,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: "Description",
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: budgetC,
                enabled: !loading,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: "Budget (Rs.)",
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),

              // ✅ value -> initialValue fix
              DropdownButtonFormField<String>(
                initialValue: category,
                decoration: const InputDecoration(
                  labelText: "Category",
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                      value: "Electronics", child: Text("Electronics")),
                  DropdownMenuItem(value: "Fashion", child: Text("Fashion")),
                  DropdownMenuItem(value: "Home", child: Text("Home")),
                  DropdownMenuItem(value: "Services", child: Text("Services")),
                  DropdownMenuItem(value: "Other", child: Text("Other")),
                ],
                onChanged: loading
                    ? null
                    : (v) => setState(() => category = v ?? "Other"),
              ),

              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: loading ? null : pickDeadline,
                icon: const Icon(Icons.calendar_month),
                label: Text(deadlineText),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: loading ? null : createRequest,
                  child: loading
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text("Post Request"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
