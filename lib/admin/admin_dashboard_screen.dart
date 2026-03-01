import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/listing_provider.dart';
import '../models/user_model.dart';
import '../models/transaction_model.dart';
import '../admin/admin_service.dart';
import '../services/transaction_service.dart';
/// Admin dashboard screen - separated from user logic
/// BULLETPROOF: Uses FirebaseAuth.instance.currentUser directly
/// 
/// This screen provides admin functionality:
/// - View all users with real-time updates
/// - Change verification status
/// - Promote/demote users
/// - Delete users
/// - Logout functionality
class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  bool _isProcessingAction = false;
  String _selectedFilter = 'all'; // all, pending, verified, rejected, admin, user, transactions, active_transactions, overdue_transactions

  @override
  Widget build(BuildContext context) {
    // BULLETPROOF: Get current admin directly from Firebase Auth
    final currentAdmin = FirebaseAuth.instance.currentUser;

    return PopScope(
      canPop: false, // Prevent back navigation
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Admin Dashboard'),
          automaticallyImplyLeading: false, // Remove back arrow
          actions: [
            IconButton(
              icon: const Icon(Icons.logout),
              tooltip: 'Logout',
              onPressed: _isProcessingAction ? null : _handleLogout,
            ),
          ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Admin info header
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                    child: Icon(
                      Icons.admin_panel_settings,
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Admin Panel',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          currentAdmin?.email ?? 'Admin',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: Colors.grey[600],
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),

            // Filter tabs
            _buildFilterTabs(),

            // Users list
            Expanded(
              child: _buildUsersList(),
            ),
          ],
        ),
      ),
      ),
    ); // WillPopScope
  }

  Widget _buildFilterTabs() {
    return Container(
      height: 50,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          _buildFilterChip('All', 'all'),
          _buildFilterChip('Pending', 'pending'),
          _buildFilterChip('Approved', 'approved'),
          _buildFilterChip('Rejected', 'rejected'),
          _buildFilterChip('Admins', 'admin'),
          _buildFilterChip('Users', 'user'),
          _buildFilterChip('Transactions', 'transactions'),
          _buildFilterChip('Active', 'active_transactions'),
          _buildFilterChip('Overdue', 'overdue_transactions'),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _selectedFilter == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (selected) {
          setState(() {
            _selectedFilter = value;
          });
        },
        backgroundColor: Colors.grey[200],
        selectedColor: Theme.of(context).colorScheme.primaryContainer,
      ),
    );
  }

  Widget _buildUsersList() {
    if (_selectedFilter == 'transactions') {
      return _buildTransactionsList(TransactionService.getAllTransactions());
    } else if (_selectedFilter == 'active_transactions') {
      return _buildTransactionsList(TransactionService.getActiveTransactions());
    } else if (_selectedFilter == 'overdue_transactions') {
      return _buildTransactionsList(TransactionService.getOverdueTransactions());
    }

    Stream<List<UserModel>> userStream;

    switch (_selectedFilter) {
      case 'pending':
        userStream = AdminService.getUsersByVerificationStatus(VerificationStatus.pending);
        break;
      case 'approved':
        userStream = AdminService.getUsersByVerificationStatus(VerificationStatus.approved);
        break;
      case 'rejected':
        userStream = AdminService.getUsersByVerificationStatus(VerificationStatus.rejected);
        break;
      case 'admin':
        userStream = AdminService.getUsersByRole(UserRole.admin);
        break;
      case 'user':
        userStream = AdminService.getUsersByRole(UserRole.user);
        break;
      default:
        userStream = AdminService.getAllUsers();
    }

    return StreamBuilder<List<UserModel>>(
      stream: userStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          debugPrint('[ERROR] [AdminDashboard] Failed to load users: ${snapshot.error}');
          return _buildMessageState(
            context,
            title: 'Failed to load users',
            message: 'Please check your connection and try again.',
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final users = snapshot.data ?? <UserModel>[];

        if (users.isEmpty) {
          return _buildMessageState(
            context,
            title: 'No users found',
            message: 'No users match the current filter.',
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            // Stream will push updates automatically; delay for UX only.
            await Future.delayed(const Duration(milliseconds: 300));
          },
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: users.length,
            itemBuilder: (context, index) {
              final user = users[index];
              return _buildUserCard(context, user);
            },
          ),
        );
      },
    );
  }

  Widget _buildTransactionsList(Stream<List<TransactionModel>> transactionStream) {
    return StreamBuilder<List<TransactionModel>>(
      stream: transactionStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          debugPrint('[ERROR] [AdminDashboard] Failed to load transactions: ${snapshot.error}');
          return _buildMessageState(
            context,
            title: 'Failed to load transactions',
            message: 'Please check your connection and try again.',
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final transactions = snapshot.data ?? <TransactionModel>[];

        if (transactions.isEmpty) {
          return _buildMessageState(
            context,
            title: 'No transactions found',
            message: 'No transactions match the current filter.',
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            // Stream will push updates automatically; delay for UX only.
            await Future.delayed(const Duration(milliseconds: 300));
          },
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: transactions.length,
            itemBuilder: (context, index) {
              final transaction = transactions[index];
              return _buildTransactionCard(context, transaction);
            },
          ),
        );
      },
    );
  }

  Widget _buildTransactionCard(BuildContext context, TransactionModel transaction) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: transaction.type == TransactionType.rental 
                      ? Colors.blue[100] 
                      : Colors.green[100],
                  child: Icon(
                    transaction.type == TransactionType.rental 
                        ? Icons.shopping_cart 
                        : Icons.card_giftcard,
                    color: transaction.type == TransactionType.rental 
                        ? Colors.blue 
                        : Colors.green,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Transaction ID: ${transaction.transactionId}',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Listing ID: ${transaction.listingId}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Colors.grey[600],
                            ),
                      ),
                    ],
                  ),
                ),
                _buildTransactionStatusChip(transaction),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildStatusChip(
                  label: 'Type: ${transaction.type.name}',
                  color: transaction.type == TransactionType.rental ? Colors.blue : Colors.green,
                ),
                _buildStatusChip(
                  label: 'Duration: ${transaction.duration} days',
                  color: Colors.orange,
                ),
                if (transaction.type == TransactionType.rental)
                  _buildStatusChip(
                    label: 'End: ${transaction.endDate?.day}/${transaction.endDate?.month}/${transaction.endDate?.year}',
                    color: transaction.isOverdue ? Colors.red : Colors.grey,
                  ),
                _buildStatusChip(
                  label: 'Received: ${transaction.receivedConfirmed ? 'Yes' : 'No'}',
                  color: transaction.receivedConfirmed ? Colors.green : Colors.red,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 8,
              children: [
                if (!transaction.receivedConfirmed)
                  TextButton.icon(
                    icon: const Icon(Icons.check_circle),
                    label: const Text('Mark Received'),
                    onPressed: _isProcessingAction
                        ? null
                        : () => _handleMarkReceived(transaction),
                  ),
                if (transaction.isActive || transaction.isOverdue)
                  ElevatedButton.icon(
                    icon: const Icon(Icons.task_alt),
                    label: const Text('Complete'),
                    onPressed: _isProcessingAction
                        ? null
                        : () => _handleCompleteTransaction(transaction),
                  ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  tooltip: 'Delete Transaction',
                  onPressed: _isProcessingAction
                      ? null
                      : () => _handleDeleteTransaction(transaction),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTransactionStatusChip(TransactionModel transaction) {
    Color statusColor;
    String statusText;
    
    switch (transaction.status) {
      case TransactionStatus.active:
        statusColor = transaction.isOverdue ? Colors.red : Colors.blue;
        statusText = transaction.isOverdue ? 'Overdue' : 'Active';
        break;
      case TransactionStatus.completed:
        statusColor = Colors.green;
        statusText = 'Completed';
        break;
      case TransactionStatus.cancelled:
        statusColor = Colors.grey;
        statusText = 'Cancelled';
        break;
      case TransactionStatus.overdue:
        statusColor = Colors.red;
        statusText = 'Overdue';
        break;
    }
    
    return Chip(
      label: Text(statusText),
      backgroundColor: statusColor.withOpacity(0.1),
      labelStyle: TextStyle(
        color: statusColor,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  Widget _buildMessageState(
    BuildContext context, {
    required String title,
    required String message,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.info_outline, size: 64),
            const SizedBox(height: 16),
            Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey[600],
                  ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUserCard(BuildContext context, UserModel user) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  child: Text(
                    (user.name ?? user.email ?? user.phone ?? 'U')
                        .characters
                        .first
                        .toUpperCase(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name ?? user.email ?? user.phone ?? 'Unnamed user',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'UID: ${user.uid}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Colors.grey[600],
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _buildRoleChip(user),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildStatusChip(
                  label: 'Verification: ${user.verificationStatus.name}',
                  color: _getVerificationStatusColor(user.verificationStatus),
                ),
                _buildStatusChip(
                  label: 'Agreement: ${user.agreementAccepted ? 'Accepted' : 'Not accepted'}',
                  color: user.agreementAccepted ? Colors.green : Colors.red,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 8,
              children: [
                if (user.verificationStatus == VerificationStatus.pending) ...[
                  TextButton.icon(
                    icon: const Icon(Icons.cancel, color: Colors.red),
                    label: const Text('Reject'),
                    onPressed: _isProcessingAction
                        ? null
                        : () => _handleUpdateVerification(
                              user,
                              VerificationStatus.rejected,
                            ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.verified),
                    label: const Text('Approve'),
                    onPressed: _isProcessingAction
                        ? null
                        : () => _handleUpdateVerification(
                              user,
                              VerificationStatus.approved,
                            ),
                  ),
                  const SizedBox(width: 8),
                ],
                if (user.role == UserRole.user)
                  OutlinedButton.icon(
                    icon: const Icon(Icons.admin_panel_settings),
                    label: const Text('Promote'),
                    onPressed: _isProcessingAction
                        ? null
                        : () => _handlePromoteToAdmin(user),
                  )
                else
                  OutlinedButton.icon(
                    icon: const Icon(Icons.person),
                    label: const Text('Demote'),
                    onPressed: _isProcessingAction
                        ? null
                        : () => _handleDemoteToUser(user),
                  ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  tooltip: 'Delete User',
                  onPressed: _isProcessingAction
                      ? null
                      : () => _handleDeleteUser(user),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoleChip(UserModel user) {
    final isAdmin = user.role == UserRole.admin;
    return Chip(
      label: Text(isAdmin ? 'Admin' : 'User'),
      backgroundColor: isAdmin ? Colors.deepPurple[100] : Colors.grey[200],
      avatar: Icon(
        isAdmin ? Icons.admin_panel_settings : Icons.person,
        size: 18,
        color: isAdmin ? Colors.deepPurple : Colors.grey[700],
      ),
    );
  }

  Widget _buildStatusChip({required String label, required Color color}) {
    return Chip(
      label: Text(label),
      backgroundColor: color.withOpacity(0.1),
      labelStyle: TextStyle(
        color: color,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  Color _getVerificationStatusColor(VerificationStatus status) {
    switch (status) {
      case VerificationStatus.not_submitted:
        return Colors.grey;
      case VerificationStatus.pending:
        return Colors.orange;
      case VerificationStatus.approved:
        return Colors.green;
      case VerificationStatus.rejected:
        return Colors.red;
    }
  }

  Future<void> _handleUpdateVerification(UserModel user, VerificationStatus status) async {
    setState(() {
      _isProcessingAction = true;
    });

    try {
      debugPrint('[INFO] [AdminDashboard] Updating verification for UID=${user.uid} to $status');

      await AdminService.updateVerificationStatus(
        uid: user.uid,
        status: status,
        documentType: user.verificationDocumentType ?? 'admin_update',
        maskedDocumentNumber: user.verificationDocumentNumber ?? '****',
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            status == VerificationStatus.approved
                ? 'User approved successfully'
                : 'User rejected successfully',
          ),
        ),
      );
    } catch (e) {
      debugPrint('[ERROR] [AdminDashboard] Failed to update verification for UID=${user.uid}: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update verification: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isProcessingAction = false;
        });
      }
    }
  }

  Future<void> _handlePromoteToAdmin(UserModel user) async {
    setState(() {
      _isProcessingAction = true;
    });

    try {
      debugPrint('[INFO] [AdminDashboard] Promoting UID=${user.uid} to admin');
      await AdminService.promoteToAdmin(user.uid);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('User promoted to admin successfully'),
        ),
      );
    } catch (e) {
      debugPrint('[ERROR] [AdminDashboard] Failed to promote UID=${user.uid} to admin: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to promote user: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isProcessingAction = false;
        });
      }
    }
  }

  Future<void> _handleDemoteToUser(UserModel user) async {
    setState(() {
      _isProcessingAction = true;
    });

    try {
      debugPrint('[INFO] [AdminDashboard] Demoting UID=${user.uid} to user');
      await AdminService.demoteToUser(user.uid);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Admin demoted to user successfully'),
        ),
      );
    } catch (e) {
      debugPrint('[ERROR] [AdminDashboard] Failed to demote UID=${user.uid} to user: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to demote admin: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isProcessingAction = false;
        });
      }
    }
  }

  Future<void> _handleDeleteUser(UserModel user) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete User'),
        content: Text('Are you sure you want to delete ${user.name ?? user.email ?? "this user"}? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() {
      _isProcessingAction = true;
    });

    try {
      debugPrint('[INFO] [AdminDashboard] Deleting user: ${user.uid}');
      await AdminService.deleteUser(user.uid);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('User deleted successfully'),
        ),
      );
    } catch (e) {
      debugPrint('[ERROR] [AdminDashboard] Failed to delete user ${user.uid}: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete user: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isProcessingAction = false;
        });
      }
    }
  }

  Future<void> _handleLogout() async {
    debugPrint('[INFO] [AdminDashboard] Logout button pressed');
    
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () {
              debugPrint('[INFO] [AdminDashboard] Logout dialog cancelled');
              Navigator.pop(context, false);
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              debugPrint('[INFO] [AdminDashboard] Logout dialog confirmed');
              Navigator.pop(context, true);
            },
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      debugPrint('[INFO] [AdminDashboard] Starting centralized logout');
      try {
        // 1. Clear listing state (admin might have loaded it)
        context.read<ListingProvider>().clearState();
        
        // 2. Sign out via AuthProvider
        await context.read<AuthProvider>().signOut();
        
        debugPrint('[OK] [AdminDashboard] Centralized logout completed');
        // CRITICAL: AuthWrapper will handle navigation automatically via authStateChanges
      } catch (e) {
        debugPrint('[ERROR] [AdminDashboard] Logout failed: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to logout: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _handleMarkReceived(TransactionModel transaction) async {
    setState(() {
      _isProcessingAction = true;
    });

    try {
      debugPrint('[INFO] [AdminDashboard] Marking transaction as received: ${transaction.transactionId}');
      await TransactionService.markAsReceivedConfirmed(transaction.transactionId);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Transaction marked as received successfully'),
        ),
      );
    } catch (e) {
      debugPrint('[ERROR] [AdminDashboard] Failed to mark transaction as received: ${transaction.transactionId}: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to mark as received: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isProcessingAction = false;
        });
      }
    }
  }

  Future<void> _handleCompleteTransaction(TransactionModel transaction) async {
    setState(() {
      _isProcessingAction = true;
    });

    try {
      debugPrint('[INFO] [AdminDashboard] Completing transaction: ${transaction.transactionId}');
      await TransactionService.updateTransactionStatusWithTimestamp(
        transaction.transactionId,
        TransactionStatus.completed,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Transaction completed successfully'),
        ),
      );
    } catch (e) {
      debugPrint('[ERROR] [AdminDashboard] Failed to complete transaction: ${transaction.transactionId}: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to complete transaction: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isProcessingAction = false;
        });
      }
    }
  }

  Future<void> _handleDeleteTransaction(TransactionModel transaction) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Transaction'),
        content: Text('Are you sure you want to delete transaction ${transaction.transactionId}? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() {
      _isProcessingAction = true;
    });

    try {
      debugPrint('[INFO] [AdminDashboard] Deleting transaction: ${transaction.transactionId}');
      await TransactionService.deleteTransaction(transaction.transactionId);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Transaction deleted successfully'),
        ),
      );
    } catch (e) {
      debugPrint('[ERROR] [AdminDashboard] Failed to delete transaction: ${transaction.transactionId}: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete transaction: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isProcessingAction = false;
        });
      }
    }
  }
}
