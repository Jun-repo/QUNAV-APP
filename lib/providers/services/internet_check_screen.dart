// lib/providers/services/internet_check_screen.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:q_nav/main.dart';
import 'package:q_nav/providers/network_controller.dart';

class InternetCheckScreen extends StatefulWidget {
  const InternetCheckScreen({super.key});

  @override
  State<InternetCheckScreen> createState() => _InternetCheckScreenState();
}

class _InternetCheckScreenState extends State<InternetCheckScreen> {
  @override
  void initState() {
    super.initState();
    // Navigate to main app once we have connectivity
    _checkConnectionAndNavigate();
  }

  Future<void> _checkConnectionAndNavigate() async {
    final networkController = Get.find<NetworkController>();
    final isConnected = networkController.isConnected();

    if (isConnected) {
      _navigateToApp();
    }
  }

  void _navigateToApp() {
    Future.delayed(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      Navigator.of(
        context,
      ).pushReplacement(MaterialPageRoute(builder: (_) => const MainApp()));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F5),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircleAvatar(
              radius: 50,
              backgroundColor: Colors.transparent,
              backgroundImage: AssetImage('assets/images/qnav_logo.jpg'),
            ),
            const SizedBox(height: 30),
            const CircularProgressIndicator(),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _checkConnectionAndNavigate,
              child: const Text('RETRY CONNECTION'),
            ),
          ],
        ),
      ),
    );
  }
}
