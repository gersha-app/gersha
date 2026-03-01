import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'home_tab_screen.dart';
import 'list_item_tab_screen.dart';
import 'receive_rent_tab_screen.dart';
import 'profile_screen.dart';
/// Main app screen with bottom navigation bar containing 3 tabs
/// BULLETPROOF: Uses FirebaseAuth.instance.currentUser directly
/// Home: donation and rental history
/// List an Item: donate or rent out an item
/// Receive or Rent: browse and request available items
class MainAppScreen extends StatefulWidget {
  const MainAppScreen({super.key});

  @override
  State<MainAppScreen> createState() => _MainAppScreenState();
}

class _MainAppScreenState extends State<MainAppScreen> {
  int _currentIndex = 0;

  // List of screens for bottom navigation
  final List<Widget> _screens = [
    const HomeTabScreen(), // Home tab - shows history
    const ListItemTabScreen(), // List Item tab - list items for donation/rent
    const ReceiveRentTabScreen(), // Receive/Rent tab - browse and receive/rent items
    const ProfileScreen(), // Profile Tab - user info and logout
  ];

  @override
  Widget build(BuildContext context) {
    // BULLETPROOF: Get current user directly from Firebase Auth
    final currentUser = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('GERSHA'),
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.add_circle_outline),
            selectedIcon: Icon(Icons.add_circle),
            label: 'List Item',
          ),
          NavigationDestination(
            icon: Icon(Icons.shopping_bag_outlined),
            selectedIcon: Icon(Icons.shopping_bag),
            label: 'Receive/Rent',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
