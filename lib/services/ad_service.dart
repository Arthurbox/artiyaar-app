import 'dart:io';
import 'dart:convert';
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter/foundation.dart';
import '../models/ad.dart';
import 'category_service.dart';

class AdService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _adsCollection = 'ads';

  // Convert multiple images to Base64 strings with compression
  Future<List<String>> uploadImages(List<File> images, String providerId) async {
    if (images.isEmpty) {
      debugPrint("AdService: No images to convert");
      return [];
    }
    
    List<String> base64Images = [];
    try {
      debugPrint("AdService: Starting compression for ${images.length} images");
      
      for (int i = 0; i < images.length; i++) {
        debugPrint("AdService: Compressing image $i...");
        
        // 1. Compress image explicitly (Aggressive settings)
        final result = await FlutterImageCompress.compressWithFile(
          images[i].absolute.path,
          minWidth: 600,
          minHeight: 600,
          quality: 50,
          format: CompressFormat.jpeg,
        );

        if (result != null) {
          String base64String = base64Encode(result);
          base64Images.add(base64String);
          debugPrint("AdService: Image $i compressed (Original: ${await images[i].length()} bytes, Compressed: ${result.length} bytes, Base64 Length: ${base64String.length})");
        } else {
          debugPrint("AdService: Error - Compression returned null for image $i");
          final bytes = await images[i].readAsBytes();
          base64Images.add(base64Encode(bytes));
        }
      }
      return base64Images;
    } catch (e) {
      debugPrint("AdService: Error during image conversion: $e");
      rethrow;
    }
  }

  // Create a new ad in Firestore
  Future<void> createAd(Ad ad) async {
    try {
      debugPrint("AdService: Saving ad to Firestore (Timeout 30s)...");
      final docRef = await _firestore
          .collection(_adsCollection)
          .add(ad.toMap())
          .timeout(const Duration(seconds: 30));
      debugPrint("AdService: Ad created successfully with ID: ${docRef.id}");
    } on FirebaseException catch (e) {
      debugPrint("AdService: Firebase ERROR - Code: ${e.code}, Message: ${e.message}");
      throw Exception("Erreur Firestore (${e.code}): ${e.message}");
    } catch (e) {
      debugPrint("AdService: Error creating ad in Firestore: $e");
      if (e is TimeoutException) {
        throw Exception("Délai d'attente dépassé pour l'enregistrement. Vérifiez votre connexion.");
      }
      rethrow;
    }
  }

  // Get all ads (optionally filter by provider or trade)
  Stream<List<Ad>> getAds({String? providerId, String? trade}) {
    return _firestore
        .collection(_adsCollection)
        .snapshots()
        .handleError((error) {
          debugPrint('AdService: Firestore stream error: $error');
          // Re-throw so StreamBuilder can show the error state
          throw Exception(_friendlyError(error));
        })
        .map((snapshot) {
          final ads = <Ad>[];
          for (final doc in snapshot.docs) {
            try {
              final rawAd = Ad.fromMap(doc.data(), doc.id);
              // ✅ Normalise trade on read — fixes multi-section duplicates
              final normalizedTrade = rawAd.trade != null
                  ? CategoryService.normalizeTrade(rawAd.trade)
                  : null;
              ads.add(Ad(
                id: rawAd.id,
                providerId: rawAd.providerId,
                providerName: rawAd.providerName,
                title: rawAd.title,
                description: rawAd.description,
                price: rawAd.price,
                imageUrls: rawAd.imageUrls,
                createdAt: rawAd.createdAt,
                trade: normalizedTrade,
                city: rawAd.city,
                isProviderVerified: rawAd.isProviderVerified,
                latitude: rawAd.latitude,
                longitude: rawAd.longitude,
                averageRating: rawAd.averageRating,
                ratingCount: rawAd.ratingCount,
              ));
            } catch (e) {
              debugPrint('AdService: Skipping malformed ad ${doc.id}: $e');
              // Skip bad documents instead of crashing the stream
            }
          }

          // Filter by providerId if provided
          List<Ad> filteredAds = ads;
          if (providerId != null) {
            filteredAds = filteredAds.where((ad) => ad.providerId == providerId).toList();
          }

          // Filter by trade if provided
          if (trade != null) {
            final normalizedFilter = CategoryService.normalizeTrade(trade);
            filteredAds = filteredAds
                .where((ad) => ad.trade == normalizedFilter)
                .toList();
          }

          // Sort: verified providers first, then by rating, then by newest
          filteredAds.sort((a, b) {
            final aPriority = a.isProviderVerified ? 1 : 0;
            final bPriority = b.isProviderVerified ? 1 : 0;
            if (aPriority != bPriority) return bPriority.compareTo(aPriority);
            
            final ratingCompare = b.averageRating.compareTo(a.averageRating);
            if (ratingCompare != 0) return ratingCompare;

            return b.createdAt.compareTo(a.createdAt);
          });

          return filteredAds;
        });
  }

  /// Converts Firestore/network errors into user-friendly French messages
  static String _friendlyError(dynamic error) {
    final msg = error.toString().toLowerCase();
    if (msg.contains('permission-denied') || msg.contains('permission denied')) {
      return 'Accès refusé. Vérifiez vos droits Firebase.';
    }
    if (msg.contains('unavailable') || msg.contains('network')) {
      return 'Service indisponible. Vérifiez votre connexion internet.';
    }
    if (msg.contains('not-found')) {
      return 'Collection d\'annonces introuvable.';
    }
    if (msg.contains('quota-exceeded')) {
      return 'Quota Firebase dépassé. Réessayez plus tard.';
    }
    return 'Erreur inattendue : ${error.toString()}';
  }

  // Delete an ad
  Future<void> deleteAd(Ad ad) async {
    try {
      await _firestore.collection(_adsCollection).doc(ad.id).delete();
      debugPrint("AdService: Ad deleted successfully");
    } catch (e) {
      debugPrint("AdService: Error deleting ad: $e");
      rethrow;
    }
  }

  /// One-time migration: normalises the `trade` field of all existing ads in Firestore.
  /// Safe to call repeatedly — only updates docs where trade differs from the normalized value.
  Future<Map<String, int>> migrateTradeNormalization() async {
    int updated = 0;
    int skipped = 0;
    int errors = 0;

    try {
      debugPrint('AdService: Starting trade normalization migration…');
      final snapshot = await _firestore.collection(_adsCollection).get();

      for (final doc in snapshot.docs) {
        try {
          final rawTrade = doc.data()['trade'] as String?;
          if (rawTrade == null) { skipped++; continue; }

          final normalized = CategoryService.normalizeTrade(rawTrade);
          if (normalized == rawTrade) { skipped++; continue; }

          await _firestore.collection(_adsCollection).doc(doc.id).update({
            'trade': normalized,
            'title': normalized, // title mirrors trade in this app
          });
          debugPrint('AdService: Migrated "${doc.id}" trade "$rawTrade" → "$normalized"');
          updated++;
        } catch (e) {
          debugPrint('AdService: Error migrating doc ${doc.id}: $e');
          errors++;
        }
      }
    } catch (e) {
      debugPrint('AdService: Migration failed: $e');
      rethrow;
    }

    debugPrint('AdService: Migration done — updated=$updated skipped=$skipped errors=$errors');
    return {'updated': updated, 'skipped': skipped, 'errors': errors};
  }

  // Rate an ad
  Future<void> rateAd(String adId, String userId, int rating) async {
    final adRef = _firestore.collection(_adsCollection).doc(adId);
    final ratingRef = adRef.collection('ratings').doc(userId);

    try {
      await _firestore.runTransaction((transaction) async {
        final adDoc = await transaction.get(adRef);
        if (!adDoc.exists) {
          throw Exception("Annonce introuvable");
        }

        final ratingDoc = await transaction.get(ratingRef);
        final adData = adDoc.data()!;
        
        double currentAverage = (adData['averageRating'] as num?)?.toDouble() ?? 0.0;
        int currentCount = (adData['ratingCount'] as num?)?.toInt() ?? 0;
        
        double newAverage;
        int newCount;

        if (ratingDoc.exists) {
          // User has already rated, update their rating
          int oldRating = (ratingDoc.data()!['rating'] as num).toInt();
          if (oldRating == rating) {
             return; // Nothing to change
          }
          newCount = currentCount;
          // Reverse the old average calculation to sum, adjust with new rating, and calc new average
          double totalSum = (currentAverage * currentCount) - oldRating + rating;
          newAverage = totalSum / newCount;
        } else {
          // New rating
          newCount = currentCount + 1;
          double totalSum = (currentAverage * currentCount) + rating;
          newAverage = totalSum / newCount;
        }

        // Apply changes
        transaction.set(ratingRef, {'rating': rating, 'timestamp': FieldValue.serverTimestamp()});
        transaction.update(adRef, {
          'averageRating': newAverage,
          'ratingCount': newCount,
        });
      });
      debugPrint("AdService: Ad $adId rated successfully by $userId");
    } catch (e) {
      debugPrint("AdService: Error rating ad: $e");
      rethrow;
    }
  }
}
