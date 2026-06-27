import 'package:flutter/material.dart';

class SubscriptionPlan {
  final String id;
  final String title;
  final String subtitle;
  final double price;
  final String currency;
  final Color color;
  final List<String> features;
  final bool isPopular;
  final bool isFreeTrial;
  final int trialDurationDays;

  const SubscriptionPlan({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.price,
    this.currency = 'FCFA',
    required this.color,
    required this.features,
    this.isPopular = false,
    this.isFreeTrial = false,
    this.trialDurationDays = 0,
  });

  String get priceDisplay {
    if (isFreeTrial) {
      return 'Essai gratuit $trialDurationDays jours\n puis ${price.toStringAsFixed(0)} $currency / mois';
    }
    return '${price.toStringAsFixed(0)} $currency / mois';
  }
}
