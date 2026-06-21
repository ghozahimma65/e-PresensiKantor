import 'package:get/get.dart';

import '../../features/admin/views/admin_dashboard_page.dart';
import '../../features/auth/views/login_page.dart';
import '../../features/auth/views/register_page.dart';
import '../../features/user/views/home_page.dart';
import '../../features/user/views/profile_page.dart';
import '../../features/user/views/absen_harian_page.dart';
import '../../features/user/views/leave_form_page.dart';
import '../bindings/admin_binding.dart';
import '../bindings/auth_binding.dart';
import '../bindings/user_binding.dart';

abstract class AppRoutes {
  static const String login          = '/login';
  static const String register       = '/register';
  static const String userHome       = '/user/home';
  static const String userProfile    = '/user/profile';
  static const String userAbsen      = '/user/absen';
  static const String userLeave      = '/user/leave';
  static const String adminDashboard = '/admin/dashboard';
}

class AppPages {
  static final List<GetPage<dynamic>> routes = [
    GetPage(
      name: AppRoutes.login,
      page: () => const LoginPage(),
      binding: AuthBinding(),
    ),
    GetPage(
      name: AppRoutes.register,
      page: () => const RegisterPage(),
      binding: AuthBinding(),
    ),
    GetPage(
      name: AppRoutes.userHome,
      page: () => const HomePage(),
      binding: UserBinding(),
      transition: Transition.fadeIn,
    ),
    GetPage(
      name: AppRoutes.userProfile,
      page: () => const ProfilePage(),
      binding: UserBinding(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.userAbsen,
      page: () => const AbsenHarianPage(),
      binding: UserBinding(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.userLeave,
      page: () => const LeaveFormPage(),
      binding: UserBinding(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.adminDashboard,
      page: () => const AdminDashboardPage(),
      binding: AdminBinding(),
      transition: Transition.fadeIn,
    ),
  ];
}
