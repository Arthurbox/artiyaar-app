enum PaymentStatus {
  pending,
  processing,
  completed,
  failed,
  cancelled,
}

class PaymentTransaction {
  final String id;
  final String userId;
  final String planId;
  final String planName;
  final double amount;
  final String currency;
  final String paymentMethod;
  final String phoneNumber;
  final PaymentStatus status;
  final DateTime createdAt;
  final DateTime? completedAt;
  final String? errorMessage;
  final String? otpCode;

  PaymentTransaction({
    required this.id,
    required this.userId,
    required this.planId,
    required this.planName,
    required this.amount,
    this.currency = 'FCFA',
    required this.paymentMethod,
    required this.phoneNumber,
    required this.status,
    required this.createdAt,
    this.completedAt,
    this.errorMessage,
    this.otpCode,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'planId': planId,
      'planName': planName,
      'amount': amount,
      'currency': currency,
      'paymentMethod': paymentMethod,
      'phoneNumber': phoneNumber,
      'status': status.name,
      'createdAt': createdAt.toIso8601String(),
      'completedAt': completedAt?.toIso8601String(),
      'errorMessage': errorMessage,
      'otpCode': otpCode,
    };
  }

  factory PaymentTransaction.fromMap(Map<String, dynamic> map) {
    return PaymentTransaction(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      planId: map['planId'] ?? '',
      planName: map['planName'] ?? '',
      amount: (map['amount'] ?? 0).toDouble(),
      currency: map['currency'] ?? 'FCFA',
      paymentMethod: map['paymentMethod'] ?? '',
      phoneNumber: map['phoneNumber'] ?? '',
      status: PaymentStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => PaymentStatus.pending,
      ),
      createdAt: DateTime.parse(map['createdAt']),
      completedAt: map['completedAt'] != null ? DateTime.parse(map['completedAt']) : null,
      errorMessage: map['errorMessage'],
      otpCode: map['otpCode'],
    );
  }
}
