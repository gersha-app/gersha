import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/listing_provider.dart';
import '../models/user_model.dart';
import '../theme/app_theme.dart';

// Screens
import 'identity_verification_screen.dart';
import 'settings_screen.dart';
import 'help_support_screen.dart';
import 'reach_us_screen.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final user = authProvider.currentUser;

    if (user == null) {
      return const SizedBox.shrink();
    }

    return Scaffold(
      backgroundColor: AppTheme.softWhite,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 48),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildAvatarHeader(context, user),
              const SizedBox(height: 24),
              
              _buildSectionGroup(
                context,
                title: 'My Activity',
                children: [
                  _buildListTile(
                    icon: Icons.shopping_bag_rounded,
                    title: 'My Rentals',
                    onTap: () {}, // To be implemented or routed if existing
                  ),
                  _buildListTile(
                    icon: Icons.volunteer_activism_rounded,
                    title: 'My Donations',
                    onTap: () {},
                  ),
                  _buildListTile(
                    icon: Icons.bookmark_rounded,
                    title: 'Saved Items',
                    onTap: () {},
                  ),
                ],
              ),

              const SizedBox(height: 16),
              
              _buildSectionGroup(
                context,
                title: 'Account Settings',
                children: [
                  _buildListTile(
                    icon: Icons.person_rounded,
                    title: 'Edit Profile',
                    onTap: () {},
                  ),
                  _buildListTile(
                    icon: Icons.verified_user_rounded,
                    title: 'Identity Verification',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const IdentityVerificationScreen()),
                      );
                    },
                    trailing: _buildBadge(user.verificationStatus == VerificationStatus.approved ? 'Verified' : 'Pending', user.verificationStatus == VerificationStatus.approved),
                  ),
                  _buildListTile(
                    icon: Icons.settings_rounded,
                    title: 'Preferences',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const SettingsScreen()),
                      );
                    },
                  ),
                  _buildListTile(
                    icon: Icons.language_rounded,
                    title: 'Language',
                    trailing: const Text('English', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                    onTap: () {},
                  ),
                ],
              ),

              const SizedBox(height: 16),
              
              _buildSectionGroup(
                context,
                title: 'Support',
                children: [
                  _buildListTile(
                    icon: Icons.help_outline_rounded,
                    title: 'Help & Support',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const HelpSupportScreen()),
                      );
                    },
                  ),
                  _buildListTile(
                    icon: Icons.email_outlined,
                    title: 'Reach Us',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const ReachUsScreen()),
                      );
                    },
                  ),
                ],
              ),

              const SizedBox(height: 32),
              
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: OutlinedButton.icon(
                  onPressed: () async {
                    try {
                      context.read<ListingProvider>().clearState();
                    } catch (_) {}
                    await context.read<AuthProvider>().signOut();
                    if (context.mounted) {
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                        (route) => false,
                      );
                    }
                  },
                  icon: const Icon(Icons.logout_rounded, color: Colors.redAccent),
                  label: const Text(
                    'Log Out',
                    style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: Colors.redAccent.withOpacity(0.5)),
                    backgroundColor: Colors.red.shade50.withOpacity(0.3),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAvatarHeader(BuildContext context, UserModel user) {
    String initial = user.name != null && user.name!.isNotEmpty
        ? user.name!.substring(0, 1).toUpperCase()
        : "U";

    String contactInfo = user.email != null && user.email!.isNotEmpty
        ? user.email!
        : (user.phone != null && user.phone!.isNotEmpty ? user.phone! : '');

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 32, 20, 24),
      decoration: BoxDecoration(
        color: AppTheme.pureWhite,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => _showAvatarSelectionDialog(context, user),
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.emeraldLight,
                border: Border.all(color: AppTheme.emeraldPrimary.withOpacity(0.2), width: 2),
                image: user.avatarUrl != null && user.avatarUrl!.isNotEmpty
                    ? DecorationImage(
                        image: NetworkImage(user.avatarUrl!),
                        fit: BoxFit.cover,
                      )
                    : null,
              ),
              child: user.avatarUrl == null || user.avatarUrl!.isEmpty
                  ? Center(
                      child: Text(
                        initial,
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.emeraldDark,
                        ),
                      ),
                    )
                  : null,
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.name?.isNotEmpty == true ? user.name! : 'User',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  contactInfo,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 8),
                InkWell(
                  onTap: () {},
                  child: const Text(
                    'Show Profile',
                    style: TextStyle(
                      color: AppTheme.emeraldPrimary,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showAvatarSelectionDialog(BuildContext context, UserModel user) {
    final List<String> avatars = [
      'https://api.dicebear.com/7.x/adventurer/png?seed=Felix&backgroundColor=b6e3f4',
      'https://api.dicebear.com/7.x/adventurer/png?seed=Aneka&backgroundColor=c0aede',
      'https://api.dicebear.com/7.x/adventurer/png?seed=Milo&backgroundColor=ffdfbf',
      'https://api.dicebear.com/7.x/adventurer/png?seed=Jude&backgroundColor=d1d4f9',
    ];

    String? selectedAvatar = user.avatarUrl;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.pureWhite,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Choose your Avatar',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.emeraldDark,
                    ),
                  ),
                  const SizedBox(height: 24),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                    ),
                    itemCount: avatars.length,
                    itemBuilder: (context, index) {
                      return GestureDetector(
                        onTap: () {
                          setModalState(() {
                            selectedAvatar = avatars[index];
                          });
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppTheme.softWhite,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: selectedAvatar == avatars[index]
                                  ? AppTheme.emeraldPrimary
                                  : Colors.transparent,
                              width: 3,
                            ),
                            image: DecorationImage(
                              image: NetworkImage(avatars[index]),
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () async {
                      if (selectedAvatar != null) {
                        try {
                          await FirebaseFirestore.instance
                              .collection('users')
                              .doc(user.uid)
                              .update({'avatarUrl': selectedAvatar});
                              
                          if (context.mounted) {
                            // Update auth provider
                            context.read<AuthProvider>().refreshUser();
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Avatar updated successfully')),
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Failed to update avatar: \$e')),
                            );
                          }
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.emeraldPrimary,
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Save Avatar',
                      style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            );
          }
        );
      },
    );
  }

  Widget _buildSectionGroup(BuildContext context, {required String title, required List<Widget> children}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppTheme.emeraldDark,
            ),
          ),
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          decoration: BoxDecoration(
            color: AppTheme.pureWhite,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              for (int i = 0; i < children.length; i++) ...[
                children[i],
                if (i < children.length - 1)
                  Divider(height: 1, indent: 56, endIndent: 20, color: Colors.grey.shade100),
              ]
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildListTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Widget? trailing,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppTheme.softWhite,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: Colors.black87, size: 20),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: Colors.black87,
        ),
      ),
      trailing: trailing ?? const Icon(Icons.chevron_right_rounded, color: Colors.grey),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    );
  }

  Widget _buildBadge(String text, bool isSuccess) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isSuccess ? AppTheme.emeraldLight : Colors.orange.shade50,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: isSuccess ? AppTheme.emeraldDark : Colors.orange.shade800,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
