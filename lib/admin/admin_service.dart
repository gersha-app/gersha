import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/user_model.dart';
import '../services/firebase_service.dart';

/// Admin service for all admin-specific Firestore operations
/// Separates admin logic from regular user operations
class AdminService {
  static const String _collectionName = 'users';

  /// Get Firestore reference to users collection
  static CollectionReference<Map<String, dynamic>> get _collection =>
      FirebaseService.firestore.collection(_collectionName);

  /// Get all users with real-time updates (for admin dashboard)
  static Stream<List<UserModel>> getAllUsers() {
    try {
      return _collection.snapshots().map((snapshot) {
        return snapshot.docs
            .map((doc) {
              try {
                return UserModel.fromJson(doc.data(), doc.id);
              } catch (e) {
                debugPrint('[ERROR] [AdminService] Invalid user document: ${doc.id}, error: $e');
                return null;
              }
            })
            .where((user) => user != null)
            .cast<UserModel>()
            .toList();
      }).handleError((error) {
        debugPrint('[ERROR] [AdminService] Stream error: $error');
        return <UserModel>[];
      });
    } catch (e) {
      debugPrint('[ERROR] [AdminService] Failed to create user stream: $e');
      return Stream.value(<UserModel>[]);
    }
  }

  /// Update user verification status with admin privileges
  static Future<void> updateVerificationStatus({
    required String uid,
    required VerificationStatus status,
    String? documentType,
    String? maskedDocumentNumber,
  }) async {
    try {
      debugPrint('[INFO] [AdminService] Updating verification for UID: $uid to status: $status');
      
      final updateData = <String, dynamic>{
        'verificationStatus': status.toString().split('.').last,
      };

      // Only update document fields if provided
      if (documentType != null) {
        updateData['verificationDocumentType'] = documentType;
      }
      if (maskedDocumentNumber != null) {
        updateData['verificationDocumentNumber'] = maskedDocumentNumber;
      }

      await _collection.doc(uid).update(updateData);
      debugPrint('[OK] [AdminService] Verification status updated successfully');
    } catch (e) {
      debugPrint('[ERROR] [AdminService] Failed to update verification status: $e');
      throw Exception('Failed to update verification status: $e');
    }
  }

  /// Promote user to admin role
  static Future<void> promoteToAdmin(String uid) async {
    try {
      debugPrint('[INFO] [AdminService] Promoting user to admin: $uid');
      await _collection.doc(uid).update({
        'role': UserRole.admin.toString().split('.').last,
      });
      debugPrint('[OK] [AdminService] User promoted to admin successfully');
    } catch (e) {
      debugPrint('[ERROR] [AdminService] Failed to promote user to admin: $e');
      throw Exception('Failed to promote user to admin: $e');
    }
  }

  /// Demote admin to user role
  static Future<void> demoteToUser(String uid) async {
    try {
      debugPrint('[INFO] [AdminService] Demoting admin to user: $uid');
      await _collection.doc(uid).update({
        'role': UserRole.user.toString().split('.').last,
      });
      debugPrint('[OK] [AdminService] Admin demoted to user successfully');
    } catch (e) {
      debugPrint('[ERROR] [AdminService] Failed to demote admin to user: $e');
      throw Exception('Failed to demote admin to user: $e');
    }
  }

  /// Delete user from Firestore (admin only)
  static Future<void> deleteUser(String uid) async {
    try {
      debugPrint('[INFO] [AdminService] Deleting user: $uid');
      await _collection.doc(uid).delete();
      debugPrint('[OK] [AdminService] User deleted successfully');
    } catch (e) {
      debugPrint('[ERROR] [AdminService] Failed to delete user: $e');
      throw Exception('Failed to delete user: $e');
    }
  }

  /// Update user agreement acceptance (admin override)
  static Future<void> updateAgreementAccepted(String uid, bool accepted) async {
    try {
      debugPrint('[INFO] [AdminService] Updating agreement acceptance for UID: $uid to: $accepted');
      await _collection.doc(uid).update({
        'agreementAccepted': accepted,
      });
      debugPrint('[OK] [AdminService] Agreement acceptance updated successfully');
    } catch (e) {
      debugPrint('[ERROR] [AdminService] Failed to update agreement acceptance: $e');
      throw Exception('Failed to update agreement acceptance: $e');
    }
  }

  /// Get users filtered by verification status
  static Stream<List<UserModel>> getUsersByVerificationStatus(VerificationStatus status) {
    try {
      return _collection
          .where('verificationStatus', isEqualTo: status.toString().split('.').last)
          .snapshots()
          .map((snapshot) {
            return snapshot.docs
                .map((doc) {
                  try {
                    return UserModel.fromJson(doc.data(), doc.id);
                  } catch (e) {
                    debugPrint('[ERROR] [AdminService] Invalid user document: ${doc.id}, error: $e');
                    return null;
                  }
                })
                .where((user) => user != null)
                .cast<UserModel>()
                .toList();
          })
          .handleError((error) {
            debugPrint('[ERROR] [AdminService] Filtered stream error: $error');
            return <UserModel>[];
          });
    } catch (e) {
      debugPrint('[ERROR] [AdminService] Failed to create filtered user stream: $e');
      return Stream.value(<UserModel>[]);
    }
  }

  /// Get users filtered by role
  static Stream<List<UserModel>> getUsersByRole(UserRole role) {
    try {
      return _collection
          .where('role', isEqualTo: role.toString().split('.').last)
          .snapshots()
          .map((snapshot) {
            return snapshot.docs
                .map((doc) {
                  try {
                    return UserModel.fromJson(doc.data(), doc.id);
                  } catch (e) {
                    debugPrint('[ERROR] [AdminService] Invalid user document: ${doc.id}, error: $e');
                    return null;
                  }
                })
                .where((user) => user != null)
                .cast<UserModel>()
                .toList();
          })
          .handleError((error) {
            debugPrint('[ERROR] [AdminService] Role filtered stream error: $error');
            return <UserModel>[];
          });
    } catch (e) {
      debugPrint('[ERROR] [AdminService] Failed to create role filtered user stream: $e');
      return Stream.value(<UserModel>[]);
    }
  }
}
