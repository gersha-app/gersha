/// Transaction model for tracking donations and rentals
/// Fields: transactionId, listingId, ownerId, receiverId, type, amount, duration, startDate, endDate, status, receivedConfirmed, createdAt, completedAt
class TransactionModel {
  final String transactionId; // Unique transaction ID
  final String listingId; // ID of listing/item
  final String ownerId; // Firebase Auth UID of item owner
  final String receiverId; // Firebase Auth UID of receiver/renter
  final TransactionType type; // 'donation' or 'rental'
  final double amount; // In INR, 0 for donations
  final int duration; // Duration in days
  final DateTime startDate; // When transaction started
  final DateTime? endDate; // When transaction ended (return date for rentals)
  final TransactionStatus status; // 'active', 'completed', 'cancelled', 'overdue'
  final bool receivedConfirmed; // Whether receiver confirmed receiving the item
  final DateTime createdAt; // When transaction was created
  final DateTime? completedAt; // When transaction was completed

  TransactionModel({
    required this.transactionId,
    required this.listingId,
    required this.ownerId,
    required this.receiverId,
    required this.type,
    this.amount = 0.0,
    required this.duration,
    required this.startDate,
    this.endDate,
    this.status = TransactionStatus.active,
    this.receivedConfirmed = false,
    required this.createdAt,
    this.completedAt,
  });

  /// Convert TransactionModel to Map for Firestore storage
  Map<String, dynamic> toJson() {
    return {
      'transactionId': transactionId,
      'listingId': listingId,
      'ownerId': ownerId,
      'receiverId': receiverId,
      'type': type.toString().split('.').last,
      'amount': amount,
      'duration': duration,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate?.toIso8601String(),
      'status': status.toString().split('.').last,
      'receivedConfirmed': receivedConfirmed,
      'createdAt': createdAt.toIso8601String(),
      'completedAt': completedAt?.toIso8601String(),
    };
  }

  /// Create TransactionModel from Firestore document
  factory TransactionModel.fromJson(Map<String, dynamic> json, String documentId) {
    return TransactionModel(
      transactionId: json['transactionId'] as String? ?? documentId,
      listingId: json['listingId'] as String? ?? '',
      ownerId: json['ownerId'] as String? ?? '',
      receiverId: json['receiverId'] as String? ?? '',
      type: TransactionType.values.firstWhere(
        (e) => e.toString().split('.').last == (json['type'] as String? ?? 'donation'),
        orElse: () => TransactionType.donation,
      ),
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      duration: json['duration'] as int? ?? 0,
      startDate: json['startDate'] != null
          ? DateTime.tryParse(json['startDate'] as String) ?? DateTime.now()
          : DateTime.now(),
      endDate: json['endDate'] != null
          ? DateTime.tryParse(json['endDate'] as String)
          : null,
      status: TransactionStatus.values.firstWhere(
        (e) => e.toString().split('.').last == (json['status'] as String? ?? 'active'),
        orElse: () => TransactionStatus.active,
      ),
      receivedConfirmed: json['receivedConfirmed'] as bool? ?? false,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String) ?? DateTime.now()
          : DateTime.now(),
      completedAt: json['completedAt'] != null
          ? DateTime.tryParse(json['completedAt'] as String)
          : null,
    );
  }

  /// Create a copy with updated fields
  TransactionModel copyWith({
    String? transactionId,
    String? listingId,
    String? ownerId,
    String? receiverId,
    TransactionType? type,
    double? amount,
    int? duration,
    DateTime? startDate,
    DateTime? endDate,
    TransactionStatus? status,
    bool? receivedConfirmed,
    DateTime? createdAt,
    DateTime? completedAt,
  }) {
    return TransactionModel(
      transactionId: transactionId ?? this.transactionId,
      listingId: listingId ?? this.listingId,
      ownerId: ownerId ?? this.ownerId,
      receiverId: receiverId ?? this.receiverId,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      duration: duration ?? this.duration,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      status: status ?? this.status,
      receivedConfirmed: receivedConfirmed ?? this.receivedConfirmed,
      createdAt: createdAt ?? this.createdAt,
      completedAt: completedAt ?? this.completedAt,
    );
  }

  /// Check if transaction is overdue (for rentals)
  bool get isOverdue {
    if (type == TransactionType.donation) return false;
    if (endDate == null) return false;
    return DateTime.now().isAfter(endDate!) && status == TransactionStatus.active;
  }

  /// Check if transaction is active
  bool get isActive => status == TransactionStatus.active;

  /// Check if transaction is completed
  bool get isCompleted => status == TransactionStatus.completed;

  /// Get duration in days (for rentals)
  int get durationInDays => endDate?.difference(startDate).inDays ?? 0;
}

/// Transaction type enum
enum TransactionType {
  donation, // Free donation
  rental, // Rental transaction
}

/// Transaction status enum
enum TransactionStatus {
  active, // Transaction is active
  completed, // Transaction completed
  cancelled, // Transaction cancelled
  overdue, // Transaction is overdue (for rentals)
}
