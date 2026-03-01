import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/listing_provider.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final user = authProvider.currentUser;

    if (user == null) {
      return const Center(child: Text("Loading profile..."));
    }

    return SingleChildScrollView(
      child: Column(
        children: [
          const SizedBox(height: 24),
          // Avatar
          CircleAvatar(
            radius: 50,
            backgroundColor: Theme.of(context).colorScheme.primaryContainer,
            child: Text(
              (user.name?.isNotEmpty == true ? user.name! : (user.email?.isNotEmpty == true ? user.email! : 'U'))
                  .characters
                  .first
                  .toUpperCase(),
              style: const TextStyle(fontSize: 40),
            ),
          ),
          const SizedBox(height: 16),
          // Info
          Text(
            user.name?.isNotEmpty == true ? user.name! : 'No Name Set',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            user.email ?? user.phone ?? '',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.grey[600]),
          ),
          const SizedBox(height: 8),
          // Status Badge
          Chip(
            label: Text(
              'Status: ${user.verificationStatus.name}',
            ),
            backgroundColor: user.isVerified ? Colors.green.withOpacity(0.1) : Colors.orange.withOpacity(0.1),
            labelStyle: TextStyle(
              color: user.isVerified ? Colors.green : Colors.orange,
            ),
          ),
          const SizedBox(height: 32),
          const Divider(),
          
          // Menu Items
          ListTile(
            leading: const Icon(Icons.list_alt),
            title: const Text('My Listings'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              // Future: Navigate to My Listings or switch tab
            },
          ),
          ListTile(
            leading: const Icon(Icons.edit),
            title: const Text('Edit Profile'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              // Future: Navigate to edit profile
            },
          ),
          ListTile(
            leading: const Icon(Icons.verified_user),
            title: const Text('Verification Status'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              // Future: Navigate to Verification Status
            },
          ),
          ListTile(
            leading: const Icon(Icons.settings),
            title: const Text('Settings'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              // Future: Navigate to Settings
            },
          ),
          const Divider(),
          const SizedBox(height: 16),
          
          // Logout Button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 50),
              ),
              icon: const Icon(Icons.logout),
              label: const Text('Logout'),
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Logout'),
                    content: const Text('Are you sure you want to logout?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Cancel'),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Logout'),
                      ),
                    ],
                  ),
                );

                if (confirm == true) {
                  try {
                    context.read<ListingProvider>().clearState();
                    await context.read<AuthProvider>().signOut();
                  } catch (e) {
                    debugPrint('[ERROR] Logout failed: $e');
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Logout failed: $e'), backgroundColor: Colors.red),
                      );
                    }
                  }
                }
              },
            ),
          ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }
}
