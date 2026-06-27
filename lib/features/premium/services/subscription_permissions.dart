import 'package:cloud_firestore/cloud_firestore.dart';

class SubscriptionPermissions {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Get maximum number of services allowed for a subscription plan
  int getMaxServices(String? plan) {
    switch (plan) {
      case 'discovery':
        return 1;
      case 'pro':
        return 5;
      case 'premium':
        return 999; // Unlimited (high number)
      default:
        return 1; // Default to discovery limits
    }
  }

  // Check if user can add more services
  Future<bool> canAddService(String userId) async {
    try {
      // Get user data
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final userData = userDoc.data();
      final plan = userData?['subscriptionPlan'] as String?;
      
      // Get current service count
      final adsSnapshot = await _firestore
          .collection('ads')
          .where('providerId', isEqualTo: userId)
          .get();
      
      final currentCount = adsSnapshot.docs.length;
      final maxServices = getMaxServices(plan);
      
      return currentCount < maxServices;
    } catch (e) {
      return false;
    }
  }

  // Get current service count for user
  Future<int> getCurrentServiceCount(String userId) async {
    try {
      final adsSnapshot = await _firestore
          .collection('ads')
          .where('providerId', isEqualTo: userId)
          .get();
      return adsSnapshot.docs.length;
    } catch (e) {
      return 0;
    }
  }

  // Check if plan includes verified badge
  bool hasVerifiedBadge(String? plan) {
    return plan == 'pro' || plan == 'premium';
  }

  // Get priority level for sorting (higher = better)
  int getPriorityLevel(String? plan) {
    switch (plan) {
      case 'premium':
        return 3;
      case 'pro':
        return 2;
      case 'discovery':
        return 1;
      default:
        return 0; // No subscription
    }
  }

  // Get plan display name for UI
  String getPlanName(String? plan) {
    switch (plan) {
      case 'discovery':
        return 'Pack Découverte';
      case 'pro':
        return 'Pack Pro';
      case 'premium':
        return 'Pack Premium';
      default:
        return 'Aucun abonnement';
    }
  }

  // Check if user can access premium features
  bool canAccessPremiumFeatures(String? plan) {
    return plan == 'premium';
  }

  // Check if user can access pro features
  bool canAccessProFeatures(String? plan) {
    return plan == 'pro' || plan == 'premium';
  }

  // Get upgrade message when limit reached
  String getUpgradeMessage(String? currentPlan) {
    switch (currentPlan) {
      case 'discovery':
        return 'Passez au Pack Pro pour publier jusqu\'à 5 services !';
      case 'pro':
        return 'Passez au Pack Premium pour des services illimités !';
      default:
        return 'Souscrivez à un abonnement pour publier plus de services !';
    }
  }
}
