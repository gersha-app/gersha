import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/transaction_model.dart';
import 'firebase_service.dart';

/// Service to manage transactions in Firestore 'transactions' collection
/// Handles CRUD operations for transaction documents
class TransactionService {
  static const String _collectionName = 'transactions';

  /// Get Firestore reference to transactions collection
  static CollectionReference<Map<String, dynamic>> get _collection =>
      FirebaseService.firestore.collection(_collectionName);

  /// Create a new transaction (when item is received/rented)
  /// Returns the transaction ID (document ID in Firestore)
  static Future<String> createTransaction(TransactionModel transaction) async {
    try {
      // Use transactionId as document ID, or generate one if not provided
      final docId = transaction.transactionId.isNotEmpty
          ? transaction.transactionId
          : _collection.doc().id;

      // Create transaction data with the correct transactionId
      final transactionData = transaction.toJson();
      transactionData['transactionId'] = docId; // Ensure transactionId matches doc ID

      await _collection.doc(docId).set(transactionData);
      return docId;
    } catch (e) {
      throw Exception('Failed to create transaction: $e');
    }
  }

  /// Get transaction by ID
  static Future<TransactionModel?> getTransaction(String transactionId) async {
    try {
      final doc = await _collection.doc(transactionId).get();
      if (doc.exists) {
        final data = doc.data();
        if (data != null) {
          try {
            return TransactionModel.fromJson(data, doc.id);
          } catch (e) {
            // Invalid document data
            return null;
          }
        }
      }
      return null;
    } catch (e) {
      // Return null on error instead of throwing
      return null;
    }
  }

  /// Update transaction status
  static Future<void> updateTransactionStatus(
      String transactionId, TransactionStatus status) async {
    try {
      await _collection.doc(transactionId).update({
        'status': status.toString().split('.').last,
      });
    } catch (e) {
      throw Exception('Failed to update transaction status: $e');
    }
  }

  /// Update transaction end date
  static Future<void> updateTransactionEndDate(
      String transactionId, DateTime endDate) async {
    try {
      await _collection.doc(transactionId).update({
        'endDate': endDate.toIso8601String(),
      });
    } catch (e) {
      throw Exception('Failed to update transaction end date: $e');
    }
  }

  /// Get all transactions (for admin panel)
  static Stream<List<TransactionModel>> getAllTransactions() {
    try {
      return _collection
          .orderBy('startDate', descending: true)
          .snapshots()
          .map((snapshot) {
        return snapshot.docs
            .map((doc) {
              try {
                return TransactionModel.fromJson(doc.data(), doc.id);
              } catch (e) {
                return null;
              }
            })
            .where((transaction) => transaction != null)
            .cast<TransactionModel>()
            .toList();
      }).handleError((error) {
        return <TransactionModel>[];
      });
    } catch (e) {
      return Stream.value(<TransactionModel>[]);
    }
  }

  /// Get transactions by owner ID (items given/rented out)
  /// Note: Requires composite index on (ownerId, startDate)
  static Stream<List<TransactionModel>> getTransactionsByOwner(String ownerId) {
    try {
      return _collection
          .where('ownerId', isEqualTo: ownerId)
          .orderBy('startDate', descending: true)
          .snapshots()
          .map((snapshot) {
        return snapshot.docs
            .map((doc) {
              try {
                return TransactionModel.fromJson(doc.data(), doc.id);
              } catch (e) {
                return null;
              }
            })
            .where((transaction) => transaction != null)
            .cast<TransactionModel>()
            .toList();
      }).handleError((error) {
        // Return empty list if index is missing
        return <TransactionModel>[];
      });
    } catch (e) {
      return Stream.value(<TransactionModel>[]);
    }
  }

  /// Get transactions by receiver ID (items received/rented)
  /// Note: Requires composite index on (receiverId, startDate)
  static Stream<List<TransactionModel>> getTransactionsByReceiver(String receiverId) {
    try {
      return _collection
          .where('receiverId', isEqualTo: receiverId)
          .orderBy('startDate', descending: true)
          .snapshots()
          .map((snapshot) {
        return snapshot.docs
            .map((doc) {
              try {
                return TransactionModel.fromJson(doc.data(), doc.id);
              } catch (e) {
                return null;
              }
            })
            .where((transaction) => transaction != null)
            .cast<TransactionModel>()
            .toList();
      }).handleError((error) {
        // Return empty list if index is missing
        return <TransactionModel>[];
      });
    } catch (e) {
      return Stream.value(<TransactionModel>[]);
    }
  }

  /// Get transactions by listing ID
  /// Note: Requires composite index on (listingId, startDate)
  static Stream<List<TransactionModel>> getTransactionsByListing(String listingId) {
    try {
      return _collection
          .where('listingId', isEqualTo: listingId)
          .orderBy('startDate', descending: true)
          .snapshots()
          .map((snapshot) {
        return snapshot.docs
            .map((doc) {
              try {
                return TransactionModel.fromJson(doc.data(), doc.id);
              } catch (e) {
                return null;
              }
            })
            .where((transaction) => transaction != null)
            .cast<TransactionModel>()
            .toList();
      }).handleError((error) {
        return <TransactionModel>[];
      });
    } catch (e) {
      return Stream.value(<TransactionModel>[]);
    }
  }

  /// Get active transactions for a user (as owner or receiver)
  /// Note: Requires composite indexes for multiple where clauses
  static Future<List<TransactionModel>> getActiveTransactionsForUser(String userId) async {
    try {
      final ownerSnapshot = await _collection
          .where('ownerId', isEqualTo: userId)
          .where('status', isEqualTo: TransactionStatus.active.toString().split('.').last)
          .get();

      final receiverSnapshot = await _collection
          .where('receiverId', isEqualTo: userId)
          .where('status', isEqualTo: TransactionStatus.active.toString().split('.').last)
          .get();

      final transactions = <TransactionModel>[];
      
      // Add owner transactions
      transactions.addAll(
        ownerSnapshot.docs
            .map((doc) {
              try {
                return TransactionModel.fromJson(doc.data(), doc.id);
              } catch (e) {
                return null;
              }
            })
            .where((transaction) => transaction != null)
            .cast<TransactionModel>(),
      );
      
      // Add receiver transactions
      transactions.addAll(
        receiverSnapshot.docs
            .map((doc) {
              try {
                return TransactionModel.fromJson(doc.data(), doc.id);
              } catch (e) {
                return null;
              }
            })
            .where((transaction) => transaction != null)
            .cast<TransactionModel>(),
      );

      return transactions;
    } catch (e) {
      // Return empty list on error (e.g., missing index)
      return [];
    }
  }

  /// Get active transactions (for admin panel)
  static Stream<List<TransactionModel>> getActiveTransactions() {
    try {
      return _collection
          .where('status', isEqualTo: TransactionStatus.active.toString().split('.').last)
          .orderBy('startDate', descending: true)
          .snapshots()
          .map((snapshot) {
            return snapshot.docs
                .map((doc) {
                  try {
                    return TransactionModel.fromJson(doc.data(), doc.id);
                  } catch (e) {
                    debugPrint('[ERROR] [TransactionService] Invalid transaction document: ${doc.id}, error: $e');
                    return null;
                  }
                })
                .where((transaction) => transaction != null)
                .cast<TransactionModel>()
                .toList();
          })
          .handleError((error) {
            debugPrint('[ERROR] [TransactionService] Active transactions stream error: $error');
            return <TransactionModel>[];
          });
    } catch (e) {
      debugPrint('[ERROR] [TransactionService] Failed to create active transactions stream: $e');
      return Stream.value(<TransactionModel>[]);
    }
  }

  /// Get overdue transactions (for admin panel)
  static Stream<List<TransactionModel>> getOverdueTransactions() {
    try {
      final now = DateTime.now();
      return _collection
          .where('status', isEqualTo: TransactionStatus.active.toString().split('.').last)
          .where('type', isEqualTo: TransactionType.rental.toString().split('.').last)
          .orderBy('endDate', descending: false)
          .snapshots()
          .map((snapshot) {
            return snapshot.docs
                .map((doc) {
                  try {
                    final transaction = TransactionModel.fromJson(doc.data(), doc.id);
                    // Check if actually overdue
                    if (transaction.endDate != null && now.isAfter(transaction.endDate!)) {
                      return transaction;
                    }
                    return null;
                  } catch (e) {
                    debugPrint('[ERROR] [TransactionService] Invalid transaction document: ${doc.id}, error: $e');
                    return null;
                  }
                })
                .where((transaction) => transaction != null)
                .cast<TransactionModel>()
                .toList();
          })
          .handleError((error) {
            debugPrint('[ERROR] [TransactionService] Overdue transactions stream error: $error');
            return <TransactionModel>[];
          });
    } catch (e) {
      debugPrint('[ERROR] [TransactionService] Failed to create overdue transactions stream: $e');
      return Stream.value(<TransactionModel>[]);
    }
  }

  /// Update transaction status with completed timestamp
  static Future<void> updateTransactionStatusWithTimestamp(
    String transactionId, 
    TransactionStatus status
  ) async {
    try {
      debugPrint('[INFO] [TransactionService] Updating transaction status: $transactionId to $status');
      
      final updateData = <String, dynamic>{
        'status': status.toString().split('.').last,
      };

      // Add completed timestamp when marking as completed
      if (status == TransactionStatus.completed) {
        updateData['completedAt'] = DateTime.now().toIso8601String();
      }

      await _collection.doc(transactionId).update(updateData);
      debugPrint('[OK] [TransactionService] Transaction status updated successfully');
    } catch (e) {
      debugPrint('[ERROR] [TransactionService] Failed to update transaction status: $e');
      throw Exception('Failed to update transaction status: $e');
    }
  }

  /// Mark transaction as received confirmed
  static Future<void> markAsReceivedConfirmed(String transactionId) async {
    try {
      debugPrint('[INFO] [TransactionService] Marking transaction as received: $transactionId');
      
      await _collection.doc(transactionId).update({
        'receivedConfirmed': true,
      });
      debugPrint('[OK] [TransactionService] Transaction marked as received successfully');
    } catch (e) {
      debugPrint('[ERROR] [TransactionService] Failed to mark transaction as received: $e');
      throw Exception('Failed to mark transaction as received: $e');
    }
  }

  /// Update overdue transactions (should be called periodically)
  static Future<void> updateOverdueTransactions() async {
    try {
      debugPrint('[INFO] [TransactionService] Checking for overdue transactions');
      
      final now = DateTime.now();
      final snapshot = await _collection
          .where('status', isEqualTo: TransactionStatus.active.toString().split('.').last)
          .where('type', isEqualTo: TransactionType.rental.toString().split('.').last)
          .get();

      final batch = FirebaseService.firestore.batch();
      int updatedCount = 0;

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final endDateStr = data['endDate'] as String?;
        
        if (endDateStr != null) {
          final endDate = DateTime.tryParse(endDateStr);
          if (endDate != null && now.isAfter(endDate)) {
            // Mark as overdue
            batch.update(doc.reference, {
              'status': TransactionStatus.overdue.toString().split('.').last,
            });
            updatedCount++;
          }
        }
      }

      if (updatedCount > 0) {
        await batch.commit();
        debugPrint('[OK] [TransactionService] Updated $updatedCount overdue transactions');
      } else {
        debugPrint('[INFO] [TransactionService] No overdue transactions found');
      }
    } catch (e) {
      debugPrint('[ERROR] [TransactionService] Failed to update overdue transactions: $e');
      throw Exception('Failed to update overdue transactions: $e');
    }
  }

  /// Delete transaction (admin only)
  static Future<void> deleteTransaction(String transactionId) async {
    try {
      debugPrint('[INFO] [TransactionService] Deleting transaction: $transactionId');
      await _collection.doc(transactionId).delete();
      debugPrint('[OK] [TransactionService] Transaction deleted successfully');
    } catch (e) {
      debugPrint('[ERROR] [TransactionService] Failed to delete transaction: $e');
      throw Exception('Failed to delete transaction: $e');
    }
  }
}
