import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:q_nav/profile_settings.dart';

class HomeAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String? profileImageUrl;
  final String? fullName;
  final String? username;
  final bool isLoading;

  const HomeAppBar({
    super.key,
    this.profileImageUrl,
    this.fullName,
    this.username,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Blur background layer
        ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 100.0, sigmaY: 100.0),

            child: Container(
              height: preferredSize.height + MediaQuery.of(context).padding.top,

              color: const Color.fromARGB(49, 14, 255, 42),
            ),
          ),
        ),
        AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: const Text(
            'QuNav',
            style: TextStyle(
              color: Color.fromARGB(255, 255, 255, 255),
              fontWeight: FontWeight.bold,
            ),
          ),
          actions: [
            if (!isLoading &&
                (profileImageUrl?.isNotEmpty == true ||
                    (username?.isNotEmpty == true)))
              GestureDetector(
                onTap: () {
                  Get.to(
                    () => ProfileSettings(
                      profileImageUrl: profileImageUrl?.isNotEmpty == true
                          ? profileImageUrl!
                          : (username!.isNotEmpty
                                ? username![0].toUpperCase()
                                : ''),
                      fullName: fullName ?? 'User',
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12.0),
                  child: CircleAvatar(
                    backgroundColor: Colors.green,
                    radius: 22,
                    child: CircleAvatar(
                      radius: 20,
                      backgroundImage: profileImageUrl?.isNotEmpty == true
                          ? NetworkImage(profileImageUrl!)
                          : null,
                      backgroundColor: profileImageUrl?.isNotEmpty != true
                          ? Colors.blue
                          : Colors.transparent,
                      child:
                          profileImageUrl?.isNotEmpty != true &&
                              username?.isNotEmpty == true
                          ? Text(
                              username![0].toUpperCase(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            )
                          : null,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
