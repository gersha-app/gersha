import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/notification_service.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _isLoading = true;
  String? _error;
  
  Map<String, dynamic> _preferences = {
    'recommendations': true,
    'updates': true,
    'offers': false,
  };

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    try {
      final user = context.read<AuthProvider>().currentUser;
      if (user == null) throw Exception("User not logged in");

      final data = await NotificationService.getPreferences(user.uid);
      if (mounted) {
        setState(() {
          _preferences = {
            'recommendations': data['recommendations'] ?? true,
            'updates': data['updates'] ?? true,
            'offers': data['offers'] ?? false,
          };
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _updatePreference(String key, bool value) async {
    // Optimistic UI update
    setState(() {
      _preferences[key] = value;
    });

    try {
      final user = context.read<AuthProvider>().currentUser;
      if (user != null) {
        await NotificationService.updatePreference(user.uid, key, value);
      }
    } catch (e) {
      // Revert if failed
      if (mounted) {
        setState(() {
          _preferences[key] = !value;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Notifications')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Notifications')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Error: $_error', style: const TextStyle(color: Colors.red)),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _isLoading = true;
                    _error = null;
                  });
                  _loadPreferences();
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
      ),
      body: ListView(
        children: [
          SwitchListTile(
            title: const Text('Receive Recommendations'),
            subtitle: const Text('Get customized item suggestions'),
            value: _preferences['recommendations'] == true,
            onChanged: (val) => _updatePreference('recommendations', val),
            secondary: const Icon(Icons.recommend_outlined),
          ),
          const Divider(height: 1),
          SwitchListTile(
            title: const Text('Receive Updates'),
            subtitle: const Text('App updates, features, and platform news'),
            value: _preferences['updates'] == true,
            onChanged: (val) => _updatePreference('updates', val),
            secondary: const Icon(Icons.system_update_alt_outlined),
          ),
          const Divider(height: 1),
          SwitchListTile(
            title: const Text('Receive Offers'),
            subtitle: const Text('Promotions, discounts, and special offers'),
            value: _preferences['offers'] == true,
            onChanged: (val) => _updatePreference('offers', val),
            secondary: const Icon(Icons.local_offer_outlined),
          ),
          const Divider(height: 1),
        ],
      ),
    );
  }
}
