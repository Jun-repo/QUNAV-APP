import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:q_nav/providers/data/error_controller.dart';
import 'package:q_nav/providers/dependency_injection.dart';
import 'package:q_nav/providers/network_controller.dart';
import 'package:q_nav/sign_in.dart';
import 'package:q_nav/main_navigation_bar.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:email_otp/email_otp.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Get.put(NetworkController());
  // FlutterError.onError = (details) {
  //   FlutterError.presentError(details);
  //   final errorController = Get.find<ErrorController>();
  //   errorController.handleError(details.exception);
  // };

  // Add error handling for Dart/async errors
  PlatformDispatcher.instance.onError = (error, stack) {
    final errorController = Get.find<ErrorController>();
    errorController.handleError(error);
    return true;
  };

  await Supabase.initialize(
    url: 'https://wxfovcqdagzkpseoilln.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Ind4Zm92Y3FkYWd6a3BzZW9pbGxuIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTAzOTM1MTAsImV4cCI6MjA2NTk2OTUxMH0.w7vipOaicoySj2EDrJvk1Uo7_c2EiSqFsMWIjM9vuX8',
  );

  EmailOTP.config(
    appName: 'QNav',
    otpType: OTPType.numeric,
    otpLength: 6,
    emailTheme: EmailTheme.v5,
  );

  EmailOTP.setSMTP(
    host: 'smtp.gmail.com',
    emailPort: EmailPort.port587,
    secureType: SecureType.tls,
    username: 'capstoneprojects4client@gmail.com',
    password: 'zczsmwwwmwqsjmpg',
  );

  EmailOTP.setTemplate(
    template: '''
  <div style="background-color: #f4f4f4; padding: 20px; font-family: Arial, sans-serif;">
    <div style="background-color: #fff; padding: 20px; border-radius: 10px; box-shadow: 0 0 10px rgba(0, 0, 0, 0.1);">
      <h1 style="color: #333;">{{appName}}</h1>
      <p style="color: #333;">Your OTP is <strong>{{otp}}</strong></p>
      <p style="color: #333;">This OTP is valid for 5 minutes.</p>
      <p style="color: #333;">Thank you for using our service.</p>
    </div>
  </div>
  ''',
  );

  DependencyInjection.init();

  runApp(const MainApp());
}

final supabase = Supabase.instance.client;

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Get.find<ErrorController>().reset();
    });
    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Flutter QNAV',
      theme: ThemeData(fontFamily: 'Poppins'),

      home: FutureBuilder<Widget>(
        future: _getInitialScreen(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          if (snapshot.hasError) {
            // Use the error controller to handle the error
            final errorController = Get.find<ErrorController>();
            WidgetsBinding.instance.addPostFrameCallback((_) {
              errorController.handleError(
                snapshot.error,
                onRetry: () {
                  // Retry getting the initial screen
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => const MainApp()),
                  );
                },
              );
            });
            return const SignInScreen();
          }
          return snapshot.data ?? const SignInScreen();
        },
      ),
    );
  }

  Future<Widget> _getInitialScreen() async {
    try {
      debugPrint('Checking Supabase session...');
      final session = supabase.auth.currentSession;
      debugPrint('Session: $session');
      if (session != null && supabase.auth.currentUser != null) {
        final userId = supabase.auth.currentUser!.id;
        debugPrint('User ID: $userId');
        return MainNavigationBar(userId: userId);
      }
      debugPrint('No session found, returning SignInScreen');
      return const SignInScreen();
    } catch (e, stackTrace) {
      debugPrint('Error checking session: $e\n$stackTrace');
      rethrow; // Ensure the error is propagated to FutureBuilder
    }
  }
}
