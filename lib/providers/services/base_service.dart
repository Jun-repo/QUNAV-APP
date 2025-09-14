// lib/providers/services/base_service.dart
import 'package:get/get.dart';
import 'package:q_nav/providers/data/error_controller.dart';

class BaseService {
  final errorController = Get.find<ErrorController>();

  Future<T> handleApiCall<T>(
    Future<T> Function() apiCall, {
    Future<void> Function()? onRetry,
  }) async {
    try {
      return await apiCall();
    } catch (e) {
      errorController.handleError(
        e,
        onRetry: onRetry != null ? () async => await onRetry() : null,
      );
      rethrow;
    }
  }
}
