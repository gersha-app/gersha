import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'firebase_service.dart';

class NotificationService {
  static final FirebaseFirestore _firestore = FirebaseService.firestore;

  /// Get the user's notification preferences from Firestore
  /// Returns a Map with default values if document does not exist
  static Future<Map<String, dynamic>> getPreferences(String uid) async {
    try {
      final doc = await _firestore
          .collection('users')
          .doc(uid)
          .collection('preferences')
          .doc('notifications')
          .get();

      if (doc.exists && doc.data() != null) {
        return doc.data()!;
      }

      // Default preferences if none exist
      return {
        'recommendations': true,
        'updates': true,
        'offers': false,
      };
    } catch (e) {
      debugPrint('[ERROR] [NotificationService] Failed to fetch preferences: $e');
      throw Exception('Failed to load notification settings.');
    }
  }

  /// Update a specific notification toggle directly in Firestore
  static Future<void> updatePreference(String uid, String key, bool value) async {
    try {
      final docRef = _firestore
          .collection('users')
          .doc(uid)
          .collection('preferences')
          .doc('notifications');

      await docRef.set(
        {key: value},
        SetOptions(merge: true),
      );
      
      debugPrint('[OK] [NotificationService] Preference updated successfully: $key = $value');
    } catch (e) {
      debugPrint('[ERROR] [NotificationService] Failed to update preference: $e');
      throw Exception('Failed to save notification settings.');
    }
  }
}
