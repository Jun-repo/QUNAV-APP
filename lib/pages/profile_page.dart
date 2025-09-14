// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:liquid_pull_to_refresh/liquid_pull_to_refresh.dart';
import 'package:q_nav/main_navigation_bar.dart';
import 'package:q_nav/pages/user_businesses_page.dart';
import 'package:q_nav/sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:q_nav/constants/skeleton.dart';
import 'package:shared_preferences/shared_preferences.dart'; // Optional, for local storage

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final supabase = Supabase.instance.client;
  final _googleSignIn = GoogleSignIn(
    serverClientId:
        '812446850186-jeomjk36h256nm8pf98giddcugr37stg.apps.googleusercontent.com',
  );
  bool _isLoadingBusinessStatus = true;
  bool _hasBusiness = false;
  bool _hasApprovedBusiness = false;

  @override
  void initState() {
    super.initState();
    _checkBusinessStatus();
  }

  Future<void> _checkBusinessStatus() async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return;

      final response = await supabase
          .from('businesses')
          .select('is_approved')
          .eq('user_id', userId);

      setState(() {
        _hasBusiness = response.isNotEmpty;
        _hasApprovedBusiness = response.any((b) => b['is_approved'] == true);
        _isLoadingBusinessStatus = false;
      });
    } catch (e) {
      setState(() {
        _isLoadingBusinessStatus = false;
      });
    }
  }

  Future<void> _handleRefresh() async {
    setState(() => _isLoadingBusinessStatus = true);
    await _checkBusinessStatus();
  }

  Future<void> _signOut() async {
    try {
      // Clear Google Sign-In session
      await _googleSignIn.signOut();

      // Sign out from Supabase
      await supabase.auth.signOut();

      // Clear local storage (optional, if used)
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear(); // Clears all SharedPreferences data

      // Reset MainNavigationBarState (if accessible)
      // ignore: use_build_context_synchronously
      final mainNavState = context
          .findAncestorStateOfType<MainNavigationBarState>();
      if (mainNavState != null) {
        mainNavState.setState(() {
          mainNavState.profileImageUrl = null;
          mainNavState.fullName = null;
          // Reset other fields as needed
        });
      }

      // Navigate to SignInScreen and clear navigation stack
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const SignInScreen()),
          (route) => false, // Remove all previous routes
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error signing out: $e')));
      }
    }
  }

  Widget _buildSkeletonProfile() {
    return Column(
      children: [
        const SizedBox(height: 16),
        // Account Section Skeleton
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.0),
          child: Skeleton(width: 100, height: 28),
        ),
        const SizedBox(height: 16),
        const Divider(color: Colors.grey, thickness: 0.2),
        // Profile Header Skeleton
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Row(
            children: [
              const CircleSkeleton(size: 48),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Skeleton(width: 150, height: 20),
                    SizedBox(height: 8),
                    Skeleton(width: 100, height: 16),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        // Business Tile Skeleton
        const ListTile(
          title: Skeleton(width: 100, height: 20),
          subtitle: Skeleton(width: 150, height: 16),
          trailing: Skeleton(width: 24, height: 24),
        ),
        const Divider(color: Colors.grey, thickness: 0.2),
        // Logout Tile Skeleton
        const ListTile(title: Skeleton(width: 80, height: 20)),
        const SizedBox(height: 24),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final mainNavState = context
        .findAncestorStateOfType<MainNavigationBarState>();

    return Scaffold(
      backgroundColor: Colors.white,
      body: LiquidPullToRefresh(
        onRefresh: _handleRefresh,
        color: const Color(0xFF00A651),
        height: 75,
        backgroundColor: Colors.white,
        animSpeedFactor: 2,
        showChildOpacityTransition: false,
        child:
            (mainNavState == null ||
                mainNavState.isLoading ||
                _isLoadingBusinessStatus)
            ? _buildSkeletonProfile()
            : SafeArea(
                child: ListView(
                  children: [
                    const SizedBox(height: 16),
                    // Account Section
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16.0),
                      child: Text(
                        'Account',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Divider(color: Colors.grey, thickness: 0.2),
                    // Profile Header
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundImage:
                                mainNavState.profileImageUrl != null
                                ? NetworkImage(mainNavState.profileImageUrl!)
                                : const AssetImage('assets/icons/profile.png')
                                      as ImageProvider,
                            backgroundColor: Colors.grey.withOpacity(0.2),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  mainNavState.fullName ?? 'User',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black,
                                  ),
                                ),
                                Row(
                                  children: [
                                    Text(
                                      _hasBusiness
                                          ? _hasApprovedBusiness
                                                ? 'Business Owner'
                                                : 'Reviewed'
                                          : 'Consumer',
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                    if (_hasBusiness) ...[
                                      const SizedBox(width: 4),
                                      Icon(
                                        _hasApprovedBusiness
                                            ? Icons.verified
                                            : Icons.pending,
                                        color: _hasApprovedBusiness
                                            ? Colors.blue
                                            : Colors.orange,
                                        size: 16,
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    ListTile(
                      title: const Text(
                        'Business',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        _hasBusiness
                            ? 'Manage your business'
                            : 'Create your business',
                      ),
                      trailing: const Icon(Icons.business_center),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const UserBusinessesPage(),
                          ),
                        );
                      },
                    ),
                    const Divider(color: Colors.grey, thickness: 0.2),
                    ListTile(
                      title: const Text(
                        'LOG OUT',
                        style: TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      onTap: _signOut,
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
      ),
    );
  }
}
