// ignore_for_file: use_build_context_synchronously

import 'package:email_otp/email_otp.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart'; // Add GetX import
import 'package:google_sign_in/google_sign_in.dart';
import 'package:q_nav/main_navigation_bar.dart';
import 'package:q_nav/sign_in.dart';
import 'package:q_nav/providers/services/otp_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final supabase = Supabase.instance.client;
  final _googleSignIn = GoogleSignIn(
    serverClientId:
        '812446850186-jeomjk36h256nm8pf98giddcugr37stg.apps.googleusercontent.com',
  );
  final _emailController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  String? _validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter an email';
    }
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(value)) {
      return 'Please enter a valid email';
    }
    return null;
  }

  Future<void> _sendOTP() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      final success = await EmailOTP.sendOTP(
        email: _emailController.text.trim(),
      );

      Navigator.pop(context);

      if (success) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('✅ OTP has been sent')));

        if (mounted) {
          // Use GetX navigation
          Get.to(() => OtpScreen(email: _emailController.text.trim()));
        }
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('❌ Failed to send OTP')));
      }
    } catch (e) {
      Navigator.pop(context);
      debugPrint('OTP Error: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: ${e.toString()}')));
    }
  }

  Future<void> _signUpWithGoogle() async {
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      final googleUser = await _googleSignIn.signIn();
      final googleAuth = await googleUser?.authentication;
      final accessToken = googleAuth?.accessToken;
      final idToken = googleAuth?.idToken;

      if (accessToken == null || idToken == null) {
        throw 'Authentication failed';
      }

      final response = await supabase.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
        accessToken: accessToken,
      );

      final user = response.user;
      Navigator.pop(context); // Close the loading dialog

      if (user != null) {
        debugPrint('Signed up/in with Google as: ${user.email}');
        // Check if user exists in the `users` table
        final userData = await supabase
            .from('users')
            .select('id')
            .eq('id', user.id)
            .maybeSingle();

        if (userData == null) {
          // Generate a unique username
          String username = user.email?.split('@').first ?? 'user_${user.id}';
          // Check for username uniqueness
          int suffix = 1;
          var existingUser = await supabase
              .from('users')
              .select('username')
              .eq('username', username)
              .maybeSingle();
          while (existingUser != null) {
            username = '${user.email?.split('@').first}_${suffix++}';
            existingUser = await supabase
                .from('users')
                .select('username')
                .eq('username', username)
                .maybeSingle();
          }

          // Insert new user into `users` table
          await supabase.from('users').insert({
            'id': user.id,
            'email': user.email,
            'password_hash': null,
            'created_at': DateTime.now().toIso8601String(),
            'first_name': googleUser?.displayName?.split(' ').first ?? '',
            'last_name': (googleUser?.displayName?.split(' ').length ?? 0) > 1
                ? googleUser?.displayName?.split(' ').sublist(1).join(' ')
                : '',
            'username': username,
            'phone': null,
          });
        }

        // Navigate to MainNavigationBar using GetX
        if (mounted) {
          Get.offAll(() => MainNavigationBar(userId: user.id));
        }
      } else {
        throw 'No user returned after Google sign-in.';
      }
    } catch (e) {
      Navigator.pop(context);
      debugPrint('Google sign-up error: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: ${e.toString()}')));
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (mounted) {
              Get.off(() => const SignInScreen());
            }
          },
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 50),
              const Text(
                'Getting Started\nwith QNav! 😄',
                style: TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                "Let's Create an Account for You",
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
              const SizedBox(height: 32),
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    Card(
                      child: TextFormField(
                        controller: _emailController,
                        validator: _validateEmail,
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.mail),
                          hintText: 'Email Address',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.all(
                              Radius.circular(10.0),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _sendOTP,
                      style: ElevatedButton.styleFrom(
                        foregroundColor: Colors.white,
                        backgroundColor: Colors.black,
                        minimumSize: const Size(double.infinity, 50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10.0),
                        ),
                      ),
                      child: const Text('Send Code'),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(child: Divider(color: Colors.grey[400])),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 8.0),
                          child: Text(
                            'Or',
                            style: TextStyle(color: Colors.grey),
                          ),
                        ),
                        Expanded(child: Divider(color: Colors.grey[400])),
                      ],
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _signUpWithGoogle,
                      icon: Image.asset(
                        'assets/icons/google.png',
                        height: 24,
                        width: 24,
                      ),
                      label: const Text('Sign Up with Google'),
                      style: ElevatedButton.styleFrom(
                        foregroundColor: Colors.black,
                        backgroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 50),
                        side: const BorderSide(color: Colors.grey),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10.0),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text("Already Have an Account?"),
                        TextButton(
                          onPressed: () {
                            if (mounted) {
                              Get.off(() => const SignInScreen());
                            }
                          },
                          child: const Text(
                            'Sign In',
                            style: TextStyle(
                              color: Colors.black,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
