import 'package:cloud_firestore/cloud_firestore.dart';

class Ad {
  final String id;
  final String providerId;
  final String providerName;
  final String title;
  final String description;
  final double? price;
  final List<String> imageUrls;
  final DateTime createdAt;
  final String? trade;
  final String? city;
  final bool isProviderVerified;
  final double? latitude;
  final double? longitude;
  final double averageRating;
  final int ratingCount;

  Ad({
    required this.id,
    required this.providerId,
    required this.providerName,
    required this.title,
    required this.description,
    this.price,
    required this.imageUrls,
    required this.createdAt,
    this.trade,
    this.city,
    this.isProviderVerified = false,
    this.latitude,
    this.longitude,
    this.averageRating = 0.0,
    this.ratingCount = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      'providerId': providerId,
      'providerName': providerName,
      'title': title,
      'description': description,
      'price': price,
      'imageUrls': imageUrls,
      'createdAt': createdAt.toIso8601String(),
      'trade': trade,
      'city': city,
      'isProviderVerified': isProviderVerified,
      'latitude': latitude,
      'longitude': longitude,
      'averageRating': averageRating,
      'ratingCount': ratingCount,
    };
  }

  factory Ad.fromMap(Map<String, dynamic> map, String documentId) {
    // Handle createdAt which could be String (from toIso8601String) or Timestamp (if changed manually)
    DateTime parseDate(dynamic value) {
      if (value is String) return DateTime.parse(value);
      if (value is Timestamp) return value.toDate();
      return DateTime.now();
    }

    return Ad(
      id: documentId,
      providerId: map['providerId'] ?? '',
      providerName: map['providerName'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      price: map['price'] != null ? (map['price'] as num).toDouble() : null,
      imageUrls: List<String>.from(map['imageUrls'] ?? []),
      createdAt: parseDate(map['createdAt']),
      trade: map['trade'],
      city: map['city'],
      isProviderVerified: map['isProviderVerified'] ?? false,
      latitude: map['latitude'] != null ? (map['latitude'] as num).toDouble() : null,
      longitude: map['longitude'] != null ? (map['longitude'] as num).toDouble() : null,
      averageRating: map['averageRating'] != null ? (map['averageRating'] as num).toDouble() : 0.0,
      ratingCount: map['ratingCount'] ?? 0,
    );
  }
}
