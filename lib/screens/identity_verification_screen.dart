import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import 'agreement_confirmation_screen.dart';

/// BULLETPROOF identity verification screen
/// Uses FirebaseAuth.instance.currentUser directly - NO provider dependencies
/// Auto self-healing for missing user documents
/// Direct Firestore access: users/{uid} - NO where queries
class IdentityVerificationScreen extends StatefulWidget {
  const IdentityVerificationScreen({super.key});

  @override
  State<IdentityVerificationScreen> createState() => _IdentityVerificationScreenState();
}

class _IdentityVerificationScreenState extends State<IdentityVerificationScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isIndianUser = true; // Default to Indian user
  String? _selectedDocumentType;
  final _documentNumberController = TextEditingController();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // Set default document type based on nationality
    _selectedDocumentType = _isIndianUser ? 'aadhaar' : 'passport';
  }

  @override
  void dispose() {
    _documentNumberController.dispose();
    super.dispose();
  }

  /// Mask document number - show only last 4 digits
  /// Example: "1234-5678-9012" -> "****-****-9012"
  String _maskDocumentNumber(String documentNumber) {
    if (documentNumber.length <= 4) {
      return documentNumber; // If too short, return as is
    }
    final last4 = documentNumber.substring(documentNumber.length - 4);
    return '****$last4';
  }

  /// BULLETPROOF: Handle verification submission with immediate navigation
  /// Uses FirebaseAuth.instance.currentUser directly - NO provider dependencies
  /// Auto self-healing for missing user documents
  /// Direct Firestore access: users/{uid} - NO where queries
  /// IMMEDIATE NAVIGATION after successful verification
  Future<void> _handleVerification() async {
    if (_formKey.currentState!.validate() && _selectedDocumentType != null) {
      setState(() {
        _isLoading = true;
      });

      try {
        debugPrint('[INFO] [IdentityVerification] BULLETPROOF verification starting');
        
        // BULLETPROOF: Get current user directly from Firebase Auth
        final user = FirebaseAuth.instance.currentUser;
        if (user == null) {
          debugPrint('[ERROR] [IdentityVerification] No authenticated user found');
          throw Exception("No authenticated user");
        }
        
        debugPrint('[INFO] [IdentityVerification] Authenticated user: ${user.uid}, email: ${user.email}');
        final uid = user.uid;

        // BULLETPROOF: Auto self-healing - ensure user document exists
        await _ensureUserDocumentExists(uid, user);

        // Mask the document number (store only last few digits)
        final maskedNumber = _maskDocumentNumber(_documentNumberController.text.trim());
        debugPrint('[INFO] [IdentityVerification] Updating verification with masked number: $maskedNumber');

        // BULLETPROOF: Direct Firestore access: users/{uid} - NO where queries
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .update({
              'verificationStatus': VerificationStatus.pending.toString().split('.').last,
              'verificationDocumentType': _selectedDocumentType!,
              'verificationDocumentNumber': maskedNumber,
            });

        debugPrint('[OK] [IdentityVerification] Verification updated successfully');

        // CRITICAL: Immediately refresh and navigate
        await _verifyIdentityAndNavigate(uid);

      } catch (e, stackTrace) {
        debugPrint('[ERROR] [IdentityVerification] Verification failed: $e');
        debugPrint('Stack trace: $stackTrace');
        
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Verification failed: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  /// BULLETPROOF: Verify identity and navigate immediately
  /// Ensures navigation happens without app restart
  Future<void> _verifyIdentityAndNavigate(String uid) async {
    try {
      debugPrint('[INFO] [IdentityVerification] REFRESHING user document for navigation');
      
      // Immediately fetch updated document
      final updatedDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();

      if (!updatedDoc.exists) {
        debugPrint('[ERROR] [IdentityVerification] Updated document not found');
        throw Exception('Updated document not found');
      }

      final userData = updatedDoc.data()!;
      debugPrint('[INFO] [IdentityVerification] USER DOC DATA: $userData');
      
      final verificationStatus = userData['verificationStatus'] as String?;
      debugPrint('[INFO] [IdentityVerification] VERIFICATION STATUS: $verificationStatus');

      if (verificationStatus == 'pending' && mounted) {
        debugPrint('[INFO] [IdentityVerification] NAVIGATING TO AGREEMENT SCREEN');
        
        // IMMEDIATE NAVIGATION - no reliance on AuthWrapper
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const AgreementConfirmationScreen()),
        );
      } else {
        debugPrint('[ERROR] [IdentityVerification] Verification status not updated: $verificationStatus');
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Verification update failed. Please try again.'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e, stackTrace) {
      debugPrint('[ERROR] [IdentityVerification] Navigation failed: $e');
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

  /// BULLETPROOF: Auto self-healing - ensure user document exists
  /// Direct Firestore access: users/{uid} - NO where queries
  Future<void> _ensureUserDocumentExists(String uid, User firebaseUser) async {
    debugPrint('[INFO] [IdentityVerification] Ensuring user document exists for UID: $uid');
    
    try {
      // DIRECT ACCESS: users/{uid} - NO where queries
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();
      
      if (!userDoc.exists) {
        debugPrint('[WARN] [IdentityVerification] User document missing. AUTO-HEALING - creating profile.');
        
        // Create minimal user document automatically
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .set({
              'uid': uid,
              'email': firebaseUser.email ?? '',
              'name': firebaseUser.displayName ?? '',
              'phone': firebaseUser.phoneNumber ?? '',
              'role': 'user',
              'verificationStatus': VerificationStatus.not_submitted.toString().split('.').last,
              'agreementAccepted': false,
              'createdAt': FieldValue.serverTimestamp(),
            });
            
        debugPrint('[OK] [IdentityVerification] User profile created via auto-healing');
      } else {
        debugPrint('[INFO] [IdentityVerification] User document exists');
      }
    } catch (e, stackTrace) {
      debugPrint('[ERROR] [IdentityVerification] Auto-healing failed: $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Identity Verification'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Info card
                Card(
                  color: Colors.blue[50],
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline, color: Colors.blue[700]),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Please verify your identity to list items on GERSHA. Only the last few digits of your document will be stored for security.',
                            style: TextStyle(
                              color: Colors.blue[900],
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                
                // Nationality selection
                Text(
                  'Are you an Indian user?',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: true, label: Text('Indian'), icon: Icon(Icons.flag)),
                    ButtonSegment(value: false, label: Text('Overseas'), icon: Icon(Icons.public)),
                  ],
                  selected: {_isIndianUser},
                  onSelectionChanged: (Set<bool> newSelection) {
                    setState(() {
                      _isIndianUser = newSelection.first;
                      // Reset document type based on nationality
                      _selectedDocumentType = _isIndianUser ? 'aadhaar' : 'passport';
                    });
                  },
                ),
                const SizedBox(height: 32),
                
                // Document type selection
                Text(
                  _isIndianUser
                      ? 'Select Document Type *'
                      : 'Document Type',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                if (_isIndianUser) ...[
                  // Indian document options: Aadhaar OR Driving License
                  RadioListTile<String>(
                    title: const Text('Aadhaar Number'),
                    subtitle: const Text('12-digit Aadhaar number'),
                    value: 'aadhaar',
                    groupValue: _selectedDocumentType,
                    onChanged: (value) {
                      setState(() {
                        _selectedDocumentType = value;
                      });
                    },
                  ),
                  RadioListTile<String>(
                    title: const Text('Driving License'),
                    subtitle: const Text('Driving License number'),
                    value: 'driving_license',
                    groupValue: _selectedDocumentType,
                    onChanged: (value) {
                      setState(() {
                        _selectedDocumentType = value;
                      });
                    },
                  ),
                ] else ...[
                  // Overseas document option: Passport
                  RadioListTile<String>(
                    title: const Text('Passport Number'),
                    subtitle: const Text('Passport number'),
                    value: 'passport',
                    groupValue: _selectedDocumentType,
                    onChanged: (value) {
                      setState(() {
                        _selectedDocumentType = value;
                      });
                    },
                  ),
                ],
                const SizedBox(height: 24),
                
                // Document number field
                TextFormField(
                  controller: _documentNumberController,
                  decoration: InputDecoration(
                    labelText: _isIndianUser
                        ? (_selectedDocumentType == 'aadhaar'
                            ? 'Aadhaar Number'
                            : 'Driving License Number')
                        : 'Passport Number',
                    hintText: _isIndianUser
                        ? (_selectedDocumentType == 'aadhaar'
                            ? '1234-5678-9012'
                            : 'DL-XX-YYYY-1234567')
                        : 'A1234567',
                    prefixIcon: const Icon(Icons.badge),
                    border: const OutlineInputBorder(),
                    helperText: 'Only last 4 digits will be stored for security',
                  ),
                  keyboardType: TextInputType.text,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter document number';
                    }
                    // Basic validation
                    if (_selectedDocumentType == 'aadhaar' && value.replaceAll('-', '').length != 12) {
                      return 'Aadhaar number must be 12 digits';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 32),
                
                // Submit button
                ElevatedButton(
                  onPressed: _isLoading ? null : _handleVerification,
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
                          'Verify Identity',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                ),
                const SizedBox(height: 16),
                
                // Privacy note
                Text(
                  'Your document information is stored securely. Only the last 4 digits are saved for verification purposes and will not be shared with other users.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
