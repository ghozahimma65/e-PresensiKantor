import 'package:get/get.dart';
import '../../features/auth/controllers/auth_controller.dart';
import '../../features/admin/controllers/admin_controller.dart';

class AdminBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AuthController>(() => AuthController(), fenix: true);
    Get.lazyPut<AdminController>(() => AdminController());
  }
}
