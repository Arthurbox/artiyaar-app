import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/payment_transaction.dart';
import '../../premium/models/subscription_plan.dart';
import '../../premium/services/subscription_manager.dart';

class PaymentService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final SubscriptionManager _subscriptionManager = SubscriptionManager();

  // Simulate payment processing (for testing without real API)
  Future<PaymentTransaction> processPayment({
    required SubscriptionPlan plan,
    required String paymentMethod,
    required String phoneNumber,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    // Create transaction
    final transaction = PaymentTransaction(
      id: _firestore.collection('transactions').doc().id,
      userId: user.uid,
      planId: plan.id,
      planName: plan.title,
      amount: plan.price,
      paymentMethod: paymentMethod,
      phoneNumber: phoneNumber,
      status: PaymentStatus.processing,
      createdAt: DateTime.now(),
    );

    // Save to Firestore
    await _firestore
        .collection('transactions')
        .doc(transaction.id)
        .set(transaction.toMap());

    // Simulate payment processing delay (3 seconds)
    await Future.delayed(const Duration(seconds: 3));

    // Simulate 95% success rate
    final isSuccess = DateTime.now().millisecond % 100 < 95;

    if (isSuccess) {
      // Update transaction status
      final completedTransaction = PaymentTransaction(
        id: transaction.id,
        userId: transaction.userId,
        planId: transaction.planId,
        planName: transaction.planName,
        amount: transaction.amount,
        paymentMethod: transaction.paymentMethod,
        phoneNumber: transaction.phoneNumber,
        status: PaymentStatus.completed,
        createdAt: transaction.createdAt,
        completedAt: DateTime.now(),
      );

      await _firestore
          .collection('transactions')
          .doc(transaction.id)
          .update({
        'status': PaymentStatus.completed.name,
        'completedAt': DateTime.now().toIso8601String(),
      });

      // Activate subscription
      await _subscriptionManager.activateSubscription(plan);

      return completedTransaction;
    } else {
      // Payment failed
      final failedTransaction = PaymentTransaction(
        id: transaction.id,
        userId: transaction.userId,
        planId: transaction.planId,
        planName: transaction.planName,
        amount: transaction.amount,
        paymentMethod: transaction.paymentMethod,
        phoneNumber: transaction.phoneNumber,
        status: PaymentStatus.failed,
        createdAt: transaction.createdAt,
        completedAt: DateTime.now(),
        errorMessage: 'Paiement refusé. Veuillez vérifier votre solde.',
      );

      await _firestore
          .collection('transactions')
          .doc(transaction.id)
          .update({
        'status': PaymentStatus.failed.name,
        'completedAt': DateTime.now().toIso8601String(),
        'errorMessage': failedTransaction.errorMessage,
      });

      throw Exception(failedTransaction.errorMessage);
    }
  }

  // Get user's transaction history
  Stream<List<PaymentTransaction>> getUserTransactions(String userId) {
    return _firestore
        .collection('transactions')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => PaymentTransaction.fromMap(doc.data()))
          .toList();
    });
  }

  // Validate phone number format
  bool isValidPhoneNumber(String phone) {
    // Remove spaces and special characters
    final cleaned = phone.replaceAll(RegExp(r'[\s\-\(\)]'), '');
    
    // Check for valid formats:
    // +226XXXXXXXX (BF) or 0XXXXXXXXX
    final regex = RegExp(r'^(\+226|0)[0-9]{8}$');
    return regex.hasMatch(cleaned);
  }

  // Format phone number for display
  String formatPhoneNumber(String phone) {
    final cleaned = phone.replaceAll(RegExp(r'[\s\-\(\)]'), '');
    if (cleaned.startsWith('+226')) {
      return cleaned;
    } else if (cleaned.startsWith('0')) {
      // Burkina Faso
      return '+226${cleaned.substring(1)}';
    }
    return cleaned;
  }

  // Generate a random 6-digit OTP
  String generateOTP() {
    final random = Random();
    final otp = random.nextInt(900000) + 100000; // Generates 100000-999999
    return otp.toString();
  }

  // Initiate payment and generate OTP
  Future<PaymentTransaction> initiatePayment({
    required SubscriptionPlan plan,
    required String paymentMethod,
    required String phoneNumber,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    // Generate OTP
    final otp = generateOTP();

    // Create transaction with pending status
    final transaction = PaymentTransaction(
      id: _firestore.collection('transactions').doc().id,
      userId: user.uid,
      planId: plan.id,
      planName: plan.title,
      amount: plan.price,
      paymentMethod: paymentMethod,
      phoneNumber: phoneNumber,
      status: PaymentStatus.pending,
      createdAt: DateTime.now(),
      otpCode: otp,
    );

    // Save to Firestore
    await _firestore
        .collection('transactions')
        .doc(transaction.id)
        .set(transaction.toMap());

    // In production, this is where you would call the actual
    // Orange Money or Moov Money API to send the OTP via SMS
    // For now, we're simulating it

    return transaction;
  }

  // Verify OTP and complete payment
  Future<bool> verifyOTP({
    required String transactionId,
    required String enteredOtp,
    required SubscriptionPlan plan,
  }) async {
    // Get transaction from Firestore
    final doc = await _firestore
        .collection('transactions')
        .doc(transactionId)
        .get();

    if (!doc.exists) {
      throw Exception('Transaction introuvable');
    }

    final transaction = PaymentTransaction.fromMap(doc.data()!);

    // Verify OTP
    if (transaction.otpCode != enteredOtp) {
      throw Exception('Code OTP incorrect');
    }

    // Update status to processing
    await _firestore
        .collection('transactions')
        .doc(transactionId)
        .update({'status': PaymentStatus.processing.name});

    // Simulate payment processing delay
    await Future.delayed(const Duration(seconds: 2));

    // Simulate 95% success rate
    final isSuccess = DateTime.now().millisecond % 100 < 95;

    if (isSuccess) {
      // Update transaction status to completed
      await _firestore
          .collection('transactions')
          .doc(transactionId)
          .update({
        'status': PaymentStatus.completed.name,
        'completedAt': DateTime.now().toIso8601String(),
      });

      // Activate subscription
      await _subscriptionManager.activateSubscription(plan);

      return true;
    } else {
      // Payment failed
      await _firestore
          .collection('transactions')
          .doc(transactionId)
          .update({
        'status': PaymentStatus.failed.name,
        'completedAt': DateTime.now().toIso8601String(),
        'errorMessage': 'Paiement refusé. Veuillez vérifier votre solde.',
      });

      throw Exception('Paiement refusé. Veuillez vérifier votre solde.');
    }
  }

  // Resend OTP (generate new one)
  Future<String> resendOTP(String transactionId) async {
    // Generate new OTP
    final newOtp = generateOTP();

    // Update transaction with new OTP
    await _firestore
        .collection('transactions')
        .doc(transactionId)
        .update({'otpCode': newOtp});

    // In production, call API to send new OTP via SMS

    return newOtp;
  }
}
