import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/user_model.dart';
import 'firebase_service.dart';

/// Authentication service using Firebase Authentication
/// Supports Email/Password and Phone Number authentication
class AuthService {
  /// BULLETPROOF: Sign in with email and password
  /// Uses DIRECT Firestore access: users/{uid} - NO where queries
  /// Auto self-healing for missing user documents
  static Future<UserModel?> signInWithEmailAndPassword(
      String email, String password) async {
    try {
      debugPrint('[INFO] [AuthService] BULLETPROOF sign in for: ${email.trim()}');
      
      // Authenticate with Firebase Auth
      final credential = await FirebaseService.auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      if (credential.user != null) {
        final uid = credential.user!.uid;
        debugPrint('[OK] [AuthService] Firebase Auth sign in successful: $uid');
        
        // DIRECT ACCESS: users/{uid} - NO where queries
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .get();
        
        if (!userDoc.exists) {
          debugPrint('[WARN] [AuthService] User document missing. AUTO-HEALING - creating profile.');
          await _createUserProfileBulletproof(
            uid,
            email.trim(),
            credential.user!.displayName,
            credential.user!.phoneNumber,
          );
          
          // Re-fetch after creation
          final refreshedDoc = await FirebaseFirestore.instance
              .collection('users')
              .doc(uid)
              .get();
              
          if (!refreshedDoc.exists) {
            debugPrint('[ERROR] [AuthService] Profile creation failed');
            throw Exception('Profile creation failed - document still missing');
          }
          
          debugPrint('[OK] [AuthService] Profile created and verified');
          return UserModel.fromJson(refreshedDoc.data()!, uid);
        }
        
        debugPrint('[OK] [AuthService] User document found');
        return UserModel.fromJson(userDoc.data()!, uid);
      }
      
      debugPrint('[ERROR] [AuthService] Credential user is null');
      return null;
    } on FirebaseAuthException catch (e) {
      debugPrint('[ERROR] [AuthService] Firebase Auth Exception: ${e.code} - ${e.message}');
      throw _handleAuthException(e);
    } catch (e, stackTrace) {
      debugPrint('[ERROR] [AuthService] BULLETPROOF sign in failed: $e');
      debugPrint('Stack trace: $stackTrace');
      throw Exception('Sign in failed: $e');
    }
  }

  /// BULLETPROOF: Sign up with email and password
  /// STRICT SEQUENCE: auth -> profile -> navigate
  /// Uses DIRECT Firestore access: users/{uid} - NO where queries
  /// All operations properly awaited - NO unawaited calls
  static Future<UserModel?> signUpWithEmailAndPassword({
    required String email,
    required String password,
    String? name,
  }) async {
    try {
      debugPrint('[INFO] [AuthService] BULLETPROOF signup starting for: ${email.trim()}');
      
      // STEP 1: Create Firebase Auth user
      final cred = await FirebaseService.auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      if (cred.user == null) {
        debugPrint('[ERROR] [AuthService] Firebase Auth user is null');
        throw Exception('Failed to create user account');
      }

      final uid = cred.user!.uid;
      debugPrint('[OK] [AuthService] Firebase Auth user created: $uid');

      // STEP 2: Update display name if provided (non-critical)
      if (name != null && name.isNotEmpty) {
        try {
          await cred.user!.updateDisplayName(name);
          await cred.user!.reload();
          debugPrint('[OK] [AuthService] Display name updated: $name');
        } catch (e) {
          debugPrint('[WARN] [AuthService] Display name update failed: $e');
          // Continue with user creation - not critical
        }
      }

      // STEP 3: IMMEDIATELY create Firestore document - CRITICAL
      debugPrint('[INFO] [AuthService] Creating Firestore profile document');
      await _createUserProfileBulletproof(uid, email.trim(), name, cred.user!.phoneNumber);

      // STEP 4: Verify profile was created and return user model
      debugPrint('[INFO] [AuthService] Verifying profile creation');
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();

      if (!userDoc.exists) {
        debugPrint('[ERROR] [AuthService] Profile document not found after creation');
        throw Exception('Profile document was not created');
      }

      final userModel = UserModel.fromJson(userDoc.data()!, uid);
      debugPrint('[OK] [AuthService] BULLETPROOF signup completed successfully');
      
      return userModel;
      
    } catch (e, stackTrace) {
      debugPrint('[ERROR] [AuthService] BULLETPROOF signup error: $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// BULLETPROOF: Create user profile with ALL required fields
  /// Direct Firestore access: users/{uid} - NO where queries
  static Future<void> _createUserProfileBulletproof(
    String uid,
    String email,
    String? name,
    String? phone,
  ) async {
    debugPrint('[INFO] [AuthService] Creating BULLETPROOF profile for UID: $uid');
    
    try {
      // DIRECT ACCESS: users/{uid} - NO where queries
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .set({
            'uid': uid,
            'email': email,
            'name': name ?? '',
            'phone': phone ?? '',
            'role': 'user',
            'verificationStatus': 'not_submitted',
            'agreementAccepted': false,
            'createdAt': FieldValue.serverTimestamp(),
          });
          
      debugPrint('[OK] [AuthService] BULLETPROOF profile created successfully');
    } catch (e, stackTrace) {
      debugPrint('[ERROR] [AuthService] BULLETPROOF profile creation failed: $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Sign in with phone number
  /// Step 1: Send verification code
  static Future<void> verifyPhoneNumber({
    required String phoneNumber,
    required Function(String verificationId) onCodeSent,
    required Function(String error) onError,
  }) async {
    try {
      await FirebaseService.auth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        verificationCompleted: (credential) async {
          // Auto-verification completed (Android only)
          final user = await _handlePhoneAuthSuccess(credential);
          if (user != null) {
            // Handle successful auto-verification
          }
        },
        verificationFailed: (error) {
          onError(_handleAuthException(error));
        },
        codeSent: (verificationId, resendToken) {
          onCodeSent(verificationId);
        },
        codeAutoRetrievalTimeout: (verificationId) {
          // Auto-retrieval timeout
        },
        timeout: const Duration(seconds: 60),
      );
    } catch (e) {
      onError('Phone verification failed: $e');
    }
  }

  /// Sign in with phone number
  /// Step 2: Verify SMS code and sign in
  static Future<UserModel?> signInWithPhoneNumber({
    required String verificationId,
    required String smsCode,
    String? phoneNumber,
  }) async {
    try {
      // Create phone auth credential
      final credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: smsCode,
      );

      // Sign in with credential
      final authResult = await FirebaseService.auth.signInWithCredential(credential);
      
      if (authResult.user != null) {
        return await _handlePhoneAuthSuccess(credential);
      }
      return null;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw Exception('Phone sign in failed: $e');
    }
  }

  /// BULLETPROOF: Handle successful phone authentication
  /// Uses DIRECT Firestore access: users/{uid} - NO where queries
  /// Auto self-healing for missing user documents
  static Future<UserModel?> _handlePhoneAuthSuccess(
      PhoneAuthCredential credential) async {
    try {
      final authResult = await FirebaseService.auth.signInWithCredential(credential);
      
      if (authResult.user != null) {
        final uid = authResult.user!.uid;
        final phone = authResult.user!.phoneNumber;
        debugPrint('[OK] [AuthService] Phone auth successful: $uid, phone: $phone');
        
        // DIRECT ACCESS: users/{uid} - NO where queries
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .get();
        
        if (!userDoc.exists) {
          debugPrint('[WARN] [AuthService] User document missing. AUTO-HEALING - creating profile.');
          await _createUserProfileBulletproof(
            uid,
            authResult.user!.email ?? '',
            authResult.user!.displayName,
            phone,
          );
          
          // Re-fetch after creation
          final refreshedDoc = await FirebaseFirestore.instance
              .collection('users')
              .doc(uid)
              .get();
              
          if (!refreshedDoc.exists) {
            debugPrint('[ERROR] [AuthService] Profile creation failed');
            throw Exception('Profile creation failed - document still missing');
          }
          
          debugPrint('[OK] [AuthService] Profile created and verified');
          return UserModel.fromJson(refreshedDoc.data()!, uid);
        }
        
        debugPrint('[OK] [AuthService] User document found');
        return UserModel.fromJson(userDoc.data()!, uid);
      }
      
      debugPrint('[ERROR] [AuthService] Phone auth result user is null');
      return null;
    } catch (e, stackTrace) {
      debugPrint('[ERROR] [AuthService] BULLETPROOF phone auth handling failed: $e');
      debugPrint('Stack trace: $stackTrace');
      throw Exception('Phone auth handling failed: $e');
    }
  }

  /// Sign out current user
  static Future<void> signOut() async {
    try {
      await FirebaseService.auth.signOut();
    } catch (e) {
      throw Exception('Sign out failed: $e');
    }
  }

  /// Get current authenticated user from Firebase Auth
  static User? getCurrentFirebaseUser() {
    return FirebaseService.auth.currentUser;
  }

  /// BULLETPROOF: Get current user document from Firestore
  /// Uses DIRECT Firestore access: users/{uid} - NO where queries
  static Future<UserModel?> getCurrentUser() async {
    final firebaseUser = getCurrentFirebaseUser();
    if (firebaseUser != null) {
      debugPrint('[INFO] [AuthService] Getting current user for UID: ${firebaseUser.uid}');
      
      try {
        // DIRECT ACCESS: users/{uid} - NO where queries
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(firebaseUser.uid)
            .get();
            
        if (userDoc.exists) {
          debugPrint('[OK] [AuthService] Current user document found');
          return UserModel.fromJson(userDoc.data()!, firebaseUser.uid);
        } else {
          debugPrint('[WARN] [AuthService] Current user document not found');
          return null;
        }
      } catch (e, stackTrace) {
        debugPrint('[ERROR] [AuthService] Failed to get current user: $e');
        debugPrint('Stack trace: $stackTrace');
        return null;
      }
    }
    debugPrint('[INFO] [AuthService] No authenticated Firebase user');
    return null;
  }

  /// BULLETPROOF: Get current user stream (real-time updates)
  /// Uses DIRECT Firestore access: users/{uid} - NO where queries
  static Stream<UserModel?> getCurrentUserStream() {
    return FirebaseService.auth.authStateChanges().asyncMap((firebaseUser) async {
      if (firebaseUser == null) return null;

      try {
        debugPrint('[INFO] [AuthService] Stream: Getting user for UID: ${firebaseUser.uid}');
        
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(firebaseUser.uid)
            .get();
            
        if (userDoc.exists) {
          debugPrint('[OK] [AuthService] Stream: User document found');
          return UserModel.fromJson(userDoc.data()!, firebaseUser.uid);
        } else {
          debugPrint('[WARN] [AuthService] Stream: User document not found. AUTO-HEALING...');
          await _createUserProfileBulletproof(
            firebaseUser.uid,
            firebaseUser.email ?? '',
            firebaseUser.displayName,
            firebaseUser.phoneNumber,
          );
          
          final refreshedDoc = await FirebaseFirestore.instance
              .collection('users')
              .doc(firebaseUser.uid)
              .get();
              
          if (refreshedDoc.exists) {
            return UserModel.fromJson(refreshedDoc.data()!, firebaseUser.uid);
          }
          throw Exception('Profile creation failed - stream auto-healing');
        }
      } catch (e, stackTrace) {
        debugPrint('[ERROR] [AuthService] Stream error: $e');
        debugPrint('Stack trace: $stackTrace');
        
        // Return a minimal model rather than null to prevent physical logout
        return UserModel(
          uid: firebaseUser.uid,
          email: firebaseUser.email ?? '',
          name: firebaseUser.displayName ?? '',
          phone: firebaseUser.phoneNumber ?? '',
          role: UserRole.user,
          verificationStatus: VerificationStatus.not_submitted,
          agreementAccepted: false,
          createdAt: DateTime.now(),
        );
      }
    }); // Removed handleError that blindly returned null
  }

  /// Check if user is logged in
  static bool isLoggedIn() {
    return getCurrentFirebaseUser() != null;
  }

  /// Check if current user is admin
  static Future<bool> isAdmin() async {
    final user = await getCurrentUser();
    return user?.role == UserRole.admin;
  }

  /// Handle Firebase Auth exceptions and return user-friendly messages
  static String _handleAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'weak-password':
        return 'The password provided is too weak.';
      case 'email-already-in-use':
        return 'An account already exists for that email.';
      case 'user-not-found':
        return 'No user found for that email.';
      case 'wrong-password':
        return 'Wrong password provided.';
      case 'invalid-email':
        return 'The email address is invalid.';
      case 'invalid-verification-code':
        return 'Invalid verification code.';
      case 'invalid-verification-id':
        return 'Invalid verification ID.';
      case 'too-many-requests':
        return 'Too many requests. Please try again later.';
      case 'operation-not-allowed':
        return 'This operation is not allowed.';
      default:
        return 'Authentication failed: ${e.message ?? e.code}';
    }
  }
}
