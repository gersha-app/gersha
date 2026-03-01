import 'package:flutter/foundation.dart';
import '../models/user_model.dart';
import '../models/transaction_model.dart';
import '../admin/admin_service.dart';
import '../services/transaction_service.dart';

/// Admin provider for managing admin state and operations
/// Separates admin logic from UI components
class AdminProvider with ChangeNotifier {
  bool _isLoading = false;
  String? _errorMessage;
  List<UserModel> _users = [];
  List<TransactionModel> _transactions = [];
  List<TransactionModel> _activeTransactions = [];
  List<TransactionModel> _overdueTransactions = [];

  // Getters
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<UserModel> get users => _users;
  List<TransactionModel> get transactions => _transactions;
  List<TransactionModel> get activeTransactions => _activeTransactions;
  List<TransactionModel> get overdueTransactions => _overdueTransactions;

  /// Get pending users count
  int get pendingUsersCount => 
      _users.where((user) => user.verificationStatus == VerificationStatus.pending).length;

  /// Get active transactions count
  int get activeTransactionsCount => _activeTransactions.length;

  /// Get overdue transactions count
  int get overdueTransactionsCount => _overdueTransactions.length;

  /// Clear error message
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// Set loading state
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  /// Set error message
  void _setError(String? error) {
    _errorMessage = error;
    notifyListeners();
  }

  /// Load all users
  Future<void> loadUsers() async {
    try {
      _setLoading(true);
      _setError(null);

      final users = await AdminService.getAllUsers().first;
      _users = users;
      
      debugPrint('[OK] [AdminProvider] Loaded ${_users.length} users');
      notifyListeners();
    } catch (e) {
      debugPrint('[ERROR] [AdminProvider] Failed to load users: $e');
      _setError('Failed to load users: $e');
    } finally {
      _setLoading(false);
    }
  }

  /// Load all transactions
  Future<void> loadTransactions() async {
    try {
      _setLoading(true);
      _setError(null);

      final transactions = await TransactionService.getAllTransactions().first;
      _transactions = transactions;
      
      debugPrint('[OK] [AdminProvider] Loaded ${_transactions.length} transactions');
      notifyListeners();
    } catch (e) {
      debugPrint('[ERROR] [AdminProvider] Failed to load transactions: $e');
      _setError('Failed to load transactions: $e');
    } finally {
      _setLoading(false);
    }
  }

  /// Load active transactions
  Future<void> loadActiveTransactions() async {
    try {
      _setLoading(true);
      _setError(null);

      final transactions = await TransactionService.getActiveTransactions().first;
      _activeTransactions = transactions;
      
      debugPrint('[OK] [AdminProvider] Loaded ${_activeTransactions.length} active transactions');
      notifyListeners();
    } catch (e) {
      debugPrint('[ERROR] [AdminProvider] Failed to load active transactions: $e');
      _setError('Failed to load active transactions: $e');
    } finally {
      _setLoading(false);
    }
  }

  /// Load overdue transactions
  Future<void> loadOverdueTransactions() async {
    try {
      _setLoading(true);
      _setError(null);

      final transactions = await TransactionService.getOverdueTransactions().first;
      _overdueTransactions = transactions;
      
      debugPrint('[OK] [AdminProvider] Loaded ${_overdueTransactions.length} overdue transactions');
      notifyListeners();
    } catch (e) {
      debugPrint('[ERROR] [AdminProvider] Failed to load overdue transactions: $e');
      _setError('Failed to load overdue transactions: $e');
    } finally {
      _setLoading(false);
    }
  }

  /// Update user verification status
  Future<bool> updateVerificationStatus(String uid, VerificationStatus status) async {
    try {
      _setLoading(true);
      _setError(null);

      await AdminService.updateVerificationStatus(
        uid: uid,
        status: status,
        documentType: 'admin_update',
        maskedDocumentNumber: '****',
      );

      // Update local user list
      final userIndex = _users.indexWhere((user) => user.uid == uid);
      if (userIndex != -1) {
        _users[userIndex] = _users[userIndex].copyWith(verificationStatus: status);
        notifyListeners();
      }

      debugPrint('[OK] [AdminProvider] Updated verification status for user: $uid');
      return true;
    } catch (e) {
      debugPrint('[ERROR] [AdminProvider] Failed to update verification status: $e');
      _setError('Failed to update verification status: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Promote user to admin
  Future<bool> promoteToAdmin(String uid) async {
    try {
      _setLoading(true);
      _setError(null);

      await AdminService.promoteToAdmin(uid);

      // Update local user list
      final userIndex = _users.indexWhere((user) => user.uid == uid);
      if (userIndex != -1) {
        _users[userIndex] = _users[userIndex].copyWith(role: UserRole.admin);
        notifyListeners();
      }

      debugPrint('[OK] [AdminProvider] Promoted user to admin: $uid');
      return true;
    } catch (e) {
      debugPrint('[ERROR] [AdminProvider] Failed to promote user to admin: $e');
      _setError('Failed to promote user to admin: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Demote admin to user
  Future<bool> demoteToUser(String uid) async {
    try {
      _setLoading(true);
      _setError(null);

      await AdminService.demoteToUser(uid);

      // Update local user list
      final userIndex = _users.indexWhere((user) => user.uid == uid);
      if (userIndex != -1) {
        _users[userIndex] = _users[userIndex].copyWith(role: UserRole.user);
        notifyListeners();
      }

      debugPrint('[OK] [AdminProvider] Demoted admin to user: $uid');
      return true;
    } catch (e) {
      debugPrint('[ERROR] [AdminProvider] Failed to demote admin to user: $e');
      _setError('Failed to demote admin to user: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Delete user
  Future<bool> deleteUser(String uid) async {
    try {
      _setLoading(true);
      _setError(null);

      await AdminService.deleteUser(uid);

      // Remove from local user list
      _users.removeWhere((user) => user.uid == uid);
      notifyListeners();

      debugPrint('[OK] [AdminProvider] Deleted user: $uid');
      return true;
    } catch (e) {
      debugPrint('[ERROR] [AdminProvider] Failed to delete user: $e');
      _setError('Failed to delete user: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Mark transaction as received
  Future<bool> markTransactionAsReceived(String transactionId) async {
    try {
      _setLoading(true);
      _setError(null);

      await TransactionService.markAsReceivedConfirmed(transactionId);

      // Update local transaction lists
      _updateTransactionInLists(transactionId, receivedConfirmed: true);

      debugPrint('[OK] [AdminProvider] Marked transaction as received: $transactionId');
      return true;
    } catch (e) {
      debugPrint('[ERROR] [AdminProvider] Failed to mark transaction as received: $e');
      _setError('Failed to mark transaction as received: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Complete transaction
  Future<bool> completeTransaction(String transactionId) async {
    try {
      _setLoading(true);
      _setError(null);

      await TransactionService.updateTransactionStatusWithTimestamp(
        transactionId,
        TransactionStatus.completed,
      );

      // Update local transaction lists
      _updateTransactionInLists(transactionId, status: TransactionStatus.completed);

      debugPrint('[OK] [AdminProvider] Completed transaction: $transactionId');
      return true;
    } catch (e) {
      debugPrint('[ERROR] [AdminProvider] Failed to complete transaction: $e');
      _setError('Failed to complete transaction: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Delete transaction
  Future<bool> deleteTransaction(String transactionId) async {
    try {
      _setLoading(true);
      _setError(null);

      await TransactionService.deleteTransaction(transactionId);

      // Remove from local transaction lists
      _transactions.removeWhere((transaction) => transaction.transactionId == transactionId);
      _activeTransactions.removeWhere((transaction) => transaction.transactionId == transactionId);
      _overdueTransactions.removeWhere((transaction) => transaction.transactionId == transactionId);
      notifyListeners();

      debugPrint('[OK] [AdminProvider] Deleted transaction: $transactionId');
      return true;
    } catch (e) {
      debugPrint('[ERROR] [AdminProvider] Failed to delete transaction: $e');
      _setError('Failed to delete transaction: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Update overdue transactions
  Future<void> updateOverdueTransactions() async {
    try {
      _setLoading(true);
      _setError(null);

      await TransactionService.updateOverdueTransactions();

      // Reload overdue transactions
      await loadOverdueTransactions();

      debugPrint('[OK] [AdminProvider] Updated overdue transactions');
    } catch (e) {
      debugPrint('[ERROR] [AdminProvider] Failed to update overdue transactions: $e');
      _setError('Failed to update overdue transactions: $e');
    } finally {
      _setLoading(false);
    }
  }

  /// Update transaction in all local lists
  void _updateTransactionInLists(String transactionId, {
    TransactionStatus? status,
    bool? receivedConfirmed,
  }) {
    // Update in all transactions list
    final allIndex = _transactions.indexWhere((t) => t.transactionId == transactionId);
    if (allIndex != -1) {
      _transactions[allIndex] = _transactions[allIndex].copyWith(
        status: status,
        receivedConfirmed: receivedConfirmed,
      );
    }

    // Update in active transactions list
    final activeIndex = _activeTransactions.indexWhere((t) => t.transactionId == transactionId);
    if (activeIndex != -1) {
      _activeTransactions[activeIndex] = _activeTransactions[activeIndex].copyWith(
        status: status,
        receivedConfirmed: receivedConfirmed,
      );
    }

    // Update in overdue transactions list
    final overdueIndex = _overdueTransactions.indexWhere((t) => t.transactionId == transactionId);
    if (overdueIndex != -1) {
      _overdueTransactions[overdueIndex] = _overdueTransactions[overdueIndex].copyWith(
        status: status,
        receivedConfirmed: receivedConfirmed,
      );
    }

    notifyListeners();
  }

  /// Refresh all data
  Future<void> refreshAll() async {
    await Future.wait([
      loadUsers(),
      loadTransactions(),
      loadActiveTransactions(),
      loadOverdueTransactions(),
    ]);
  }
}
