import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/subscription_plan.dart';

class SubscriptionManager {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Activate a subscription plan for the current user
  Future<void> activateSubscription(SubscriptionPlan plan) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    final now = DateTime.now();
    DateTime? endDate;
    
    // Calculate end date for trial period
    if (plan.isFreeTrial) {
      endDate = now.add(Duration(days: plan.trialDurationDays));
    }

    await _firestore.collection('users').doc(user.uid).update({
      'subscriptionPlan': plan.id,
      'subscriptionStartDate': now.toIso8601String(),
      'subscriptionEndDate': endDate?.toIso8601String(),
      'isTrialActive': plan.isFreeTrial,
    });
  }

  // Check if trial has expired
  bool isTrialExpired(DateTime? endDate) {
    if (endDate == null) return false;
    return DateTime.now().isAfter(endDate);
  }

  // Get subscription status message
  String getSubscriptionStatus(String? planId, DateTime? endDate, bool isTrialActive) {
    if (planId == null) return 'Aucun abonnement';
    
    if (isTrialActive && endDate != null) {
      if (isTrialExpired(endDate)) {
        return 'Essai gratuit expiré';
      }
      final daysLeft = endDate.difference(DateTime.now()).inDays;
      return 'Essai gratuit - $daysLeft jours restants';
    }
    
    switch (planId) {
      case 'discovery':
        return 'Pack Découverte';
      case 'pro':
        return 'Pack Pro';
      case 'premium':
        return 'Pack Premium';
      default:
        return 'Abonnement actif';
    }
  }

  // Get plan display name
  String getPlanDisplayName(String? planId) {
    if (planId == null) return 'Aucun';
    
    switch (planId) {
      case 'discovery':
        return 'Découverte';
      case 'pro':
        return 'Pro';
      case 'premium':
        return 'Premium';
      default:
        return planId;
    }
  }
}
