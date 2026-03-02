import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';
import 'firebase_service.dart';

class SupportService {
  static final FirebaseFirestore _firestore = FirebaseService.firestore;
  static const String supportEmail = "gersha.app@gmail.com";

  /// Send an email using the device's default mail client via url_launcher
  static Future<void> sendEmail({
    String subject = "GERSHA Support Request",
    String body = "Name:\nUser ID:\nIssue Description:\n",
  }) async {
    final String encodedSubject = Uri.encodeComponent(subject);
    final String encodedBody = Uri.encodeComponent(body);
    final Uri emailUri = Uri.parse("mailto:$supportEmail?subject=$encodedSubject&body=$encodedBody");

    if (await canLaunchUrl(emailUri)) {
      await launchUrl(emailUri, mode: LaunchMode.externalApplication);
    } else {
      throw Exception("Could not open email client.");
    }
  }

  /// Submit a support request form directly into Firestore
  static Future<void> submitSupportRequest({
    required String uid,
    required String email,
    required String subject,
    required String message,
  }) async {
    try {
      await _firestore.collection('support_requests').add({
        'uid': uid,
        'email': email,
        'subject': subject,
        'message': message,
        'status': 'open',
        'createdAt': FieldValue.serverTimestamp(),
      });
      debugPrint('[OK] [SupportService] Support request submitted');
    } catch (e) {
      debugPrint('[ERROR] [SupportService] Failed to submit support request: $e');
      throw Exception("Failed to submit support request.");
    }
  }

  // ==== STATIC CONTENT FOR HELP & SUPPORT ==== //

  static final List<Map<String, String>> faqs = [
    {
      "question": "How does donation work?",
      "answer": "You can post an item you want to donate. Other users can request to claim it. Once you approve a request, the user will arrange a pickup or you can coordinate the delivery."
    },
    {
      "question": "How does renting work?",
      "answer": "List an item for rent with your expected daily, weekly, or monthly rate. Renters will submit a rental request. Upon approval, payment terms and duration are handled through the transaction flow."
    },
    {
      "question": "How do I report a user?",
      "answer": "Navigate to the user's profile or item listing, tap the three dots in the top right corner, and select 'Report'. Our team will review the issue promptly."
    },
    {
      "question": "How do I delete my account?",
      "answer": "Go to User Settings > Privacy > Delete Account. You will be prompted to re-enter your password to confirm the deletion. This action is irreversible."
    },
  ];

  static const String termsOfService = """
Last Updated: March 2026

1. Acceptance of Terms
By accessing and using the GERSHA application, you accept and agree to be bound by the terms and provisions of this agreement.

2. User Obligations
You are required to provide accurate and complete information when creating your profile. You are responsible for all activities that occur under your account.

3. Unlawful Activity
You agree not to use the GERSHA platform for any unlawful purpose. We reserve the right to terminate accounts that violate our policies.

4. Listing Rules
All items posted for rent or donation must be legal, safe, and accurately described. We hold no liability for the condition of items exchanged between users.
""";

  static const String privacyPolicy = """
Last Updated: March 2026

1. Information We Collect
We collect information that you manually provide us, such as your name, email, phone number, and address, as well as data regarding your transactions within the app.

2. How We Use Information
We use your information to facilitate transactions between users, improve our services, and verify your identity in accordance with our KYC guidelines.

3. Sharing Information
We do not sell your personal information to third parties. We may share necessary information with other users only to facilitate a confirmed transaction.

4. Data Security
We implement reasonable security measures to protect your personal information, though no method of transmission over the internet is 100% secure.
""";

  static const String disclaimer = """
Last Updated: March 2026

GERSHA is a platform that connects users for renting and donating items. We act exclusively as a facilitator.

We do not guarantee the quality, safety, or legality of the items advertised, the truth or accuracy of user listings, or the ability of users to successfully complete transactions. Use the platform at your own risk. Always exercise caution when meeting strangers for exchanges.
""";
}
