class UserData {
  final String uid;
  final String name;
  final String email;
  final String role; // "Client" or "Provider"
  final String? phone;
  final String? photoURL;
  
  // Provider-specific fields
  final String? trade;
  final String? city;
  final String? neighborhood;
  final String? companyName;
  final bool isAdmin;
  final bool isVerified;
  
  // Subscription fields
  final String? subscriptionPlan; // 'discovery', 'pro', 'premium'
  final DateTime? subscriptionStartDate;
  final DateTime? subscriptionEndDate; // For trial period
  final bool isTrialActive;

  UserData({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    this.phone,
    this.photoURL,
    this.trade,
    this.city,
    this.neighborhood,
    this.companyName,
    this.isAdmin = false,
    this.isVerified = false,
    this.subscriptionPlan,
    this.subscriptionStartDate,
    this.subscriptionEndDate,
    this.isTrialActive = false,
  });

  // Convert to Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'role': role,
      'phone': phone,
      'photoURL': photoURL,
      'trade': trade,
      'city': city,
      'neighborhood': neighborhood,
      'companyName': companyName,
      'isAdmin': isAdmin,
      'subscriptionPlan': subscriptionPlan,
      'subscriptionStartDate': subscriptionStartDate?.toIso8601String(),
      'subscriptionEndDate': subscriptionEndDate?.toIso8601String(),
      'isTrialActive': isTrialActive,
      'createdAt': DateTime.now().toIso8601String(),
    };
  }

  // Create from Firestore Map
  factory UserData.fromMap(Map<String, dynamic> map) {
    return UserData(
      uid: map['uid'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      role: map['role'] ?? 'Client',
      phone: map['phone'],
      photoURL: map['photoURL'],
      trade: map['trade'],
      city: map['city'],
      neighborhood: map['neighborhood'],
      companyName: map['companyName'],
      // Grant admin if flag is true OR if email matches the specific admin email
      isAdmin: (map['isAdmin'] ?? false) || (map['email'] == 'rspkingaominie@gmail.com'),
      isVerified: map['isVerified'] ?? false,
      subscriptionPlan: map['subscriptionPlan'],
      subscriptionStartDate: map['subscriptionStartDate'] != null 
          ? DateTime.parse(map['subscriptionStartDate']) 
          : null,
      subscriptionEndDate: map['subscriptionEndDate'] != null 
          ? DateTime.parse(map['subscriptionEndDate']) 
          : null,
      isTrialActive: map['isTrialActive'] ?? false,
    );
  }

  bool get isProvider => role == 'Provider';
  
  UserData copyWith({
    String? uid,
    String? name,
    String? email,
    String? role,
    String? phone,
    String? photoURL,
    String? trade,
    String? city,
    String? neighborhood,
    String? companyName,
    bool? isAdmin,
    bool? isVerified,
    String? subscriptionPlan,
    DateTime? subscriptionStartDate,
    DateTime? subscriptionEndDate,
    bool? isTrialActive,
  }) {
    return UserData(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      phone: phone ?? this.phone,
      photoURL: photoURL ?? this.photoURL,
      trade: trade ?? this.trade,
      city: city ?? this.city,
      neighborhood: neighborhood ?? this.neighborhood,
      companyName: companyName ?? this.companyName,
      isAdmin: isAdmin ?? this.isAdmin,
      isVerified: isVerified ?? this.isVerified,
      subscriptionPlan: subscriptionPlan ?? this.subscriptionPlan,
      subscriptionStartDate: subscriptionStartDate ?? this.subscriptionStartDate,
      subscriptionEndDate: subscriptionEndDate ?? this.subscriptionEndDate,
      isTrialActive: isTrialActive ?? this.isTrialActive,
    );
  }
}
