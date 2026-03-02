import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';
import 'login_screen.dart';
import 'main_app_screen.dart';
import '../admin/admin_dashboard_screen.dart';
import 'splash_screen.dart';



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

        // Fetch the Firestore user document ONCE for this UID
        return FutureBuilder<UserModel?>(
          future: _fetchUserBulletproof(firebaseUser),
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
            if (user == null) {
              debugPrint('[ERROR] [AuthWrapper] Null user returned from fetch');
              return _buildErrorScaffold(
                title: 'Profile Missing',
                message: 'We could not find your profile information. Please sign up again or contact support.',
                onRetry: () {
                  setState(() {
                    _cachedUser = null;
                    _cachedUserUid = null;
                  });
                },
                fallback: const LoginScreen(),
              );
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

  /// BULLETPROOF: Fetch existing user document.
  /// Uses DIRECT Firestore access: users/{uid} - NO where queries.
  Future<UserModel?> _fetchUserBulletproof(User firebaseUser) async {
    debugPrint('[INFO] [AuthWrapper] BULLETPROOF fetch for UID: ${firebaseUser.uid}');
    
    try {
      // DIRECT ACCESS: users/{uid} - NO where queries
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(firebaseUser.uid)
          .get();
      
      debugPrint('[INFO] [AuthWrapper] Document exists: ${userDoc.exists} for UID: ${firebaseUser.uid}');

      if (!userDoc.exists) {
        debugPrint('[WARN] [AuthWrapper] User document missing. Auto-creating profile.');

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

        final newDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(firebaseUser.uid)
            .get();

        return UserModel.fromJson(newDoc.data()!, firebaseUser.uid);
      }

      // Document exists - parse and return
      debugPrint('[OK] [AuthWrapper] User document found');
      return UserModel.fromJson(userDoc.data()!, firebaseUser.uid);
      
    } catch (e, stackTrace) {
      debugPrint('[ERROR] [AuthWrapper] BULLETPROOF fetch failed: $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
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

  /// Route user to the correct top-level screen.
  /// SIMPLE ROUTING:
  /// 1. IF role == "admin"  → AdminDashboardScreen
  /// 2. ELSE                → MainAppScreen (KYC/agreement handled in-app)
  Widget _buildScreenForUser(UserModel user) {
    debugPrint('[INFO] [AuthWrapper] BUILDING SCREEN FOR USER:');
    debugPrint('[INFO] [AuthWrapper] - UID: ${user.uid}');
    debugPrint('[INFO] [AuthWrapper] - Email: ${user.email}');
    debugPrint('[INFO] [AuthWrapper] - Role: ${user.role}');

    // Admin → admin dashboard
    if (user.role == UserRole.admin) {
      debugPrint('[INFO] [AuthWrapper] Admin detected. Routing to AdminDashboardScreen.');
      return const AdminDashboardScreen();
    }

    // All other authenticated users → main app (transactions gated in-place)
    debugPrint('[INFO] [AuthWrapper] Routing to MainAppScreen.');
    return const MainAppScreen();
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
