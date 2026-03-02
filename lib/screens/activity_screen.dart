import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../services/transaction_service.dart';
import '../services/listing_service.dart';
import '../models/transaction_model.dart';
import '../models/listing_model.dart';
import '../theme/app_theme.dart';

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> with WidgetsBindingObserver {
  int _refreshKey = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _refreshTransactions() async {
    setState(() => _refreshKey++);
    await Future.delayed(const Duration(milliseconds: 300));
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Center(child: Text('User not found'));
    }

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: AppTheme.softWhite,
        appBar: AppBar(
          title: const Text('User Activity', style: TextStyle(fontWeight: FontWeight.bold)),
          backgroundColor: AppTheme.softWhite,
          scrolledUnderElevation: 0,
          bottom: const TabBar(
            indicatorColor: AppTheme.emeraldPrimary,
            labelColor: AppTheme.emeraldDark,
            unselectedLabelColor: Colors.grey,
            tabs: [
              Tab(text: 'My Requests'),
              Tab(text: 'My Rentals'),
              Tab(text: 'My Donations'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildRequestsTab(user),
            const Center(child: Text('My Rentals coming soon')),
            const Center(child: Text('My Donations coming soon')),
          ],
        ),
      ),
    );
  }

  Widget _buildRequestsTab(User user) {
    return StreamBuilder<List<TransactionModel>>(
        key: ValueKey('receiver_transactions_$_refreshKey'),
        stream: TransactionService.getTransactionsByReceiver(user.uid),
        builder: (context, receiverSnapshot) {
          if (receiverSnapshot.hasError) {
            return Center(child: Text('Error: ${receiverSnapshot.error}'));
          }

          if (receiverSnapshot.connectionState == ConnectionState.waiting && !receiverSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator(color: AppTheme.emeraldPrimary));
          }

          final receivedItems = receiverSnapshot.data?.where((t) => t.type == TransactionType.donation).toList() ?? [];
          final rentedItems = receiverSnapshot.data?.where((t) => t.type == TransactionType.rental).toList() ?? [];
          final allRequested = [...receivedItems, ...rentedItems];
          
          // Calculate theoretical cart total (total pending amount)
          double totalAmount = allRequested.fold(0.0, (sum, item) => sum + item.amount);

          return Stack(
            children: [
              RefreshIndicator(
                color: AppTheme.emeraldPrimary,
                onRefresh: _refreshTransactions,
                child: allRequested.isEmpty 
                  ? _buildEmptyState()
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100), // Pad bottom for FAB
                      itemCount: allRequested.length,
                      itemBuilder: (context, index) {
                        final transaction = allRequested[index];
                        return _buildCartItem(transaction);
                      },
                    ),
              ),

              if (allRequested.isNotEmpty)
                Positioned(
                  left: 0, right: 0, bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    decoration: BoxDecoration(
                      color: AppTheme.pureWhite,
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -4)),
                      ],
                    ),
                    child: SafeArea(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Total Estimated', style: TextStyle(fontSize: 14, color: Colors.grey)),
                              Text(
                                '₹${totalAmount.toStringAsFixed(2)}',
                                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.emeraldDark),
                              ),
                            ],
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(160, 56),
                            ),
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Checkout processing...')),
                              );
                            },
                            child: const Text('Checkout'),
                          )
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.shopping_bag_outlined, size: 80, color: Colors.grey.shade300),
            const SizedBox(height: 24),
            Text('Your requests are empty', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold, color: AppTheme.emeraldDark)),
            const SizedBox(height: 8),
            Text('Start exploring items to rent or receive.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey.shade500)),
          ],
        ),
      ),
    );
  }

  Widget _buildCartItem(TransactionModel transaction) {
    final isDonation = transaction.type == TransactionType.donation;
    
    return FutureBuilder<ListingModel?>(
      future: ListingService.getListing(transaction.listingId),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox.shrink();
        final listing = snapshot.data!;

        return Dismissible(
          key: Key(transaction.transactionId),
          direction: DismissDirection.endToStart,
          background: Container(
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: Colors.red.shade400,
              borderRadius: BorderRadius.circular(16),
            ),
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 24),
            child: const Icon(Icons.delete_outline, color: Colors.white, size: 28),
          ),
          onDismissed: (_) {
            setState(() {
              // Optically remove it immediately, real backend call could be wired here.
            });
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Item removed')),
            );
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.pureWhite,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2)),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: isDonation ? AppTheme.emeraldLight : Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    isDonation ? Icons.volunteer_activism_rounded : Icons.shopping_bag_rounded,
                    color: isDonation ? AppTheme.emeraldPrimary : Colors.blue.shade400,
                    size: 32,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        listing.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isDonation ? 'Donation Request' : 'Rental (${transaction.duration} days)',
                        style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        isDonation ? 'FREE' : '₹${transaction.amount.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: isDonation ? AppTheme.emeraldPrimary : Colors.blue.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
