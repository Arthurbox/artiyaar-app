import 'package:flutter/material.dart';

enum PaymentMethodType {
  orangeMoney,
  moovMoney,
}

class PaymentMethod {
  final PaymentMethodType type;
  final String name;
  final String displayName;
  final Color color;
  final IconData icon;

  PaymentMethod({
    required this.type,
    required this.name,
    required this.displayName,
    required this.color,
    required this.icon,
  });

  static List<PaymentMethod> getAvailableMethods() {
    return [
      PaymentMethod(
        type: PaymentMethodType.orangeMoney,
        name: 'orange_money',
        displayName: 'Orange Money',
        color: const Color(0xFFFF6600),
        icon: Icons.phone_android,
      ),
      PaymentMethod(
        type: PaymentMethodType.moovMoney,
        name: 'moov_money',
        displayName: 'Moov Money',
        color: const Color(0xFF0066CC),
        icon: Icons.account_balance_wallet,
      ),
    ];
  }
}
