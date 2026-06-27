import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/subscription_plan.dart';
import '../services/subscription_service.dart';
import '../widgets/plan_card.dart';
import '../../payment/screens/payment_method_screen.dart';

class PremiumPlansScreen extends StatefulWidget {
  const PremiumPlansScreen({super.key});

  @override
  State<PremiumPlansScreen> createState() => _PremiumPlansScreenState();
}

class _PremiumPlansScreenState extends State<PremiumPlansScreen> {
  final SubscriptionService _subscriptionService = SubscriptionService();
  late List<SubscriptionPlan> _plans;
  bool _isActivating = false;

  @override
  void initState() {
    super.initState();
    _plans = _subscriptionService.getPlans();
  }

  void _handlePlanSelection(SubscriptionPlan plan) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez vous connecter')),
      );
      return;
    }

    // Navigate to payment method selection
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PaymentMethodScreen(plan: plan),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 16),
          itemCount: _plans.length,
          itemBuilder: (context, index) {
            final plan = _plans[index];
            return PlanCard(
              plan: plan,
              onSelect: () => _handlePlanSelection(plan),
            );
          },
        ),
        if (_isActivating)
          Container(
            color: Colors.black54,
            child: const Center(
              child: CircularProgressIndicator(color: Colors.white),
            ),
          ),
      ],
    );
  }
}
