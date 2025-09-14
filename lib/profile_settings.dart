import 'package:flutter/material.dart';

class ProfileSettings extends StatelessWidget {
  final String profileImageUrl;
  final String fullName;

  const ProfileSettings({
    super.key,
    required this.profileImageUrl,
    required this.fullName,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Card(
            elevation: 8.0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15.0),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    backgroundImage: profileImageUrl.isNotEmpty
                        ? NetworkImage(profileImageUrl, scale: 1.0)
                        : const AssetImage('assets/images/qnav_logo.jpg')
                              as ImageProvider, // Placeholder image
                    radius: 50,
                    onBackgroundImageError: (_, __) {
                      // You can handle the error here, e.g., show a snackbar or log the error
                    },
                  ),
                  const SizedBox(height: 20),
                  Text(
                    fullName,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue,
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
