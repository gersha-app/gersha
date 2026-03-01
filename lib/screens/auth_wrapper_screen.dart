import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';
import 'login_screen.dart';
import 'main_app_screen.dart';
import '../admin/admin_dashboard_screen.dart';
import 'splash_screen.dart';
import 'identity_verification_screen.dart';
import 'agreement_confirmation_screen.dart';


/// Auth wrapper screen that listens to Firebase auth state changes
/// and routes based on the Firestore user document (role).
///
/// BULLETPROOF AUTH SYSTEM:
/// - Single source of truth: FirebaseAuth.instance.authStateChanges()
/// - NO navigation before ConnectionState != waiting
/// - Auto self-healing for missing user documents
/// - Direct Firestore access: users/{uid} - NO where queries
/// - All async operations properly awaited
class AuthWrapperScreen extends StatefulWidget {
  const AuthWrapperScreen({super.key});

  @override
  State<AuthWrapperScreen> createState() => _AuthWrapperScreenState();
}

class _AuthWrapperScreenState extends State<AuthWrapperScreen> {
  /// Cache for the last loaded user document to avoid refetching unnecessarily.
  UserModel? _cachedUser;
  String? _cachedUserUid;

  @override
  Widget build(BuildContext context) {
    debugPrint('[INFO] [AuthWrapper] Building AuthWrapper - BULLETPROOF AUTH SYSTEM ACTIVE');
    
    return StreamBuilder<User?>(
      // SINGLE SOURCE OF TRUTH: Firebase Auth state
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        debugPrint('[INFO] [AuthWrapper] authStateChanges snapshot - state: ${snapshot.connectionState}, hasData: ${snapshot.hasData}, hasError: ${snapshot.hasError}');

        // CRITICAL: DO NOT allow any navigation before auth state resolves
        if (snapshot.connectionState == ConnectionState.waiting) {
          debugPrint('[INFO] [AuthWrapper] Auth state resolving - showing SplashScreen');
          return const SplashScreen();
        }

        // Auth stream error – log and fall back to login screen
        if (snapshot.hasError) {
          debugPrint('[ERROR] [AuthWrapper] Auth state error: ${snapshot.error}');
          return _buildErrorScaffold(
            title: 'Authentication Error',
            message: 'Something went wrong while checking your login state.',
            onRetry: () {
              setState(() {});
            },
            fallback: const LoginScreen(),
          );
        }

        final firebaseUser = snapshot.data;

        // Not logged in – go to login screen
        if (firebaseUser == null) {
          debugPrint('[INFO] [AuthWrapper] No authenticated Firebase user. Showing LoginScreen.');
          _cachedUser = null;
          _cachedUserUid = null;
          return const LoginScreen();
        }

        debugPrint('[INFO] [AuthWrapper] Authenticated user: ${firebaseUser.uid}, email: ${firebaseUser.email}');

        // CRITICAL: Always clear cache when user changes or becomes null
        if (_cachedUserUid != firebaseUser.uid) {
          debugPrint('[INFO] [AuthWrapper] User UID changed or user became null. Clearing cache.');
          _cachedUser = null;
          _cachedUserUid = null;
        }

        // If we already have a cached user for this UID, route immediately
        if (_cachedUser != null && _cachedUserUid == firebaseUser.uid) {
          debugPrint('[INFO] [AuthWrapper] Using cached user profile for UID: ${firebaseUser.uid}. Routing without refetch.');
          return _buildScreenForUser(_cachedUser!);
        }

        // Fetch or create the Firestore user document ONCE for this UID
        return FutureBuilder<UserModel?>(
          future: _fetchOrCreateUserBulletproof(firebaseUser),
          builder: (context, userSnapshot) {
            if (userSnapshot.connectionState == ConnectionState.waiting) {
              debugPrint('[INFO] [AuthWrapper] User profile loading - showing SplashScreen');
              return const SplashScreen();
            }

            if (userSnapshot.hasError) {
              final error = userSnapshot.error;
              debugPrint('[ERROR] [AuthWrapper] User fetch error: $error');

              String message = 'Unable to load your profile. Please try again.';
              if (error is FirebaseException && error.code == 'permission-denied') {
                message = 'You do not have permission to access your profile document. Please contact support.';
              }

              return _buildErrorScaffold(
                title: 'Profile Error',
                message: message,
                onRetry: () {
                  setState(() {
                    _cachedUser = null;
                    _cachedUserUid = null;
                  });
                },
                fallback: const LoginScreen(),
              );
            }

            final user = userSnapshot.data;
            // User should never be null due to fallback in _fetchOrCreateUserBulletproof
            if (user == null) {
              debugPrint('[ERROR] [AuthWrapper] Unexpected null user - this should not happen');
              // Create emergency minimal user to prevent freezing
              final emergencyUser = UserModel(
                uid: firebaseUser.uid,
                email: firebaseUser.email ?? '',
                name: firebaseUser.displayName ?? '',
                phone: firebaseUser.phoneNumber ?? '',
                role: UserRole.user,
                verificationStatus: VerificationStatus.not_submitted,
                agreementAccepted: false,
                createdAt: DateTime.now(),
              );
              
              // Cache and route with emergency user
              _cachedUser = emergencyUser;
              _cachedUserUid = firebaseUser.uid;
              return _buildScreenForUser(emergencyUser);
            }

            debugPrint('[OK] [AuthWrapper] User profile loaded successfully: ${user.email}');
            // Cache and route
            _cachedUser = user;
            _cachedUserUid = firebaseUser.uid;
            return _buildScreenForUser(user);
          },
        );
      },
    );
  }

  /// BULLETPROOF: Fetch existing user document or create it if missing.
  /// Uses DIRECT Firestore access: users/{uid} - NO where queries.
  /// Auto self-healing logic ensures user document always exists.
  Future<UserModel?> _fetchOrCreateUserBulletproof(User firebaseUser) async {
    debugPrint('[INFO] [AuthWrapper] BULLETPROOF fetch/create for UID: ${firebaseUser.uid}');
    
    try {
      // DIRECT ACCESS: users/{uid} - NO where queries
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(firebaseUser.uid)
          .get();
      
      debugPrint('[INFO] [AuthWrapper] Document exists: ${userDoc.exists} for UID: ${firebaseUser.uid}');

      if (!userDoc.exists) {
        debugPrint('[WARN] [AuthWrapper] User document missing. AUTO-HEALING - creating profile.');
        await _createUserProfileBulletproof(firebaseUser);
        
        // Re-fetch after creation
        final refreshedDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(firebaseUser.uid)
            .get();
            
        if (!refreshedDoc.exists) {
          debugPrint('[ERROR] [AuthWrapper] Profile creation failed - document still missing');
          throw Exception('Profile creation failed - document still missing after creation attempt');
        }
        
        debugPrint('[OK] [AuthWrapper] Profile created and verified');
        return UserModel.fromJson(refreshedDoc.data()!, firebaseUser.uid);
      }

      // Document exists - parse and return
      debugPrint('[OK] [AuthWrapper] User document found');
      return UserModel.fromJson(userDoc.data()!, firebaseUser.uid);
      
    } catch (e, stackTrace) {
      debugPrint('[ERROR] [AuthWrapper] BULLETPROOF fetch/create failed: $e');
      debugPrint('Stack trace: $stackTrace');
      
      // Return minimal user model to prevent app freezing
      debugPrint('[INFO] [AuthWrapper] Returning minimal user model to prevent freeze');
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
  }

  /// BULLETPROOF: Create user profile with ALL required fields.
  /// Uses DIRECT Firestore access: users/{uid} - NO where queries.
  /// All operations are properly awaited.
  Future<void> _createUserProfileBulletproof(User firebaseUser) async {
    debugPrint('[INFO] [AuthWrapper] Creating BULLETPROOF profile for UID: ${firebaseUser.uid}');
    
    try {
      // DIRECT ACCESS: users/{uid} - NO where queries
      await FirebaseFirestore.instance
          .collection('users')
          .doc(firebaseUser.uid)
          .set({
            'uid': firebaseUser.uid,
            'email': firebaseUser.email ?? '',
            'name': firebaseUser.displayName ?? '',
            'phone': firebaseUser.phoneNumber ?? '',
            'role': 'user',
            'verificationStatus': 'not_submitted',
            'agreementAccepted': false,
            'createdAt': FieldValue.serverTimestamp(),
          });
          
      debugPrint('[OK] [AuthWrapper] BULLETPROOF profile created successfully');
    } catch (e, stackTrace) {
      debugPrint('[ERROR] [AuthWrapper] BULLETPROOF profile creation failed: $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Decide which top-level screen to show based on user.role.
  /// BULLETPROOF routing with comprehensive debug logs
  /// STRICT ORDER (do not change):
  /// 1. IF role == "admin"      → AdminDashboardScreen (bypass all other checks)
  /// 2. ELSE (normal user flow):
  ///    - IF verificationStatus == "not_submitted"
  ///         → IdentityVerificationScreen (KYC)
  ///    - ELSE IF verificationStatus == "pending"
  ///         → _buildPendingScreen()
  ///    - ELSE IF verificationStatus == "rejected"
  ///         → _buildRejectedScreen()
  ///    - ELSE IF agreementAccepted != true
  ///         → AgreementConfirmationScreen
  ///    - ELSE
  ///         → MainAppScreen (user dashboard)
  Widget _buildScreenForUser(UserModel user) {
    debugPrint('[INFO] [AuthWrapper] BUILDING SCREEN FOR USER:');
    debugPrint('[INFO] [AuthWrapper] - UID: ${user.uid}');
    debugPrint('[INFO] [AuthWrapper] - Email: ${user.email}');
    debugPrint('[INFO] [AuthWrapper] - Role: ${user.role}');
    debugPrint('[INFO] [AuthWrapper] - Verification Status: ${user.verificationStatus}');
    debugPrint('[INFO] [AuthWrapper] - Agreement Accepted: ${user.agreementAccepted}');

    // ADMIN BYPASS (MUST BE FIRST)
    if (user.role == UserRole.admin) {
      debugPrint(
          '[INFO] [AuthWrapper] Admin detected (role == admin). Routing directly to AdminDashboardScreen and bypassing KYC/agreement.');
      return const AdminDashboardScreen();
    }

    // Defensive defaults for routing-critical fields:
    final VerificationStatus verificationStatus = user.verificationStatus;
    final bool agreementAccepted = user.agreementAccepted;

    debugPrint('[INFO] [AuthWrapper] NORMAL USER FLOW CHECKS:');
    debugPrint('[INFO] [AuthWrapper] - verificationStatus: $verificationStatus');
    debugPrint('[INFO] [AuthWrapper] - agreementAccepted: $agreementAccepted');

    // NORMAL USER FLOW
    // 1) KYC not submitted
    if (verificationStatus == VerificationStatus.not_submitted) {
      debugPrint('[INFO] [AuthWrapper] Routing to IdentityVerificationScreen (verificationStatus=$verificationStatus).');
      return const IdentityVerificationScreen();
    }

    // 2) KYC pending
    if (verificationStatus == VerificationStatus.pending) {
      debugPrint('[INFO] [AuthWrapper] Routing to PendingScreen (verificationStatus=$verificationStatus).');
      return _buildPendingScreen();
    }

    // 3) KYC rejected
    if (verificationStatus == VerificationStatus.rejected) {
      debugPrint('[INFO] [AuthWrapper] Routing to RejectedScreen (verificationStatus=$verificationStatus).');
      return _buildRejectedScreen();
    }

    // 4) Agreement gate
    if (!agreementAccepted) {
      debugPrint('[INFO] [AuthWrapper] Routing to AgreementConfirmationScreen (agreementAccepted=$agreementAccepted).');
      return const AgreementConfirmationScreen();
    }

    // 5) Fully onboarded user → main user dashboard
    debugPrint('[INFO] [AuthWrapper] Routing to MainAppScreen (role=user, verificationStatus=$verificationStatus, agreementAccepted=$agreementAccepted).');
    return const MainAppScreen();
  }

  Widget _buildPendingScreen() {
    return Scaffold(
      appBar: AppBar(title: const Text('Verification Pending')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.hourglass_empty, size: 64, color: Colors.orange),
              const SizedBox(height: 16),
              const Text(
                'Verification Pending',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              const Text(
                'Your documents are currently being reviewed by our team. You will be notified once your profile is approved.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: () {
                  FirebaseAuth.instance.signOut();
                },
                child: const Text('Log Out'),
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRejectedScreen() {
    return Scaffold(
      appBar: AppBar(title: const Text('Verification Rejected')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              const Text(
                'Verification Rejected',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              const Text(
                'Unfortunately, your verification was rejected. Please resubmit your documents.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: () {
                  // Route back to verification screen by modifying the state locally or updating Firestore
                  // For now, let's just let them log out or we could push to IdentityVerificationScreen
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (_) => const IdentityVerificationScreen()),
                  );
                },
                child: const Text('Resubmit Documents'),
              )
            ],
          ),
        ),
      ),
    );
  }

  /// Generic error scaffold used when we can't proceed automatically.
  /// This ensures we never show an endless spinner; the user always sees
  /// what went wrong and can retry or fall back safely.
  Widget _buildErrorScaffold({
    required String title,
    required String message,
    required VoidCallback onRetry,
    required Widget fallback,
  }) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 72, color: Colors.red),
                const SizedBox(height: 16),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  style: const TextStyle(fontSize: 14, color: Colors.black54),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => fallback),
                      (route) => false,
                    );
                  },
                  child: const Text('Back to start'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
