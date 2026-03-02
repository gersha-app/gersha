import 'package:cloud_firestore/cloud_firestore.dart';

/// User model to store user information in Firestore
///
/// Firestore-backed fields relevant for routing/onboarding:
/// - role: "admin" | "user"            (defaults to "user")
/// - verificationStatus: "not_submitted" | "pending" | "approved" | "rejected" (defaults to "not_submitted")
/// - agreementAccepted: true | false   (defaults to false)
class UserModel {
  final String uid; // Firebase Auth UID
  final String? name;
  final String? email;
  final String? phone; // Phone number (alternative to email)
  final UserRole role; // 'user' or 'admin'
  final String address; // Initially empty, can be updated later
  final VerificationStatus verificationStatus; // 'pending', 'verified', 'rejected'
  final String? verificationDocumentType; // 'aadhaar', 'driving_license', 'passport'
  final String? verificationDocumentNumber; // Masked (last few digits only)
  final bool agreementAccepted; // Digital agreement acceptance
  final String? avatarUrl; // Avatar image URL
  final DateTime createdAt;

  UserModel({
    required this.uid,
    this.name,
    this.email,
    this.phone,
    this.role = UserRole.user,
    this.address = '',
    this.verificationStatus = VerificationStatus.not_submitted,
    this.verificationDocumentType,
    this.verificationDocumentNumber,
    this.agreementAccepted = false,
    this.avatarUrl,
    required this.createdAt,
  });

  /// Convert UserModel to Map for Firestore storage
  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'phone': phone,
      'role': role.toString().split('.').last, // 'user' or 'admin'
      'address': address,
      'verificationStatus': verificationStatus.toString().split('.').last,
      'verificationDocumentType': verificationDocumentType,
      'verificationDocumentNumber': verificationDocumentNumber,
      'agreementAccepted': agreementAccepted,
      'avatarUrl': avatarUrl,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  /// Create UserModel from Firestore document
  factory UserModel.fromJson(Map<String, dynamic> json, String documentId) {
    DateTime createdAt;

    final rawCreatedAt = json['createdAt'];

    if (rawCreatedAt is Timestamp) {
      createdAt = rawCreatedAt.toDate();
    } else if (rawCreatedAt is String) {
      createdAt = DateTime.tryParse(rawCreatedAt) ?? DateTime.now();
    } else {
      createdAt = DateTime.now();
    }

    return UserModel(
      uid: json['uid'] as String? ?? documentId,
      name: json['name'] as String?,
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      role: UserRole.values.firstWhere(
            (e) => e.toString().split('.').last ==
            (json['role'] as String? ?? 'user'),
        orElse: () => UserRole.user,
      ),
      address: json['address'] as String? ?? '',
      verificationStatus: VerificationStatus.values.firstWhere(
            (e) => e.toString().split('.').last ==
            (json['verificationStatus'] as String? ?? 'not_submitted'),
        orElse: () => VerificationStatus.not_submitted,
      ),
      verificationDocumentType: json['verificationDocumentType'] as String?,
      verificationDocumentNumber: json['verificationDocumentNumber'] as String?,
      agreementAccepted: json['agreementAccepted'] as bool? ?? false,
      avatarUrl: json['avatarUrl'] as String?,
      createdAt: createdAt,
    );
  }
  /// Create a copy with updated fields
  UserModel copyWith({
    String? uid,
    String? name,
    String? email,
    String? phone,
    UserRole? role,
    String? address,
    VerificationStatus? verificationStatus,
    String? verificationDocumentType,
    String? verificationDocumentNumber,
    bool? agreementAccepted,
    String? avatarUrl,
    DateTime? createdAt,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      address: address ?? this.address,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      verificationDocumentType: verificationDocumentType ?? this.verificationDocumentType,
      verificationDocumentNumber: verificationDocumentNumber ?? this.verificationDocumentNumber,
      agreementAccepted: agreementAccepted ?? this.agreementAccepted,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// Check if user is verified (verification completed and agreement accepted)
  bool get isVerified => 
      verificationStatus == VerificationStatus.approved && agreementAccepted;
}

/// User roles enum
enum UserRole {
  user, // Normal user
  admin, // Admin user
}

/// Verification status enum
enum VerificationStatus {
  not_submitted, // User has not submitted KYC details
  pending, // Submitted, pending admin approval
  approved, // Verification completed and approved
  rejected, // Verification rejected
}
