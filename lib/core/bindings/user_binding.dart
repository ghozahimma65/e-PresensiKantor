import 'package:get/get.dart';
import '../../features/auth/controllers/auth_controller.dart';
import '../../features/user/controllers/attendance_controller.dart';

class UserBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AuthController>(() => AuthController(), fenix: true);
    Get.lazyPut<AttendanceController>(() => AttendanceController());
  }
}
