// providers/dependency_injection.dart
import 'package:get/get.dart';
import 'network_controller.dart';
import 'data/error_controller.dart';

class DependencyInjection {
  static void init() {
    Get.put<NetworkController>(NetworkController(), permanent: true);
    Get.put<ErrorController>(ErrorController(), permanent: true);
  }
}
