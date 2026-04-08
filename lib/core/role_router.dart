import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:revbid/ui/admin/admin_home.dart';
import 'package:revbid/ui/buyer/buyer_home.dart';
import 'package:revbid/ui/seller/seller_home.dart';

class RoleRouter extends StatelessWidget {
  const RoleRouter({super.key});

  Future<Map<String, dynamic>> _getOrCreateUser(User user) async {
    final uid = user.uid;
    final email = (user.email ?? "").trim().toLowerCase();

    final ref = FirebaseFirestore.instance.collection('revbid_users').doc(uid);
    final snap = await ref.get();

    if (snap.exists && snap.data() != null) {
      return snap.data()!;
    }

    final newData = <String, dynamic>{
      "name": (user.displayName ?? "New User").trim(),
      "email": email,
      "role": "buyer",
      "avgRating": 0,
      "totalRatings": 0,
      "isBlocked": false,
      "createdAt": FieldValue.serverTimestamp(),
    };

    await ref.set(newData);
    return newData;
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text("Not logged in")),
      );
    }

    return FutureBuilder<Map<String, dynamic>>(
      future: _getOrCreateUser(user),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Text("Profile error: ${snapshot.error}"),
            ),
          );
        }

        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: Text("User profile load failed")),
          );
        }

        final data = snapshot.data!;
        final role = (data['role'] ?? '').toString().trim().toLowerCase();
        final isBlocked = data['isBlocked'] == true;

        if (isBlocked) {
          Future.microtask(() async {
            await FirebaseAuth.instance.signOut();
          });

          return const Scaffold(
            body: Center(
              child: Text("Your account has been blocked by admin."),
            ),
          );
        }

        if (role == 'buyer') {
          return const BuyerHome();
        } else if (role == 'seller') {
          return const SellerHome();
        } else if (role == 'admin') {
          return const AdminHome();
        } else {
          return Scaffold(
            body: Center(
              child: Text("Invalid user role: $role"),
            ),
          );
        }
      },
    );
  }
}
