// error_controller.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class ErrorController extends GetxController {
  bool _hasShown = false;

  void handleError(dynamic error, {VoidCallback? onRetry}) {
    debugPrint('Error: $error');

    if (!_hasShown) {
      _hasShown = true;

      Get.rawSnackbar(
        messageText: const Text(
          'Something went wrong. Please try again.',
          style: TextStyle(color: Colors.white, fontSize: 12),
        ),
        duration: const Duration(seconds: 3),
        isDismissible: true,
        backgroundColor: Colors.red,
        icon: const Icon(Icons.error_outline, color: Colors.white),
        snackStyle: SnackStyle.GROUNDED,
        margin: EdgeInsets.zero,
        mainButton: onRetry != null
            ? TextButton(
                onPressed: () {
                  _hasShown = false;
                  Get.closeCurrentSnackbar();
                  onRetry();
                },
                child: const Text(
                  'RETRY',
                  style: TextStyle(color: Colors.white),
                ),
              )
            : null,
      );
    }
  }

  /// Call this after screen loads or user interacts
  void reset() {
    _hasShown = false;
  }
}
