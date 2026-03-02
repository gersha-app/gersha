import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/demo_item_model.dart';
import '../theme/app_theme.dart';

class ReceiveRentDetailScreen extends StatefulWidget {
  final DemoItem item;
  const ReceiveRentDetailScreen({super.key, required this.item});

  @override
  State<ReceiveRentDetailScreen> createState() => _ReceiveRentDetailScreenState();
}

class _ReceiveRentDetailScreenState extends State<ReceiveRentDetailScreen> {
  DateTime? _selectedReturnDate;
  final DateFormat _dateFormat = DateFormat('MMM dd, yyyy');
  bool _isLoading = false;
  
  // Page controller for the image carousel
  final PageController _pageController = PageController();
  int _currentImageIndex = 0;

  double? _calculateRentalAmount() {
    if (!widget.item.isRental) return null;
    if (_selectedReturnDate == null) return null;
    final days = _selectedReturnDate!.difference(DateTime.now()).inDays;
    if (days <= 0) return null;
    return (widget.item.price ?? 0) * days;
  }

  Future<void> _handleReceiveOrRent() async {
    if (widget.item.isRental && _selectedReturnDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select return date'), backgroundColor: Colors.red),
      );
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(!widget.item.isRental ? 'Request Donation' : 'Confirm Rental'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Confirm request for "${widget.item.title}"?'),
            if (widget.item.isRental && _selectedReturnDate != null) ...[
              const SizedBox(height: 8),
              Text('Return date: ${_dateFormat.format(_selectedReturnDate!)}'),
              if (_calculateRentalAmount() != null) ...[
                const SizedBox(height: 4),
                Text('Total: ₹${_calculateRentalAmount()!.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold)),
              ],
            ],
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Confirm')),
        ],
      ),
    );

    if (confirm == true) {
      setState(() => _isLoading = true);

      // Simulate network request
      await Future.delayed(const Duration(seconds: 1));

      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Success! Item added to Cart/Requests.'), backgroundColor: Colors.green),
        );
        Navigator.pop(context, true);
      }
    }
  }

  Future<void> _selectReturnDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 1)),
      firstDate: now.add(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _selectedReturnDate = picked);
  }

  @override
  Widget build(BuildContext context) {
    final isDonation = !widget.item.isRental;
    final isFreeRental = widget.item.isRental && (widget.item.price == null || widget.item.price == 0);
    
    return Scaffold(
      backgroundColor: AppTheme.softWhite,
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              // Image Carousel & Floating App Bar
              SliverAppBar(
                expandedHeight: 400.0,
                pinned: true,
                backgroundColor: AppTheme.softWhite,
                leading: Container(
                  margin: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.9),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8),
                    ],
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.black87),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
                actions: [
                  Container(
                    margin: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.9),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8),
                      ],
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.ios_share_rounded, color: Colors.black87),
                      onPressed: () {},
                    ),
                  ),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Carousel of identical image since it's demo
                      PageView.builder(
                        controller: _pageController,
                        onPageChanged: (idx) => setState(() => _currentImageIndex = idx),
                        itemCount: 3,
                        itemBuilder: (context, index) {
                          return Image.network(
                            widget.item.imageUrl,
                            fit: BoxFit.cover,
                          );
                        },
                      ),
                      // Gradient overlay to make back button visible
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Colors.black.withOpacity(0.4), Colors.transparent, Colors.transparent],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                          ),
                        ),
                      ),
                      // Carousel Indicator
                      Positioned(
                        bottom: 20,
                        left: 0,
                        right: 0,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(3, (index) {
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              height: 8,
                              width: _currentImageIndex == index ? 24 : 8,
                              decoration: BoxDecoration(
                                color: _currentImageIndex == index 
                                  ? AppTheme.pureWhite 
                                  : Colors.white.withOpacity(0.5),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            );
                          }),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 120), // padded bottom
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              widget.item.title,
                              style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                                height: 1.2,
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: isDonation ? AppTheme.emeraldPrimary : Colors.blue.shade600,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              isDonation ? 'FREE' : '₹${widget.item.price?.toStringAsFixed(0)}/day',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      
                      // Meta Info (Local & Category)
                      Row(
                        children: [
                          Icon(Icons.location_on_rounded, size: 16, color: Colors.grey.shade500),
                          const SizedBox(width: 4),
                          Text(widget.item.location, style: TextStyle(color: Colors.grey.shade600, fontSize: 14)),
                          const SizedBox(width: 16),
                          Icon(Icons.category_rounded, size: 16, color: Colors.grey.shade500),
                          const SizedBox(width: 4),
                          Text(
                            widget.item.category.name.toUpperCase(),
                            style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                          ),
                        ],
                      ),
                      
                      const SizedBox(height: 32),
                      
                      // Owner Info Card (Airbnb Style)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4)),
                          ],
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 28,
                              backgroundImage: NetworkImage(widget.item.ownerAvatarUrl),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Hosted by ${widget.item.ownerName.split(' ').first}',
                                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      const Icon(Icons.star_rounded, size: 16, color: Colors.amber),
                                      const SizedBox(width: 4),
                                      Text('4.8 ★', style: TextStyle(color: Colors.grey.shade600, fontWeight: FontWeight.w600)),
                                      const SizedBox(width: 12),
                                      Icon(Icons.verified_rounded, size: 16, color: AppTheme.emeraldPrimary),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      
                      const SizedBox(height: 32),
                      const Divider(),
                      const SizedBox(height: 32),
                      
                      // Section: Description
                      const Text(
                        'Description',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        widget.item.description,
                        style: TextStyle(fontSize: 15, color: Colors.grey.shade700, height: 1.6),
                      ),
                      
                      // Rental Logic (Dates)
                      if (!isDonation && !isFreeRental) ...[
                        const SizedBox(height: 32),
                        const Divider(),
                        const SizedBox(height: 32),
                        const Text(
                          'Rental Period',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    _selectedReturnDate == null ? 'Select Return Date' : _dateFormat.format(_selectedReturnDate!),
                                    style: TextStyle(fontSize: 16, color: _selectedReturnDate == null ? Colors.grey : Colors.black87),
                                  ),
                                  TextButton.icon(
                                    onPressed: _selectReturnDate,
                                    icon: const Icon(Icons.calendar_month, color: AppTheme.emeraldPrimary),
                                    label: const Text('Change', style: TextStyle(color: AppTheme.emeraldPrimary)),
                                  ),
                                ],
                              ),
                              if (_selectedReturnDate != null && _calculateRentalAmount() != null) ...[
                                const Divider(height: 32),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text('Estimated Total', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                                    Text(
                                      '₹${_calculateRentalAmount()!.toStringAsFixed(2)}',
                                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.emeraldDark),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),

          // Sticky Bottom Action Bar
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -4)),
                ],
              ),
              child: SafeArea(
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _handleReceiveOrRent,
                  child: _isLoading
                      ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Text(isDonation ? 'Request Donation' : 'Rent Now'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
