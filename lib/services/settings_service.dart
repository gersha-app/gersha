import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'firebase_service.dart';

class SettingsService {
  static final FirebaseAuth _auth = FirebaseService.auth;

  /// Re-authenticate user before sensitive operations (e.g., password change or account deletion)
  static Future<bool> reauthenticate(String oldPassword) async {
    try {
      final user = _auth.currentUser;
      if (user == null || user.email == null) {
        throw Exception("User is not logged in or email is empty");
      }

      // We assume email auth is used
      AuthCredential credential = EmailAuthProvider.credential(
        email: user.email!,
        password: oldPassword,
      );

      await user.reauthenticateWithCredential(credential);
      return true;
    } on FirebaseAuthException catch (e) {
      debugPrint('[ERROR] [SettingsService] Reauthentication failed: ${e.code}');
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        throw Exception("Incorrect old password.");
      } else if (e.code == 'user-mismatch') {
        throw Exception("User mismatch during re-authentication.");
      } else if (e.code == 'too-many-requests') {
        throw Exception("Too many attempts. Please try again later.");
      } else {
        throw Exception(e.message ?? "Authentication failed.");
      }
    } catch (e) {
      debugPrint('[ERROR] [SettingsService] Reauthentication error: $e');
      throw Exception("An unexpected error occurred during re-authentication.");
    }
  }

  /// Change user password
  static Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        throw Exception("User not found.");
      }
      
      // Prevent users signed in with Google/Apple from changing password this way
      // By checking providers (optional but safe)
      bool hasPasswordProvider = false;
      for (var info in user.providerData) {
        if (info.providerId == 'password') {
          hasPasswordProvider = true;
          break;
        }
      }

      if (!hasPasswordProvider) {
        throw Exception("Password changes are only available for email/password accounts.");
      }

      if (newPassword.length < 6) {
        throw Exception("New password must be at least 6 characters.");
      }

      // Re-authenticate first
      await reauthenticate(oldPassword);

      // Update password
      await user.updatePassword(newPassword);
      debugPrint('[OK] [SettingsService] Password updated successfully');
    } on FirebaseAuthException catch (e) {
      debugPrint('[ERROR] [SettingsService] Password update failed: ${e.code}');
      if (e.code == 'weak-password') {
        throw Exception("The password provided is too weak.");
      } else if (e.code == 'requires-recent-login') {
        throw Exception("You must re-authenticate to change your password.");
      } else {
        throw Exception(e.message ?? "Failed to update password.");
      }
    } catch (e) {
      // Pass the generated Exception message
      throw Exception(e.toString().replaceAll("Exception: ", ""));
    }
  }

  /// Delete complete user account (Auth auth and firestore document)
  static Future<void> deleteAccount(String password) async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        throw Exception("User not found.");
      }

      // Re-auth
      await reauthenticate(password);

      String uid = user.uid;

      // Delete Firebase Auth user
      await user.delete();

      // Delete user document from Firestore
      await FirebaseService.firestore.collection('users').doc(uid).delete();
      
      // Optionally clean up users/{uid}/preferences or other subcollections,
      // but usually standard to leave it up to cloud functions or just delete main doc
      
      debugPrint('[OK] [SettingsService] Account deleted successfully');
    } on FirebaseAuthException catch (e) {
      debugPrint('[ERROR] [SettingsService] Account deletion failed: ${e.code}');
      throw Exception(e.message ?? "Failed to delete account.");
    } catch (e) {
      throw Exception(e.toString().replaceAll("Exception: ", ""));
    }
  }
}
