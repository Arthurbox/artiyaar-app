import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_data.dart';
import 'package:flutter/foundation.dart';

class UserService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _usersCollection = 'users';

  // Save user data to Firestore
  Future<void> saveUserData(UserData userData) async {
    try {
      debugPrint("UserService: Attempting to save user data for ${userData.uid}");
      await _firestore
          .collection(_usersCollection)
          .doc(userData.uid)
          .set(userData.toMap())
          .timeout(const Duration(seconds: 15));
      debugPrint("UserService: User data saved successfully");
    } catch (e) {
      debugPrint('UserService: Error saving user data: $e');
      rethrow;
    }
  }

  // Get user data from Firestore
  Future<UserData?> getUserData(String uid) async {
    try {
      final doc = await _firestore
          .collection(_usersCollection)
          .doc(uid)
          .get()
          .timeout(const Duration(seconds: 10));

      if (doc.exists && doc.data() != null) {
        return UserData.fromMap(doc.data()!);
      }
      return null;
    } catch (e) {
      print('Error getting user data: $e');
      return null;
    }
  }

  // Update user data
  Future<void> updateUserData(String uid, Map<String, dynamic> data) async {
    try {
      await _firestore
          .collection(_usersCollection)
          .doc(uid)
          .update(data);
    } catch (e) {
      print('Error updating user data: $e');
      rethrow;
    }
  }

  // Stream user data (for real-time updates)
  Stream<UserData?> getUserDataStream(String uid) {
    return _firestore
        .collection(_usersCollection)
        .doc(uid)
        .snapshots()
        .map((doc) {
      if (doc.exists && doc.data() != null) {
        return UserData.fromMap(doc.data()!);
      }
      return null;
    });
  }
}
