import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class ProofUploader extends StatefulWidget {
  final String requestId;

  const ProofUploader({super.key, required this.requestId});

  @override
  State<ProofUploader> createState() => _ProofUploaderState();
}

class _ProofUploaderState extends State<ProofUploader> {
  bool uploading = false;

  Future<void> _pickAndUpload() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);

    if (picked == null) return;

    setState(() => uploading = true);

    try {
      final file = File(picked.path);
      final uid = FirebaseAuth.instance.currentUser!.uid;

      final ref = FirebaseStorage.instance
          .ref()
          .child("job_proofs")
          .child(widget.requestId)
          .child("${DateTime.now().millisecondsSinceEpoch}.jpg");

      await ref.putFile(file);
      final url = await ref.getDownloadURL();

      await FirebaseFirestore.instance
          .collection("requests")
          .doc(widget.requestId)
          .collection("proofs")
          .add({
        "imageUrl": url,
        "uploadedBy": uid,
        "createdAt": FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("✅ Proof uploaded")),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    } finally {
      if (mounted) setState(() => uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OutlinedButton.icon(
          icon: const Icon(Icons.upload),
          label: Text(uploading ? "Uploading..." : "Upload Image"),
          onPressed: uploading ? null : _pickAndUpload,
        ),
        const SizedBox(height: 8),
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection("requests")
              .doc(widget.requestId)
              .collection("proofs")
              .orderBy("createdAt", descending: true)
              .snapshots(),
          builder: (context, snap) {
            if (!snap.hasData || snap.data!.docs.isEmpty) {
              return const Text("No proofs uploaded yet.");
            }

            final docs = snap.data!.docs;

            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: docs.map((doc) {
                final url = doc["imageUrl"];
                return ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    url,
                    width: 80,
                    height: 80,
                    fit: BoxFit.cover,
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}
