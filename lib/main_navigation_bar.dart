// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:q_nav/home_app_bar.dart';
import 'package:q_nav/pages/home_page.dart';
import 'package:q_nav/pages/profile_page.dart';
import 'package:q_nav/pages/search_page.dart';
import 'package:q_nav/pages/contribute_page.dart';
import 'package:q_nav/sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MainNavigationBar extends StatefulWidget {
  final String? userId;

  const MainNavigationBar({super.key, required this.userId});

  @override
  State<MainNavigationBar> createState() => MainNavigationBarState();
}

class MainNavigationBarState extends State<MainNavigationBar> {
  final supabase = Supabase.instance.client;
  String? profileImageUrl;
  String? fullName;
  String? username;
  bool isLoading = true;
  int _selectedIndex = 0;

  final List<Widget> _pages = [
    const HomePage(),
    const SearchPage(),
    const ContributePage(),
    const ProfilePage(),
  ];

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  Future<void> _fetchUserData() async {
    try {
      final authUser = supabase.auth.currentUser;
      if (authUser != null && authUser.userMetadata != null) {
        setState(() {
          profileImageUrl = authUser.userMetadata?['avatar_url'] as String?;
          fullName = authUser.userMetadata?['full_name'] as String? ?? 'User';
          username = authUser.userMetadata?['username'] as String? ?? '';
          isLoading = false;
        });
        return;
      }

      if (widget.userId == null) {
        throw Exception('No authenticated user found');
      }

      final userData = await supabase
          .from('users')
          .select('username, first_name, last_name, profile_image')
          .eq('id', widget.userId!)
          .single();

      setState(() {
        profileImageUrl = userData['profile_image'] as String?;
        fullName =
            userData['first_name'] != null && userData['last_name'] != null
            ? '${userData['first_name']} ${userData['last_name']}'
            : 'User';
        username = userData['username'] as String? ?? '';
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to load user data. Please sign in again.'),
        ),
      );
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const SignInScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 20, 20, 20),
      appBar: _selectedIndex == 0
          ? HomeAppBar(
              profileImageUrl: profileImageUrl ?? '',
              fullName: fullName ?? 'User',
              username: username ?? '',
              isLoading: isLoading,
            )
          : null,
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : _pages[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        items: [
          _buildNavBarItem('Home', 'assets/icons/home.png', 0),
          _buildNavBarItem('Search', 'assets/icons/search.png', 1),
          _buildNavBarItem('Contribute', 'assets/icons/contribute.png', 2),
          _buildNavBarItem('Profile', 'assets/icons/profile.png', 3),
        ],
        currentIndex: _selectedIndex,
        type: BottomNavigationBarType.fixed,
        selectedLabelStyle: const TextStyle(fontSize: 12),
        unselectedLabelStyle: const TextStyle(fontSize: 12),
        selectedItemColor: Colors.black,
        unselectedItemColor: Colors.grey,
        backgroundColor: const Color.fromARGB(255, 235, 235, 235),
        elevation: 5,
        iconSize: 24,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        showSelectedLabels: true,
        showUnselectedLabels: true,
      ),
    );
  }

  BottomNavigationBarItem _buildNavBarItem(
    String label,
    String assetPath,
    int index,
  ) {
    return BottomNavigationBarItem(
      icon: Image.asset(
        assetPath,
        color: _selectedIndex == index ? Colors.black : Colors.grey,
        width: 24.0,
        height: 24.0,
      ),
      label: label,
    );
  }
}
