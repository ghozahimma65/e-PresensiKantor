import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../core/models/reimbursement_model.dart';
import 'reimbursement_form_page.dart';

import '../../../core/database/db_helper.dart';
import '../../../core/models/user_model.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/controllers/auth_controller.dart';
import '../controllers/attendance_controller.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedTab = 0;
  late Timer _clockTimer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    // Update jam untuk tampilan salam real-time
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });

    // Cek profil setelah frame pertama selesai dirender
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkProgressiveProfiling();
    });
  }

  @override
  void dispose() {
    _clockTimer.cancel();
    super.dispose();
  }

  void _checkProgressiveProfiling() {
    final authCtrl = Get.find<AuthController>();
    final user = authCtrl.currentUser.value;
    if (user != null && !user.isAdmin) {
      if (user.jabatan == null || user.jabatan!.isEmpty ||
          user.noHp == null || user.noHp!.isEmpty) {
        _showCompleteProfileDialog(authCtrl, user);
      }
    }
  }

  void _showCompleteProfileDialog(AuthController authCtrl, UserModel user) {
    String? selectedJabatan;
    final List<String> jabatanList = ['Staf IT', 'HRD', 'Keuangan', 'Operasional', 'Marketing', 'Lainnya'];
    final noHpCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    Get.dialog(
      PopScope(
        canPop: false,
        child: StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              backgroundColor: Colors.white,
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.person_pin_rounded, color: AppColors.primary, size: 24),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Lengkapi Profil',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Harap lengkapi jabatan dan nomor HP Anda terlebih dahulu untuk menggunakan aplikasi.',
                        style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 20),
                      DropdownButtonFormField<String>(
                        value: selectedJabatan,
                        decoration: const InputDecoration(
                          labelText: 'Jabatan',
                          prefixIcon: Icon(Icons.work_outline),
                        ),
                        items: jabatanList.map((j) {
                          return DropdownMenuItem<String>(
                            value: j,
                            child: Text(j),
                          );
                        }).toList(),
                        validator: (v) => v == null ? 'Jabatan wajib dipilih' : null,
                        onChanged: (v) {
                          setStateDialog(() {
                            selectedJabatan = v;
                          });
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: noHpCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Nomor HP',
                          prefixIcon: Icon(Icons.phone_outlined),
                          hintText: 'Contoh: 0812XXXXXXXX',
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'Nomor HP wajib diisi';
                          }
                          if (!RegExp(r'^[0-9+]{8,15}$').hasMatch(v.trim())) {
                            return 'Nomor HP tidak valid';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () async {
                      if (formKey.currentState!.validate()) {
                        final jabatan = selectedJabatan ?? '';
                        final noHp = noHpCtrl.text.trim();

                        try {
                          await DatabaseHelper.instance.updateUser(user.id!, {
                            'jabatan': jabatan,
                            'no_hp': noHp,
                          });

                          // Update local UserModel di AuthController
                          final updated = user.copyWith(jabatan: jabatan, noHp: noHp);
                          authCtrl.currentUser.value = updated;

                          Get.back(); // Tutup dialog
                          
                          Get.snackbar(
                            'Profil Dilengkapi',
                            'Terima kasih telah melengkapi profil Anda.',
                            backgroundColor: AppColors.success,
                            colorText: Colors.white,
                            snackPosition: SnackPosition.TOP,
                            margin: const EdgeInsets.all(16),
                            borderRadius: 12,
                          );
                        } catch (e) {
                          Get.snackbar(
                            'Error',
                            'Gagal menyimpan data: $e',
                            backgroundColor: AppColors.error,
                            colorText: Colors.white,
                          );
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text(
                      'SIMPAN DATA',
                      style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                  ),
                ),
              ],
            );
          }
        ),
      ),
      barrierDismissible: false,
    );
  }

  String _getGreeting() {
    final hour = _now.hour;
    if (hour < 11) return 'Selamat Pagi';
    if (hour < 15) return 'Selamat Siang';
    if (hour < 18) return 'Selamat Sore';
    return 'Selamat Malam';
  }

  @override
  Widget build(BuildContext context) {
    final authCtrl       = Get.find<AuthController>();
    final attendanceCtrl = Get.find<AttendanceController>();

    // Refresh data saat halaman diakses
    attendanceCtrl.loadMyAttendances();
    attendanceCtrl.loadMyLeaves();

    return Scaffold(
      body: Obx(() {
        final user = authCtrl.currentUser.value;
        if (user == null) {
          return const Center(child: CircularProgressIndicator());
        }

        switch (_selectedTab) {
          case 0:
            return _buildDashboardTab(user, attendanceCtrl);
          case 1:
            return _buildRiwayatTab(attendanceCtrl);
          case 2:
            return _buildProfilTab(user, authCtrl);
          default:
            return _buildDashboardTab(user, attendanceCtrl);
        }
      }),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedTab,
        onTap: (index) {
          setState(() {
            _selectedTab = index;
          });
        },
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textSecondary,
        showSelectedLabels: true,
        showUnselectedLabels: true,
        backgroundColor: Colors.white,
        elevation: 10,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined),
            activeIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.history_outlined),
            activeIcon: Icon(Icons.history),
            label: 'Riwayat',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profil Saya',
          ),
        ],
      ),
    );
  }

  // ─── TAB 0: DASHBOARD ───────────────────────────────────────────────────────
  Widget _buildDashboardTab(UserModel user, AttendanceController attendanceCtrl) {
    final String todayDateStr = DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(_now);

    return Container(
      color: Colors.grey[50],
      child: Column(
        children: [
          // Header (Navy Gradient Corporate)
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: AppColors.headerGradient,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(32),
                bottomRight: Radius.circular(32),
              ),
            ),
            padding: const EdgeInsets.fromLTRB(24, 64, 24, 32),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: Colors.white.withValues(alpha: 0.15),
                  child: Text(
                    user.name.isNotEmpty ? user.name.substring(0, 1).toUpperCase() : 'U',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _getGreeting(),
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'NIP: ${user.nip} • ${user.jabatan ?? "-"}',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.6),
                              fontSize: 11,
                            ),
                          ),
                          Text(
                            todayDateStr,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.8),
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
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

          // Dashboard Body Content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ─── HERO SECTION: LAKUKAN ABSENSI (Smart Button Card) ───
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.15),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'LAKUKAN ABSENSI HARIAN',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.0,
                              ),
                            ),
                            Icon(
                              Icons.security_outlined,
                              color: Colors.white.withValues(alpha: 0.5),
                              size: 18,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Catat Kehadiran Anda',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Obx(() {
                          final hasIn = attendanceCtrl.hasCheckedInToday;
                          final hasOut = attendanceCtrl.hasCheckedOutToday;
                          String statusText = 'Anda belum absen masuk hari ini.';
                          if (hasIn && !hasOut) {
                            statusText = 'Anda sudah absen masuk. Jangan lupa absen pulang!';
                          } else if (hasIn && hasOut) {
                            statusText = 'Anda sudah menyelesaikan absensi hari ini. Terima kasih!';
                          }
                          return Text(
                            statusText,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.8),
                              fontSize: 12,
                            ),
                          );
                        }),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton.icon(
                            onPressed: () => Get.toNamed(AppRoutes.userAbsen),
                            icon: const Icon(Icons.fingerprint_rounded, size: 20, color: AppColors.primary),
                            label: const Text(
                              'BUKA PANEL ABSENSI',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // ─── ACTION SECTION: PINTASAN LAYANAN ───
                  const Text(
                    'LAYANAN MANDIRI KARYAWAN',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),

                  _buildMenuCard(
                    title: 'Absensi Kehadiran',
                    subtitle: 'Buka panel pencatatan kehadiran masuk & pulang harian',
                    icon: Icons.fingerprint_rounded,
                    iconBgColor: AppColors.primary.withValues(alpha: 0.1),
                    iconColor: AppColors.primary,
                    onTap: () => Get.toNamed(AppRoutes.userAbsen),
                  ),

                  const SizedBox(height: 12),

                  _buildMenuCard(
                    title: 'Ajukan Ijin / Cuti',
                    subtitle: 'Formulir izin ketidakhadiran, sakit, & cuti tahunan',
                    icon: Icons.assignment_turned_in_outlined,
                    iconBgColor: Colors.orange.withValues(alpha: 0.1),
                    iconColor: Colors.orange,
                    onTap: () => Get.toNamed(AppRoutes.userLeave),
                  ),

                  const SizedBox(height: 12),

                  _buildMenuCard(
                    title: 'Klaim Dana (Reimbursement)',
                    subtitle: 'Ajukan penggantian dana operasional & struk belanja',
                    icon: Icons.payments_outlined,
                    iconBgColor: Colors.green.withValues(alpha: 0.1),
                    iconColor: Colors.green,
                    onTap: () => Get.to(() => const ReimbursementFormPage()),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconBgColor,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
          ),
        ],
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: iconBgColor,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            color: iconColor,
            size: 22,
          ),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: AppColors.primary,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
        ),
        trailing: Icon(
          Icons.arrow_forward_ios_rounded,
          color: Colors.grey.shade400,
          size: 14,
        ),
        onTap: onTap,
      ),
    );
  }


  // ─── TAB 1: RIWAYAT TERPADU (3 SUB-TABS) ───────────────────────────────────
  Widget _buildRiwayatTab(AttendanceController attendanceCtrl) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: Colors.grey[50],
        appBar: AppBar(
          title: const Text(
            'Riwayat Saya',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          automaticallyImplyLeading: false,
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.white,
            indicatorWeight: 3,
            labelStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            tabs: [
              Tab(text: 'Presensi', icon: Icon(Icons.fingerprint_rounded, size: 20)),
              Tab(text: 'Ijin/Cuti', icon: Icon(Icons.assignment_turned_in_outlined, size: 20)),
              Tab(text: 'Klaim Dana', icon: Icon(Icons.payments_outlined, size: 20)),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildPresensiSubTab(attendanceCtrl),
            _buildIjinCutiSubTab(attendanceCtrl),
            _buildKlaimDanaSubTab(attendanceCtrl),
          ],
        ),
      ),
    );
  }

  Widget _buildPresensiSubTab(AttendanceController attendanceCtrl) {
    final list = attendanceCtrl.groupedMyAttendances;
    final totalLog = attendanceCtrl.myAttendances.length;
    final countMasuk = list.length;
    final countPulang = list.where((g) => g['pulangTime'] != null).length;

    if (list.isEmpty) {
      return _buildEmptyState('Belum ada riwayat absensi');
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        // Ringkasan Statistik
        Container(
          margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
              ),
            ],
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Row(
            children: [
              _StatItem(
                label: 'Absen Masuk',
                value: '$countMasuk',
                color: AppColors.success,
              ),
              _dividerV(),
              _StatItem(
                label: 'Absen Pulang',
                value: '$countPulang',
                color: AppColors.warning,
              ),
              _dividerV(),
              _StatItem(
                label: 'Total Aktivitas',
                value: '$totalLog',
                color: AppColors.primary,
              ),
            ],
          ),
        ),

        // List
        ...list.map((item) => _AttendanceListTile(attendance: item)),
      ],
    );
  }

  Widget _buildIjinCutiSubTab(AttendanceController attendanceCtrl) {
    final list = attendanceCtrl.myLeaves;
    if (list.isEmpty) {
      return _buildEmptyState('Belum ada riwayat ijin/cuti');
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      itemCount: list.length,
      itemBuilder: (context, index) {
        final leave = list[index];
        final dt = DateTime.tryParse(leave.date);
        final formattedDate = dt != null ? DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(dt) : leave.date;

        Color statusColor = Colors.grey;
        if (leave.status == 'Pending') statusColor = Colors.orange;
        if (leave.status == 'Disetujui' || leave.status == 'Approved') statusColor = AppColors.success;
        if (leave.status == 'Ditolak' || leave.status == 'Rejected') statusColor = AppColors.error;

        Color typeColor = AppColors.info;
        if (leave.type == 'Sakit') typeColor = AppColors.error;
        if (leave.type == 'Cuti') typeColor = AppColors.success;

        // Display translated statuses
        String displayStatus = leave.status;
        if (displayStatus == 'Approved') displayStatus = 'Disetujui';
        if (displayStatus == 'Rejected') displayStatus = 'Ditolak';

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
              ),
            ],
            border: Border.all(color: Colors.grey.shade200),
          ),
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: typeColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      leave.type.toUpperCase(),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: typeColor,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      displayStatus,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: statusColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                formattedDate,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                leave.reason,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildKlaimDanaSubTab(AttendanceController attendanceCtrl) {
    final List<ReimbursementModel> list = attendanceCtrl.myReimbursements;
    if (list.isEmpty) {
      return _buildEmptyState('Belum ada riwayat klaim dana');
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      itemCount: list.length,
      itemBuilder: (context, index) {
        final item = list[index];
        final dt = DateTime.tryParse(item.date);
        final formattedDate = dt != null ? DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(dt) : item.date;

        Color statusColor = Colors.grey;
        if (item.status == 'Pending') statusColor = Colors.orange;
        if (item.status == 'Disetujui') statusColor = AppColors.success;
        if (item.status == 'Ditolak') statusColor = AppColors.error;
        if (item.status == 'Ditransfer') statusColor = const Color(0xFF0D9488); // teal

        final formattedAmount = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format(item.amount);

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
              ),
            ],
            border: Border.all(color: Colors.grey.shade200),
          ),
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    formattedAmount,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      item.status,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: statusColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                formattedDate,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey.shade500,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                item.description,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textPrimary,
                ),
              ),
              if (item.photoPath.isNotEmpty) ...[
                const SizedBox(height: 10),
                InkWell(
                  onTap: () => _showReceiptPhoto(context, item.photoPath),
                  borderRadius: BorderRadius.circular(6),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.photo_camera_outlined, size: 16, color: AppColors.accent),
                      SizedBox(width: 4),
                      Text(
                        'Lihat Struk',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.accent,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              // Tampilkan bukti transfer jika status Ditransfer
              if (item.status == 'Ditransfer' && item.transferReceiptPath != null && item.transferReceiptPath!.isNotEmpty) ...[
                const SizedBox(height: 8),
                InkWell(
                  onTap: () => _showReceiptPhoto(context, item.transferReceiptPath!),
                  borderRadius: BorderRadius.circular(6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.receipt_long_outlined, size: 16, color: Color(0xFF0D9488)),
                      const SizedBox(width: 4),
                      Text(
                        'Lihat Bukti Transfer',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF0D9488),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  void _showReceiptPhoto(BuildContext context, String path) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(vertical: 16),
              alignment: Alignment.center,
              child: const Text(
                'Foto Bukti Struk',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.primary),
              ),
            ),
            ClipRRect(
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
              child: File(path).existsSync()
                  ? InteractiveViewer(
                      minScale: 0.8,
                      maxScale: 5.0,
                      child: Image.file(
                        File(path),
                        fit: BoxFit.contain,
                        width: double.infinity,
                        height: 320,
                      ),
                    )
                  : Container(
                      height: 200,
                      color: AppColors.surface,
                      alignment: Alignment.center,
                      child: const Text('Foto tidak ditemukan'),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Tutup', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.assignment_turned_in_outlined,
            size: 64,
            color: Colors.grey.shade300,
          ),
          const SizedBox(height: 12),
          Text(
            message,
            style: TextStyle(color: Colors.grey.shade500, fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _dividerV() {
    return Container(
      width: 1,
      height: 40,
      color: AppColors.divider,
    );
  }

  // ─── TAB 2: PROFIL (READ-ONLY WITH BOTTOM LOGOUT BUTTON) ───────────────────
  Widget _buildProfilTab(UserModel user, AuthController authCtrl) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('Profil Saya'),
        automaticallyImplyLeading: false,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          children: [
            // Banner & Avatar
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: AppColors.headerGradient,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(24),
                  bottomRight: Radius.circular(24),
                ),
              ),
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundColor: Colors.white.withValues(alpha: 0.15),
                    child: Text(
                      user.name.substring(0, 1).toUpperCase(),
                      style: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    user.name,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'NIP: ${user.nip}',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
            ),

            // Profile fields (Read-Only)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'INFORMASI DATA DIRI',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildProfileTile(Icons.person, 'Nama Karyawan', user.name),
                  const SizedBox(height: 12),
                  _buildProfileTile(Icons.badge, 'NIP (Nomor Induk Pegawai)', user.nip),
                  const SizedBox(height: 12),
                  _buildProfileTile(Icons.work, 'Jabatan', user.jabatan ?? 'Belum diisi'),
                  const SizedBox(height: 12),
                  _buildProfileTile(Icons.phone, 'Nomor HP', user.noHp ?? 'Belum diisi'),
                  const SizedBox(height: 12),
                  _buildProfileTile(Icons.security, 'Role Akses', user.role),
                  const SizedBox(height: 36),

                  // Large logout button at the bottom of Profile Tab
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: authCtrl.logout,
                      icon: const Icon(Icons.logout, color: Colors.white),
                      label: const Text(
                        'Keluar / Logout',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.error,
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileTile(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.01),
            blurRadius: 8,
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primaryLight, size: 22),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey[400],
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.lock_outline, color: Colors.grey, size: 16),
        ],
      ),
    );
  }
}

// ─── Stat Item Widget ─────────────────────────────────────────────────────────
class _StatItem extends StatelessWidget {
  const _StatItem({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ─── Attendance Grouped List Tile ─────────────────────────────────────────────
class _AttendanceListTile extends StatelessWidget {
  const _AttendanceListTile({required this.attendance});

  final Map<String, dynamic> attendance;

  @override
  Widget build(BuildContext context) {
    final dateStr = attendance['date'] as String;
    final dt = DateTime.tryParse(dateStr);
    final formattedDate = dt != null
        ? DateFormat('EEEE, d MMM yyyy', 'id_ID').format(dt)
        : dateStr;

    final masukTime = attendance['masukTime'] as String?;
    final masukStatus = attendance['masukStatus'] as String?;
    final masukPhoto = attendance['masukPhoto'] as String?;
    final masukLat = attendance['masukLat'] as double?;
    final masukLng = attendance['masukLng'] as double?;

    final pulangTime = attendance['pulangTime'] as String?;
    final pulangStatus = attendance['pulangStatus'] as String?;
    final pulangPhoto = attendance['pulangPhoto'] as String?;
    final pulangLat = attendance['pulangLat'] as double?;
    final pulangLng = attendance['pulangLng'] as double?;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Date Header
          Row(
            children: [
              const Icon(Icons.calendar_today_outlined, size: 16, color: AppColors.primaryMedium),
              const SizedBox(width: 8),
              Text(
                formattedDate,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, thickness: 1),
          const SizedBox(height: 14),

          // Masuk & Pulang Layout
          Row(
            children: [
              // Masuk
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ABSEN MASUK',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textSecondary,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Text(
                          masukTime ?? '--:--',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: masukTime != null ? AppColors.primary : AppColors.textLight,
                          ),
                        ),
                        if (masukStatus != null) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: (masukStatus == 'Telat' ? AppColors.error : AppColors.success).withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              masukStatus,
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                color: masukStatus == 'Telat' ? AppColors.error : AppColors.success,
                              ),
                            ),
                          ),
                        ]
                      ],
                    ),
                    if (masukPhoto != null && masukPhoto.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      InkWell(
                        onTap: () => _showPhotoDialog(context, 'Foto Absen Masuk', masukPhoto, masukLat, masukLng),
                        borderRadius: BorderRadius.circular(6),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.photo_camera_outlined, size: 14, color: AppColors.accent),
                            SizedBox(width: 4),
                            Text(
                              'Lihat Foto',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.accent,
                                fontWeight: FontWeight.bold,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Divider
              Container(width: 1, height: 60, color: AppColors.divider),
              const SizedBox(width: 16),

              // Pulang
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ABSEN PULANG',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textSecondary,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Text(
                          pulangTime ?? '--:--',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: pulangTime != null ? AppColors.primary : AppColors.textLight,
                          ),
                        ),
                        if (pulangStatus != null) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: (pulangStatus.contains('Lembur') ? Colors.purple : AppColors.success).withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              pulangStatus,
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                color: pulangStatus.contains('Lembur') ? Colors.purple : AppColors.success,
                              ),
                            ),
                          ),
                        ]
                      ],
                    ),
                    if (pulangPhoto != null && pulangPhoto.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      InkWell(
                        onTap: () => _showPhotoDialog(context, 'Foto Absen Pulang', pulangPhoto, pulangLat, pulangLng),
                        borderRadius: BorderRadius.circular(6),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.photo_camera_outlined, size: 14, color: AppColors.accent),
                            SizedBox(width: 4),
                            Text(
                              'Lihat Foto',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.accent,
                                fontWeight: FontWeight.bold,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showPhotoDialog(BuildContext context, String title, String path, double? lat, double? lng) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(vertical: 16),
              alignment: Alignment.center,
              child: Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.primary),
              ),
            ),
            ClipRRect(
              child: File(path).existsSync()
                  ? InteractiveViewer(
                      minScale: 0.8,
                      maxScale: 5.0,
                      child: Image.file(
                        File(path),
                        fit: BoxFit.contain,
                        width: double.infinity,
                        height: 320,
                      ),
                    )
                  : Container(
                      height: 200,
                      color: AppColors.surface,
                      alignment: Alignment.center,
                      child: const Text('Foto tidak ditemukan'),
                    ),
            ),
            if (lat != null && lng != null)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  'Koordinat: ${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}',
                  style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Tutup', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
