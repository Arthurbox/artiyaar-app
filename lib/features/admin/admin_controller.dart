import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../models/user_data.dart';
import '../../models/ad.dart';
import '../../models/app_banner.dart';

class AdminController with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Collection Names
  static const String _usersCollection = 'users';
  static const String _adsCollection = 'ads';
  static const String _bannersCollection = 'banners';

  // --- STATS ---
  Stream<Map<String, int>> getStats() {
    return _firestore.collection(_usersCollection).snapshots().asyncMap((userSnap) async {
      final adsSnap = await _firestore.collection(_adsCollection).get();
      
      int totalUsers = userSnap.docs.length;
      int providers = 0;
      int clients = 0;
      int admins = 0;

      for (var doc in userSnap.docs) {
        final data = doc.data();
        final role = data['role'] ?? 'Client';
        final isAdmin = data['isAdmin'] ?? false;

        if (isAdmin) admins++;
        if (role == 'Provider') {
          providers++;
        } else {
          clients++;
        }
      }

      return {
        'totalUsers': totalUsers,
        'providers': providers,
        'clients': clients,
        'admins': admins,
        'totalAds': adsSnap.docs.length,
      };
    });
  }

  // --- USER MANAGEMENT ---
  List<UserData> _pagedUsers = [];
  List<UserData> get pagedUsers => _pagedUsers;
  
  DocumentSnapshot? _lastUserDoc;
  bool _isLoadingUsers = false;
  bool get isLoadingUsers => _isLoadingUsers;
  bool _hasMoreUsers = true;
  bool get hasMoreUsers => _hasMoreUsers;

  Future<void> fetchPagedUsers({bool refresh = false, String query = ''}) async {
    if (refresh) {
      _lastUserDoc = null;
      _pagedUsers = [];
      _hasMoreUsers = true;
      notifyListeners();
    }

    if (!_hasMoreUsers || _isLoadingUsers) return;

    _isLoadingUsers = true;
    notifyListeners();

    try {
      if (query.isNotEmpty) {
        // Simple search (limit 50)
        final snap = await _firestore.collection(_usersCollection)
            .where('name', isGreaterThanOrEqualTo: query)
            .where('name', isLessThan: query + 'z')
            .limit(50)
            .get();
        _pagedUsers = snap.docs.map((d) => UserData.fromMap(d.data() as Map<String, dynamic>)).toList();
        _hasMoreUsers = false;
      } else {
        Query dbQuery = _firestore.collection(_usersCollection).orderBy('name');
        if (_lastUserDoc != null) {
          dbQuery = dbQuery.startAfterDocument(_lastUserDoc!);
        }
        dbQuery = dbQuery.limit(20);

        final snapshot = await dbQuery.get();
        if (snapshot.docs.isNotEmpty) {
          _lastUserDoc = snapshot.docs.last;
          final newUsers = snapshot.docs.map((d) => UserData.fromMap(d.data() as Map<String, dynamic>)).toList();
          _pagedUsers.addAll(newUsers);
          if (snapshot.docs.length < 20) _hasMoreUsers = false;
        } else {
          _hasMoreUsers = false;
        }
      }
    } catch (e) {
      debugPrint('AdminController: Error fetching users: $e');
    }

    _isLoadingUsers = false;
    notifyListeners();
  }

  Future<void> toggleAdminStatus(String uid, bool becomeAdmin) async {
    try {
      await _firestore.collection(_usersCollection).doc(uid).update({'isAdmin': becomeAdmin});
      notifyListeners();
    } catch (e) {
      debugPrint('AdminController: Error toggling admin: $e');
      rethrow;
    }
  }

  Future<void> toggleVerification(String uid, bool isVerified) async {
    try {
      await _firestore.collection(_usersCollection).doc(uid).update({'isVerified': isVerified});
      notifyListeners();
    } catch (e) {
      debugPrint('AdminController: Error toggling verification: $e');
      rethrow;
    }
  }

  Future<void> deleteUser(String uid) async {
    try {
      // 1. Fetch all ads created by this user
      final adsSnapshot = await _firestore
          .collection(_adsCollection)
          .where('providerId', isEqualTo: uid)
          .get();

      // 2. Prepare a batch write
      final batch = _firestore.batch();
      
      // Delete all user's ads
      for (var doc in adsSnapshot.docs) {
        batch.delete(doc.reference);
      }

      // Delete the user profile
      final userDocRef = _firestore.collection(_usersCollection).doc(uid);
      batch.delete(userDocRef);

      // 3. Commit the batch
      await batch.commit();
      
      notifyListeners();
    } catch (e) {
      debugPrint('AdminController: Error deleting user and their ads: $e');
      rethrow;
    }
  }

  // --- AD MANAGEMENT ---
  Stream<List<Ad>> getAllAds() {
    return _firestore.collection(_adsCollection).snapshots().map((snap) {
      return snap.docs.map((doc) => Ad.fromMap(doc.data(), doc.id)).toList();
    });
  }

  Future<void> deleteAd(String adId) async {
    try {
      await _firestore.collection(_adsCollection).doc(adId).delete();
      notifyListeners();
    } catch (e) {
      debugPrint('AdminController: Error deleting ad: $e');
      rethrow;
    }
  }

  // --- BANNER MANAGEMENT ---
  Stream<List<AppBanner>> getBanners() {
    return _firestore.collection(_bannersCollection).orderBy('createdAt', descending: true).snapshots().map((snap) {
      return snap.docs.map((doc) => AppBanner.fromMap(doc.data(), doc.id)).toList();
    });
  }

  Future<void> addBanner(String base64Image, String? targetUrl) async {
    try {
      final banner = AppBanner(
        id: '',
        imageUrl: base64Image,
        targetUrl: targetUrl,
        createdAt: DateTime.now(),
      );
      await _firestore.collection(_bannersCollection).add(banner.toMap());
      notifyListeners();
    } catch (e) {
      debugPrint('AdminController: Error adding banner: $e');
      rethrow;
    }
  }

  Future<void> toggleBannerStatus(String id, bool isActive) async {
    await _firestore.collection(_bannersCollection).doc(id).update({'isActive': isActive});
    notifyListeners();
  }

  Future<void> deleteBanner(String id) async {
    await _firestore.collection(_bannersCollection).doc(id).delete();
    notifyListeners();
  }
}
