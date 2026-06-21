import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import '../../../core/database/db_helper.dart';
import '../../../core/models/user_model.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/theme/app_theme.dart';

class AuthController extends GetxController {
  // ─── Observable state ──────────────────────────────────────────────────────
  final Rx<UserModel?> currentUser = Rx<UserModel?>(null);
  final RxBool isLoading          = false.obs;
  final RxString selectedRole     = 'User'.obs;

  // ─── Form Controllers ───────────────────────────────────────────────────────
  final TextEditingController loginNipCtrl      = TextEditingController();
  final TextEditingController loginPassCtrl     = TextEditingController();
  final TextEditingController regNameCtrl       = TextEditingController();
  final TextEditingController regNipCtrl        = TextEditingController();
  final TextEditingController regPassCtrl       = TextEditingController();
  final TextEditingController regConfirmPassCtrl = TextEditingController();

  // ─── Visibility toggles ────────────────────────────────────────────────────
  final RxBool loginPassVisible  = false.obs;
  final RxBool regPassVisible    = false.obs;
  final RxBool regConfirmVisible = false.obs;

  final DatabaseHelper _db = DatabaseHelper.instance;
  final box = GetStorage();

  // ────────────────────────────────────────────────────────────────────────────
  @override
  void onInit() {
    super.onInit();
    _restoreSession();
  }

  @override
  void onClose() {
    loginNipCtrl.dispose();
    loginPassCtrl.dispose();
    regNameCtrl.dispose();
    regNipCtrl.dispose();
    regPassCtrl.dispose();
    regConfirmPassCtrl.dispose();
    super.onClose();
  }

  // ─── Session Restore ────────────────────────────────────────────────────────
  Future<void> _restoreSession() async {
    final int? savedId = box.read<int>('userId');
    if (savedId == null) return;

    final data = await _db.getUserById(savedId);
    if (data != null) {
      currentUser.value = UserModel.fromMap(data);
    }
  }

  bool get isLoggedIn => currentUser.value != null;

  // ─── LOGIN ──────────────────────────────────────────────────────────────────
  Future<void> login() async {
    final nip      = loginNipCtrl.text.trim();
    final password = loginPassCtrl.text.trim();

    if (nip.isEmpty || password.isEmpty) {
      _showSnackbar(
        'Peringatan',
        'NIP dan Password tidak boleh kosong.',
        isError: true,
      );
      return;
    }

    isLoading.value = true;

    try {
      final data = await _db.getUserByNip(nip);

      if (data == null) {
        _showSnackbar('Login Gagal', 'NIP tidak ditemukan.', isError: true);
        return;
      }

      if (data['password'] != password) {
        _showSnackbar('Login Gagal', 'Password salah.', isError: true);
        return;
      }

      final user = UserModel.fromMap(data);
      currentUser.value = user;

      // Simpan session
      box.write('isLoggedIn', true);
      box.write('role', user.role);
      box.write('userId', user.id);
      box.write('nip', user.nip);

      _clearLoginFields();

      if (user.isAdmin) {
        Get.offAllNamed(AppRoutes.adminDashboard);
      } else {
        Get.offAllNamed(AppRoutes.userHome);
      }
    } catch (e) {
      _showSnackbar('Error', e.toString(), isError: true);
    } finally {
      isLoading.value = false;
    }
  }

  // ─── REGISTER ───────────────────────────────────────────────────────────────
  Future<void> register() async {
    final name     = regNameCtrl.text.trim();
    final nip      = regNipCtrl.text.trim();
    final password = regPassCtrl.text.trim();
    final confirm  = regConfirmPassCtrl.text.trim();

    if (name.isEmpty || nip.isEmpty || password.isEmpty || confirm.isEmpty) {
      _showSnackbar('Peringatan', 'Semua field wajib diisi.', isError: true);
      return;
    }

    if (password != confirm) {
      _showSnackbar('Peringatan', 'Konfirmasi password tidak cocok.',
          isError: true);
      return;
    }

    if (password.length < 6) {
      _showSnackbar('Peringatan', 'Password minimal 6 karakter.',
          isError: true);
      return;
    }

    isLoading.value = true;

    try {
      await _db.insertUser({
        'name': name,
        'nip': nip,
        'password': password,
        'role': 'User',
      });

      _clearRegisterFields();
      
      Get.defaultDialog(
        title: "Sukses",
        middleText: "Akun berhasil dibuat. Silakan login.",
        textConfirm: "OK",
        confirmTextColor: Colors.white,
        buttonColor: AppColors.primary,
        onConfirm: () {
          Get.back(); // Tutup dialog
          Get.back(); // Kembali ke halaman Login
        },
        barrierDismissible: false,
      );
    } catch (e) {
      if (e.toString().contains('UNIQUE')) {
        _showSnackbar('Gagal', 'NIP sudah terdaftar.', isError: true);
      } else {
        _showSnackbar('Error', e.toString(), isError: true);
      }
    } finally {
      isLoading.value = false;
    }
  }

  // ─── LOGOUT ─────────────────────────────────────────────────────────────────
  Future<void> logout() async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Konfirmasi Logout'),
        content: const Text('Apakah Anda yakin ingin keluar?'),
        actions: [
          TextButton(
              onPressed: () => Get.back(result: false),
              child: const Text('Batal')),
          ElevatedButton(
              onPressed: () => Get.back(result: true),
              child: const Text('Logout')),
        ],
      ),
    );

    if (confirmed != true) return;

    currentUser.value = null;
    await box.erase();

    Get.offAllNamed(AppRoutes.login);
  }

  // ─── CHECK LOGIN STATUS ─────────────────────────────────────────────────────
  Future<String> checkLoginStatus() async {
    final bool isLoggedIn = box.read<bool>('isLoggedIn') ?? false;
    if (isLoggedIn) {
      final int? userId = box.read<int>('userId');
      if (userId != null) {
        final data = await _db.getUserById(userId);
        if (data != null) {
          currentUser.value = UserModel.fromMap(data);
        }
      }
      final String? role = box.read<String>('role');
      if (role == 'Admin') {
        return AppRoutes.adminDashboard;
      } else {
        return AppRoutes.userHome;
      }
    } else {
      return AppRoutes.login;
    }
  }

  // ─── Helpers ────────────────────────────────────────────────────────────────
  void _clearLoginFields() {
    loginNipCtrl.clear();
    loginPassCtrl.clear();
  }

  void _clearRegisterFields() {
    regNameCtrl.clear();
    regNipCtrl.clear();
    regPassCtrl.clear();
    regConfirmPassCtrl.clear();
    selectedRole.value = 'User';
  }

  void _showSnackbar(String title, String message, {required bool isError}) {
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.TOP,
      backgroundColor: isError
          ? const Color(0xFFEF4444)
          : const Color(0xFF10B981),
      colorText: const Color(0xFFFFFFFF),
      margin: const EdgeInsets.all(16),
      borderRadius: 12,
      duration: const Duration(seconds: 3),
      icon: Icon(
        isError ? Icons.error_outline : Icons.check_circle_outline,
        color: const Color(0xFFFFFFFF),
      ),
    );
  }
}
