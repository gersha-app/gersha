import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'main_app_screen.dart';

/// BULLETPROOF agreement confirmation screen
/// Uses FirebaseAuth.instance.currentUser directly - NO provider dependencies
/// Direct Firestore access: users/{uid} - NO where queries
class AgreementConfirmationScreen extends StatefulWidget {
  const AgreementConfirmationScreen({super.key});

  @override
  State<AgreementConfirmationScreen> createState() => _AgreementConfirmationScreenState();
}

class _AgreementConfirmationScreenState extends State<AgreementConfirmationScreen> {
  bool _hasAgreed = false;
  bool _isLoading = false;

  /// BULLETPROOF: Handle agreement confirmation with immediate navigation
  /// Uses FirebaseAuth.instance.currentUser directly - NO provider dependencies
  /// Direct Firestore access: users/{uid} - NO where queries
  /// IMMEDIATE NAVIGATION after successful confirmation
  Future<void> _handleConfirm() async {
    if (!_hasAgreed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please accept agreement to continue'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      debugPrint('[INFO] [AgreementConfirmation] BULLETPROOF agreement confirmation starting');
      
      // BULLETPROOF: Get current user directly from Firebase Auth
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        debugPrint('[ERROR] [AgreementConfirmation] No authenticated user found');
        throw Exception("No authenticated user");
      }
      
      debugPrint('[INFO] [AgreementConfirmation] Authenticated user: ${user.uid}, email: ${user.email}');
      final uid = user.uid;

      // BULLETPROOF: Direct Firestore access: users/{uid} - NO where queries
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .update({
            'agreementAccepted': true,
          });

      debugPrint('[OK] [AgreementConfirmation] Agreement confirmed successfully');

      // CRITICAL: Immediately refresh and navigate
      await _confirmAgreementAndNavigate(uid);

    } catch (e, stackTrace) {
      debugPrint('[ERROR] [AgreementConfirmation] Agreement confirmation failed: $e');
      debugPrint('Stack trace: $stackTrace');
      
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to confirm agreement: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// BULLETPROOF: Confirm agreement and navigate immediately
  /// Ensures navigation happens without app restart
  Future<void> _confirmAgreementAndNavigate(String uid) async {
    try {
      debugPrint('[INFO] [AgreementConfirmation] REFRESHING user document for navigation');
      
      // Immediately fetch updated document
      final updatedDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();

      if (!updatedDoc.exists) {
        debugPrint('[ERROR] [AgreementConfirmation] Updated document not found');
        throw Exception('Updated document not found');
      }

      final userData = updatedDoc.data()!;
      debugPrint('[INFO] [AgreementConfirmation] USER DOC DATA: $userData');
      
      final agreementAccepted = userData['agreementAccepted'] as bool?;
      debugPrint('[INFO] [AgreementConfirmation] AGREEMENT ACCEPTED: $agreementAccepted');

      if (agreementAccepted == true && mounted) {
        debugPrint('[INFO] [AgreementConfirmation] NAVIGATING TO MAIN APP SCREEN');
        
        // IMMEDIATE NAVIGATION - no reliance on AuthWrapper
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const MainAppScreen()),
        );
      } else {
        debugPrint('[ERROR] [AgreementConfirmation] Agreement not updated: $agreementAccepted');
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Agreement update failed. Please try again.'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e, stackTrace) {
      debugPrint('[ERROR] [AgreementConfirmation] Navigation failed: $e');
      debugPrint('Stack trace: $stackTrace');
      
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Navigation failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('User Agreement'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Success icon
              Icon(
                Icons.check_circle,
                size: 80,
                color: Colors.green,
              ),
              const SizedBox(height: 16),
              
              // Title
              Text(
                'Identity Verified!',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
              ),
              const SizedBox(height: 32),
              
              // Agreement card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'GERSHA User Agreement',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 16),
                      
                      // Agreement terms
                      _buildAgreementPoint(
                        'I agree to list items accurately and honestly.',
                      ),
                      _buildAgreementPoint(
                        'I will maintain items in good condition for rentals.',
                      ),
                      _buildAgreementPoint(
                        'I understand that donations are always free and rentals may have charges (in INR).',
                      ),
                      _buildAgreementPoint(
                        'I will respect other users and use the platform responsibly.',
                      ),
                      _buildAgreementPoint(
                        'I understand that GERSHA is a peer-to-peer platform for donations and rentals in India.',
                      ),
                      _buildAgreementPoint(
                        'I agree to comply with all applicable laws and regulations.',
                      ),
                      const SizedBox(height: 16),
                      
                      // Checkbox for agreement
                      CheckboxListTile(
                        title: const Text(
                          'I accept the terms and conditions',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        value: _hasAgreed,
                        onChanged: _isLoading
                            ? null
                            : (value) {
                                setState(() {
                                  _hasAgreed = value ?? false;
                                });
                              },
                        controlAffinity: ListTileControlAffinity.leading,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),
              
              // Confirm button
              ElevatedButton(
                onPressed: _isLoading ? null : _handleConfirm,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text(
                        'Confirm & Continue',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Helper widget to build agreement points
  Widget _buildAgreementPoint(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.check_circle_outline, size: 20, color: Colors.green[700]),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
