import 'package:cloud_firestore/cloud_firestore.dart';

class AppBanner {
  final String id;
  final String imageUrl; // Base64 or URL
  final String? targetUrl;
  final DateTime createdAt;
  final bool isActive;

  AppBanner({
    required this.id,
    required this.imageUrl,
    this.targetUrl,
    required this.createdAt,
    this.isActive = true,
  });

  Map<String, dynamic> toMap() {
    return {
      'imageUrl': imageUrl,
      'targetUrl': targetUrl,
      'createdAt': createdAt.toIso8601String(),
      'isActive': isActive,
    };
  }

  factory AppBanner.fromMap(Map<String, dynamic> map, String id) {
    return AppBanner(
      id: id,
      imageUrl: map['imageUrl'] ?? '',
      targetUrl: map['targetUrl'],
      createdAt: map['createdAt'] != null 
          ? DateTime.parse(map['createdAt']) 
          : DateTime.now(),
      isActive: map['isActive'] ?? true,
    );
  }
}
