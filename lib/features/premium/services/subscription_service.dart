import 'package:flutter/material.dart';
import '../models/subscription_plan.dart';

class SubscriptionService {
  // Singleton pattern
  static final SubscriptionService _instance = SubscriptionService._internal();
  factory SubscriptionService() => _instance;
  SubscriptionService._internal();

  List<SubscriptionPlan> getPlans() {
    return [
      SubscriptionPlan(
        id: 'discovery',
        title: 'PACK DÉCOUVERTE',
        subtitle: 'Essai gratuit',
        price: 1000,
        color: Colors.green,
        isFreeTrial: true,
        trialDurationDays: 30,
        features: [
          'Création de profil freelance',
          'Visibilité standard',
          'Ajout de 1 service',
          'Réception de demandes clients',
          'Accès aux avis clients',
        ],
      ),
      SubscriptionPlan(
        id: 'pro',
        title: 'PACK PRO',
        subtitle: 'Le plus populaire ⭐',
        price: 2000,
        color: Colors.blue,
        isPopular: true,
        features: [
          'Tout le Pack Découverte',
          'Visibilité prioritaire',
          'Jusqu’à 5 services',
          'Portfolio (5 photos)',
          'Contact direct clients',
          'Notifications instantanées',
          'Badge « Freelance vérifié »',
          'Priorité proximité',
        ],
      ),
      SubscriptionPlan(
        id: 'premium',
        title: 'PACK PREMIUM',
        subtitle: 'Elite',
        price: 5000,
        color: Colors.orange, // Or gold-like color
        features: [
          'Tout le Pack Pro',
          'Mise en avant accueil',
          'Priorité demandes clients',
          'Envoi de propositions',
          'Statistiques avancées',
          'Vidéo de présentation',
          'Chat avec un conseiller',
          'Support ultra prioritaire',
        ],
      ),
    ];
  }
}
