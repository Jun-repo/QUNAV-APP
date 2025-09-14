// lib/providers/network_controller.dart
// ignore_for_file: unrelated_type_equality_checks

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class NetworkController extends GetxController {
  final Connectivity _connectivity = Connectivity();
  var isConnected = true.obs;
  var hasShownSnackbar = false.obs;

  @override
  void onInit() {
    super.onInit();
    _connectivity.onConnectivityChanged.listen((results) {
      if (results.isNotEmpty) {
        _updateConnectionStatus(results.first);
      }
    });
  }

  void _updateConnectionStatus(ConnectivityResult connectivityResult) {
    if (connectivityResult == ConnectivityResult.none) {
      // No connection
      isConnected.value = false;
      hasShownSnackbar.value = false; // Reset flag to allow showing again
    } else {
      // Connection restored
      if (!isConnected.value) {
        // Only show if previously disconnected
        Get.snackbar(
          'Connection Restored',
          'You’re back online!',
          backgroundColor: Colors.green,
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
          duration: const Duration(seconds: 3),
        );
      }
      isConnected.value = true;

      // Dismiss any open error snackbars
      if (Get.isSnackbarOpen) Get.closeCurrentSnackbar();
    }
  }

  void tryShowSnackbarOnce() {
    if (!isConnected.value && !hasShownSnackbar.value) {
      Get.rawSnackbar(
        messageText: const Text(
          'PLEASE CONNECT TO THE INTERNET',
          style: TextStyle(color: Colors.white, fontSize: 10),
        ),
        isDismissible: false,
        duration: const Duration(seconds: 3),
        backgroundColor: Colors.red[400]!,
        icon: const Icon(Icons.wifi_off, color: Colors.white, size: 18),
        margin: EdgeInsets.zero,
        snackStyle: SnackStyle.GROUNDED,
      );
      hasShownSnackbar.value = true;
    }
  }

  Future<bool> checkNow() async {
    final result = await _connectivity.checkConnectivity();
    return result != ConnectivityResult.none;
  }
}
