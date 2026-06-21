import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:intl/intl.dart';

import '../../../core/database/db_helper.dart';
import '../../../core/models/attendance_model.dart';
import '../../../core/models/leave_model.dart';
import '../../../core/models/reimbursement_model.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/controllers/auth_controller.dart';
import '../controllers/admin_controller.dart';

// ════════════════════════════════════════════════════════════════════════════════
// MAIN DASHBOARD PAGE — "CONTROL CENTER"
// ════════════════════════════════════════════════════════════════════════════════
class AdminDashboardPage extends StatelessWidget {
  const AdminDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final authCtrl  = Get.find<AuthController>();
    final adminCtrl = Get.find<AdminController>();

    // Load statistics from database when dashboard is loaded
    adminCtrl.loadSummaryStats();

    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Admin Dashboard',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: Colors.white70),
            onPressed: authCtrl.logout,
            tooltip: 'Logout',
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ─── Welcome Card ─────────────────────────────────────────────
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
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
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: AppColors.primary.withValues(alpha: 0.08),
                        child: const Icon(
                          Icons.admin_panel_settings_rounded,
                          color: AppColors.primary,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Selamat Datang,',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Obx(() => Text(
                              authCtrl.currentUser.value?.name ?? 'Administrator',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            )),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // ─── Ringkasan Hari Ini Label ──────────────────────────────────
                Row(
                  children: [
                    Container(
                      width: 4,
                      height: 16,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'RINGKASAN HARI INI',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // ─── Summary Cards ────────────────────────────────────────────
                Obx(() => Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    SizedBox(
                      width: (screenWidth - 40 - 12) / 2,
                      child: _SummaryCard(
                        title: 'Total Karyawan',
                        value: adminCtrl.totalUsers.value.toString(),
                        icon: Icons.group_outlined,
                        iconColor: AppColors.accentLight,
                      ),
                    ),
                    SizedBox(
                      width: (screenWidth - 40 - 12) / 2,
                      child: _SummaryCard(
                        title: 'Hadir Hari Ini',
                        value: adminCtrl.todayAttendances.value.toString(),
                        icon: Icons.how_to_reg_outlined,
                        iconColor: AppColors.success,
                      ),
                    ),
                  ],
                )),

                const SizedBox(height: 28),

                // ─── Menu Utama Label ──────────────────────────────────────────
                Row(
                  children: [
                    Container(
                      width: 4,
                      height: 16,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'MENU UTAMA ADMINISTRASI',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // ─── Menu Cards ────────────────────────────────────────────────
                // 1. Atur Lokasi Kantor
                _MenuCard(
                  title: 'Atur Lokasi Kantor',
                  subtitle: 'Kelola koordinat GPS & radius absen',
                  icon: Icons.map_rounded,
                  onTap: () => Get.to(
                    () => AdminMapScreen(),
                    transition: Transition.rightToLeft,
                  ),
                ),

                // 2. Kelola Data Karyawan
                _MenuCard(
                  title: 'Kelola Data Karyawan',
                  subtitle: 'Lihat daftar, edit, & hapus karyawan',
                  icon: Icons.people_alt_rounded,
                  onTap: () => Get.to(
                    () => const ManageEmployeeScreen(),
                    transition: Transition.rightToLeft,
                  ),
                ),

                // 3. Kelola Pengajuan Cuti & Ijin
                _MenuCard(
                  title: 'Kelola Pengajuan Cuti & Ijin',
                  subtitle: 'Persetujuan Sakit, Ijin, & Cuti',
                  icon: Icons.assignment_late_rounded,
                  onTap: () => Get.to(
                    () => AdminLeavesScreen(),
                    transition: Transition.rightToLeft,
                  ),
                ),

                // 4. Kelola Klaim Dana
                _MenuCard(
                  title: 'Kelola Klaim Dana',
                  subtitle: 'Persetujuan Reimbursement / Klaim Struk',
                  icon: Icons.payments_rounded,
                  onTap: () => Get.to(
                    () => AdminReimbursementsScreen(),
                    transition: Transition.rightToLeft,
                  ),
                ),

                // 5. Monitor Kehadiran
                _MenuCard(
                  title: 'Monitor Kehadiran',
                  subtitle: 'Status hadir karyawan hari ini (real-time)',
                  icon: Icons.monitor_heart_rounded,
                  onTap: () => Get.to(
                    () => const AdminMonitorKehadiranScreen(),
                    transition: Transition.rightToLeft,
                  ),
                ),

                // 6. Pusat Riwayat Data
                _MenuCard(
                  title: 'Pusat Riwayat Data',
                  subtitle: 'Riwayat Kehadiran, Cuti & Klaim Dana',
                  icon: Icons.history_rounded,
                  onTap: () => Get.to(
                    () => const AdminRiwayatScreen(),
                    transition: Transition.rightToLeft,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Summary Card Widget ──────────────────────────────────────────────────────
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.iconColor,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0D1B3E), // Deep Navy
            Color(0xFF1E4D8C), // Corporate Blue
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Icon(icon, color: iconColor, size: 20),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

// ─── Navigation Menu Card Widget ──────────────────────────────────────────────
class _MenuCard extends StatelessWidget {
  const _MenuCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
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
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            color: AppColors.primary,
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
}

// ════════════════════════════════════════════════════════════════════════════════
// SCREEN 1: ADMIN MAP SCREEN — "Atur Lokasi Kantor"
// ════════════════════════════════════════════════════════════════════════════════
class AdminMapScreen extends StatelessWidget {
  AdminMapScreen({super.key});

  final AdminController ctrl = Get.find<AdminController>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Atur Lokasi Kantor',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Get.back(),
        ),
      ),
      body: Stack(
        children: [
          // ─── Full-screen Map ────────────────────────────────────────────────
          Positioned.fill(
            bottom: 230, // Leave room for bottom control panel
            child: Obx(() {
              final office = ctrl.officeLocation.value;
              if (office == null) {
                return const Center(child: CircularProgressIndicator());
              }

              return FlutterMap(
                mapController: ctrl.mapController,
                options: MapOptions(
                  initialCenter: LatLng(office.lat, office.lng),
                  initialZoom: 17,
                  onTap: (tapPosition, latLng) => ctrl.onMapTap(latLng),
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.drag |
                        InteractiveFlag.pinchZoom |
                        InteractiveFlag.doubleTapZoom,
                  ),
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.geopresen',
                  ),
                  CircleLayer(
                    circles: [
                      CircleMarker(
                        point: LatLng(office.lat, office.lng),
                        radius: office.radius,
                        useRadiusInMeter: true,
                        color: const Color(0x332563EB),
                        borderColor: const Color(0xFF2563EB),
                        borderStrokeWidth: 2,
                      ),
                    ],
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: LatLng(office.lat, office.lng),
                        width: 40,
                        height: 40,
                        child: const Icon(
                          Icons.business,
                          color: AppColors.primary,
                          size: 32,
                        ),
                      ),
                    ],
                  ),
                ],
              );
            }),
          ),

          // ─── Map Tap Overlay Tip ──────────────────────────────────────────
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Row(
                children: [
                  Icon(Icons.touch_app, color: Colors.white, size: 16),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Tap pada peta untuk memindahkan lokasi kantor',
                      style: TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ─── Bottom Panel (White Panel with coordinates) ─────────────────────
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 15,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.location_on, color: AppColors.primary, size: 18),
                      SizedBox(width: 8),
                      Text(
                        'Titik Koordinat Terpilih',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: ctrl.latCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true, signed: true),
                          decoration: const InputDecoration(
                            labelText: 'Latitude',
                            prefixIcon: Icon(Icons.straighten, size: 18),
                            contentPadding: EdgeInsets.symmetric(
                                horizontal: 12, vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: ctrl.lngCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true, signed: true),
                          decoration: const InputDecoration(
                            labelText: 'Longitude',
                            prefixIcon: Icon(Icons.straighten, size: 18),
                            contentPadding: EdgeInsets.symmetric(
                                horizontal: 12, vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 90,
                        child: TextFormField(
                          controller: ctrl.radiusCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Radius (m)',
                            prefixIcon: Icon(Icons.radar, size: 18),
                            contentPadding: EdgeInsets.symmetric(
                                horizontal: 8, vertical: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Obx(() => SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton.icon(
                          onPressed: ctrl.isLoading.value
                              ? null
                              : ctrl.saveOfficeLocation,
                          icon: ctrl.isLoading.value
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                      color: Colors.white, strokeWidth: 2),
                                )
                              : const Icon(Icons.save_outlined, size: 18),
                          label: const Text('SIMPAN LOKASI KANTOR'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      )),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════════
// SCREEN 2: ADMIN HISTORY SCREEN — "Data Presensi Karyawan"
// ════════════════════════════════════════════════════════════════════════════════
class AdminHistoryScreen extends StatelessWidget {
  AdminHistoryScreen({super.key});

  final AdminController ctrl = Get.find<AdminController>();

  @override
  Widget build(BuildContext context) {
    // Refresh attendances when opening the history view
    ctrl.loadAllAttendances();

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Data Presensi Karyawan',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Get.back(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white70),
            onPressed: () {
              ctrl.loadAllAttendances();
              ctrl.loadSummaryStats();
            },
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Column(
        children: [
          // ─── Header info bar ─────────────────────────────────────────────
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Row(
              children: [
                const Icon(Icons.group_outlined,
                    color: AppColors.primary, size: 20),
                const SizedBox(width: 8),
                Obx(() => Expanded(
                      child: Text(
                        'Total: ${ctrl.groupedAllAttendances.length} riwayat harian',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    )),
              ],
            ),
          ),
          const Divider(height: 1),

          // ─── Attendance List ──────────────────────────────────────────────
          Expanded(
            child: Obx(() {
              if (ctrl.isLoading.value && ctrl.allAttendances.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }

              final list = ctrl.groupedAllAttendances;

              if (list.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.assignment_turned_in_outlined,
                        size: 64,
                        color: AppColors.textLight.withValues(alpha: 0.4),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Belum ada data absensi',
                        style: TextStyle(color: AppColors.textLight),
                      ),
                    ],
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: ctrl.loadAllAttendances,
                child: ListView.builder(
                  padding: const EdgeInsets.only(bottom: 24, top: 8),
                  itemCount: list.length,
                  itemBuilder: (context, index) {
                    final item = list[index];
                    return _AdminGroupedAttendanceCard(
                      item: item,
                      ctrl: ctrl,
                    );
                  },
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

// ─── Admin Grouped Attendance Card Widget ─────────────────────────────────────────────
class _AdminGroupedAttendanceCard extends StatelessWidget {
  const _AdminGroupedAttendanceCard({
    required this.item,
    required this.ctrl,
  });

  final Map<String, dynamic> item;
  final AdminController ctrl;

  void _showPhoto(BuildContext context, String title, String path, double? lat, double? lng) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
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
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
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

  @override
  Widget build(BuildContext context) {
    final dateStr = item['date'] as String;
    final dt = DateTime.tryParse(dateStr);
    final formattedDate = dt != null ? DateFormat('EEEE, d MMM yyyy', 'id_ID').format(dt) : dateStr;

    final userName = item['userName'] as String;
    final userNip = item['userNip'] as String;

    final masukId = item['masukId'] as int?;
    final masukTime = item['masukTime'] as String?;
    final masukStatus = item['masukStatus'] as String?;
    final masukPhoto = item['masukPhoto'] as String?;
    final masukLat = item['masukLat'] as double?;
    final masukLng = item['masukLng'] as double?;

    final pulangId = item['pulangId'] as int?;
    final pulangTime = item['pulangTime'] as String?;
    final pulangStatus = item['pulangStatus'] as String?;
    final pulangPhoto = item['pulangPhoto'] as String?;
    final pulangLat = item['pulangLat'] as double?;
    final pulangLng = item['pulangLng'] as double?;

    final masukAttendance = masukId != null
        ? AttendanceModel(
            id: masukId,
            userId: item['userId'] as int,
            timestamp: '$dateStr ${masukTime ?? ""}',
            lat: masukLat ?? 0.0,
            lng: masukLng ?? 0.0,
            photoPath: masukPhoto,
            status: masukStatus ?? 'Hadir',
            userName: userName,
            userNip: userNip,
          )
        : null;

    final pulangAttendance = pulangId != null
        ? AttendanceModel(
            id: pulangId,
            userId: item['userId'] as int,
            timestamp: '$dateStr ${pulangTime ?? ""}',
            lat: pulangLat ?? 0.0,
            lng: pulangLng ?? 0.0,
            photoPath: pulangPhoto,
            status: pulangStatus ?? 'Tepat Waktu',
            userName: userName,
            userNip: userNip,
          )
        : null;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Karyawan info
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.primary.withValues(alpha: 0.08),
                child: Text(
                  userName.isNotEmpty ? userName.substring(0, 1).toUpperCase() : 'U',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      userName,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      'NIP: $userNip • $formattedDate',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, thickness: 1),
          const SizedBox(height: 14),

          // Masuk & Pulang Columns
          Row(
            children: [
              // Masuk column
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ABSEN MASUK',
                      style: TextStyle(
                        fontSize: 10,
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
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: masukTime != null ? AppColors.primary : AppColors.textLight,
                          ),
                        ),
                        if (masukStatus != null) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                            decoration: BoxDecoration(
                              color: (masukStatus == 'Telat' ? AppColors.error : AppColors.success).withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              masukStatus,
                              style: TextStyle(
                                fontSize: 8,
                                fontWeight: FontWeight.bold,
                                color: masukStatus == 'Telat' ? AppColors.error : AppColors.success,
                              ),
                            ),
                          ),
                        ]
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        if (masukPhoto != null && masukPhoto.isNotEmpty) ...[
                          InkWell(
                            onTap: () => _showPhoto(context, 'Foto Absen Masuk', masukPhoto, masukLat, masukLng),
                            borderRadius: BorderRadius.circular(6),
                            child: const Row(
                              children: [
                                Icon(Icons.photo_camera_outlined, size: 14, color: AppColors.accent),
                                SizedBox(width: 4),
                                Text(
                                  'Foto',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.accent,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        if (masukAttendance != null) ...[
                          if (masukPhoto != null && masukPhoto.isNotEmpty)
                            const SizedBox(width: 12),
                          PopupMenuButton<String>(
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            onSelected: (value) {
                              if (value == 'edit') {
                                ctrl.showEditStatusDialog(masukAttendance);
                              } else if (value == 'delete') {
                                ctrl.deleteAttendance(masukAttendance.id!);
                              }
                            },
                            itemBuilder: (_) => [
                              const PopupMenuItem(
                                value: 'edit',
                                child: Row(
                                  children: [
                                    Icon(Icons.edit_outlined, size: 16),
                                    SizedBox(width: 8),
                                    Text('Edit Status'),
                                  ],
                                ),
                              ),
                              const PopupMenuItem(
                                value: 'delete',
                                child: Row(
                                  children: [
                                    Icon(Icons.delete_outline, size: 16, color: AppColors.error),
                                    SizedBox(width: 8),
                                    Text('Hapus', style: TextStyle(color: AppColors.error)),
                                  ],
                                ),
                              ),
                            ],
                            child: const Row(
                              children: [
                                Icon(Icons.more_horiz_rounded, size: 14, color: AppColors.textSecondary),
                                SizedBox(width: 2),
                                Text(
                                  'Aksi',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),

              // Divider
              Container(width: 1, height: 60, color: AppColors.divider),
              const SizedBox(width: 16),

              // Pulang column
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ABSEN PULANG',
                      style: TextStyle(
                        fontSize: 10,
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
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: pulangTime != null ? AppColors.primary : AppColors.textLight,
                          ),
                        ),
                        if (pulangStatus != null) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                            decoration: BoxDecoration(
                              color: (pulangStatus.contains('Lembur') ? Colors.purple : AppColors.success).withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              pulangStatus,
                              style: TextStyle(
                                fontSize: 8,
                                fontWeight: FontWeight.bold,
                                color: pulangStatus.contains('Lembur') ? Colors.purple : AppColors.success,
                              ),
                            ),
                          ),
                        ]
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        if (pulangPhoto != null && pulangPhoto.isNotEmpty) ...[
                          InkWell(
                            onTap: () => _showPhoto(context, 'Foto Absen Pulang', pulangPhoto, pulangLat, pulangLng),
                            borderRadius: BorderRadius.circular(6),
                            child: const Row(
                              children: [
                                Icon(Icons.photo_camera_outlined, size: 14, color: AppColors.accent),
                                SizedBox(width: 4),
                                Text(
                                  'Foto',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.accent,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        if (pulangAttendance != null) ...[
                          if (pulangPhoto != null && pulangPhoto.isNotEmpty)
                            const SizedBox(width: 12),
                          PopupMenuButton<String>(
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            onSelected: (value) {
                              if (value == 'delete') {
                                ctrl.deleteAttendance(pulangAttendance.id!);
                              }
                            },
                            itemBuilder: (_) => [
                              const PopupMenuItem(
                                value: 'delete',
                                child: Row(
                                  children: [
                                    Icon(Icons.delete_outline, size: 16, color: AppColors.error),
                                    SizedBox(width: 8),
                                    Text('Hapus', style: TextStyle(color: AppColors.error)),
                                  ],
                                ),
                              ),
                            ],
                            child: const Row(
                              children: [
                                Icon(Icons.more_horiz_rounded, size: 14, color: AppColors.textSecondary),
                                SizedBox(width: 2),
                                Text(
                                  'Aksi',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════════
// SCREEN 3: MANAGE EMPLOYEE SCREEN — "Kelola Data Karyawan"
// ════════════════════════════════════════════════════════════════════════════════
class ManageEmployeeScreen extends StatefulWidget {
  const ManageEmployeeScreen({super.key});

  @override
  State<ManageEmployeeScreen> createState() => _ManageEmployeeScreenState();
}

class _ManageEmployeeScreenState extends State<ManageEmployeeScreen> {
  late Future<List<Map<String, dynamic>>> _employeesFuture;

  @override
  void initState() {
    super.initState();
    _refreshList();
  }

  void _refreshList() {
    setState(() {
      _employeesFuture = DatabaseHelper.instance.getAllUsers();
    });
  }

  Future<void> _deleteUser(int id, String name) async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Hapus Karyawan'),
        content: Text('Yakin ingin menghapus data karyawan "$name"?'),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Get.back(result: true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Yakin'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await DatabaseHelper.instance.deleteUser(id);
      _refreshList();
      Get.snackbar(
        'Berhasil',
        'Data karyawan $name berhasil dihapus.',
        backgroundColor: AppColors.success,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
      );
    }
  }

  void _showAddEmployeeDialog() {
    final nameCtrl = TextEditingController();
    final nipCtrl = TextEditingController();
    final passwordCtrl = TextEditingController();
    final jabatanCtrl = TextEditingController();
    final noHpCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: Colors.white,
        title: const Text('Tambah Karyawan Baru', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary)),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Nama Lengkap', prefixIcon: Icon(Icons.person_outline)),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: nipCtrl,
                  decoration: const InputDecoration(labelText: 'NIP', prefixIcon: Icon(Icons.badge_outlined)),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'NIP wajib diisi' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: passwordCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Password', prefixIcon: Icon(Icons.lock_outline)),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Password wajib diisi';
                    if (v.length < 6) return 'Password minimal 6 karakter';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: jabatanCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Jabatan', prefixIcon: Icon(Icons.work_outline)),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Jabatan wajib diisi' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: noHpCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Nomor HP', prefixIcon: Icon(Icons.phone_outlined)),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Nomor HP wajib diisi' : null,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                final confirmed = await Get.dialog<bool>(
                  AlertDialog(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    title: const Text('Konfirmasi'),
                    content: const Text('Apakah Anda yakin ingin menambah data karyawan baru ini?'),
                    actions: [
                      TextButton(onPressed: () => Get.back(result: false), child: const Text('Batal')),
                      ElevatedButton(onPressed: () => Get.back(result: true), child: const Text('Yakin')),
                    ],
                  ),
                );

                if (confirmed == true) {
                  try {
                    await DatabaseHelper.instance.insertUser({
                      'name': nameCtrl.text.trim(),
                      'nip': nipCtrl.text.trim(),
                      'password': passwordCtrl.text.trim(),
                      'role': 'User',
                      'jabatan': jabatanCtrl.text.trim(),
                      'no_hp': noHpCtrl.text.trim(),
                    });
                    Get.back(); // Tutup dialog form tambah
                    _refreshList();
                    Get.snackbar(
                      'Berhasil',
                      'Karyawan baru berhasil ditambahkan.',
                      backgroundColor: AppColors.success,
                      colorText: Colors.white,
                    );
                  } catch (e) {
                    if (e.toString().contains('UNIQUE')) {
                      Get.snackbar('Gagal', 'NIP sudah terdaftar.', backgroundColor: AppColors.error, colorText: Colors.white);
                    } else {
                      Get.snackbar('Error', e.toString(), backgroundColor: AppColors.error, colorText: Colors.white);
                    }
                  }
                }
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _showEditEmployeeDialog(int id, String currentName, String currentNip, String? currentJabatan, String? currentNoHp) {
    final nameCtrl = TextEditingController(text: currentName);
    final nipCtrl = TextEditingController(text: currentNip);
    final jabatanCtrl = TextEditingController(text: currentJabatan ?? '');
    final noHpCtrl = TextEditingController(text: currentNoHp ?? '');
    final formKey = GlobalKey<FormState>();

    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: Colors.white,
        title: const Text('Edit Data Karyawan', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary)),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Nama Lengkap', prefixIcon: Icon(Icons.person_outline)),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: nipCtrl,
                  decoration: const InputDecoration(labelText: 'NIP', prefixIcon: Icon(Icons.badge_outlined)),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'NIP wajib diisi' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: jabatanCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Jabatan', prefixIcon: Icon(Icons.work_outline)),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Jabatan wajib diisi' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: noHpCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Nomor HP', prefixIcon: Icon(Icons.phone_outlined)),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Nomor HP wajib diisi' : null,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                final confirmed = await Get.dialog<bool>(
                  AlertDialog(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    title: const Text('Konfirmasi'),
                    content: const Text('Apakah Anda yakin ingin mengubah data karyawan ini?'),
                    actions: [
                      TextButton(onPressed: () => Get.back(result: false), child: const Text('Batal')),
                      ElevatedButton(onPressed: () => Get.back(result: true), child: const Text('Yakin')),
                    ],
                  ),
                );

                if (confirmed == true) {
                  try {
                    await DatabaseHelper.instance.updateUser(id, {
                      'name': nameCtrl.text.trim(),
                      'nip': nipCtrl.text.trim(),
                      'jabatan': jabatanCtrl.text.trim(),
                      'no_hp': noHpCtrl.text.trim(),
                    });
                    Get.back(); // Tutup dialog form edit
                    _refreshList();
                    Get.snackbar(
                      'Berhasil',
                      'Data karyawan berhasil diperbarui.',
                      backgroundColor: AppColors.success,
                      colorText: Colors.white,
                    );
                  } catch (e) {
                    Get.snackbar('Error', e.toString(), backgroundColor: AppColors.error, colorText: Colors.white);
                  }
                }
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Kelola Data Karyawan',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Get.back(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _refreshList,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddEmployeeDialog,
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.person_add_alt_1_rounded, color: Colors.white),
        label: const Text('Tambah Karyawan', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _employeesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final allUsers = snapshot.data ?? [];
          final employees = allUsers.where((u) => u['role'] == 'User').toList();

          if (employees.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.people_outline,
                    size: 64,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Belum ada data karyawan',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
                  ),
                ],
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 88), // Padding bawah agar FAB tidak menutupi list terakhir
            itemCount: employees.length,
            separatorBuilder: (context, index) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final user = employees[index];
              final id = user['id'] as int;
              final name = user['name'] as String? ?? '-';
              final nip = user['nip'] as String? ?? '-';
              final jabatan = user['jabatan'] as String?;
              final noHp = user['no_hp'] as String?;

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
                  leading: CircleAvatar(
                    radius: 22,
                    backgroundColor: AppColors.primary.withValues(alpha: 0.08),
                    child: Text(
                      name.isNotEmpty ? name.substring(0, 1).toUpperCase() : 'U',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  title: Text(
                    name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'NIP: $nip\nJabatan: ${jabatan ?? "-"}\nNo. HP: ${noHp ?? "-"}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                        height: 1.3,
                      ),
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, color: AppColors.accent),
                        onPressed: () => _showEditEmployeeDialog(id, name, nip, jabatan, noHp),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: AppColors.error),
                        onPressed: () => _deleteUser(id, name),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════════
// SCREEN 4: ADMIN LEAVES SCREEN — "Kelola Pengajuan Ijin"
// ════════════════════════════════════════════════════════════════════════════════
class AdminLeavesScreen extends StatelessWidget {
  AdminLeavesScreen({super.key});

  final AdminController ctrl = Get.find<AdminController>();

  @override
  Widget build(BuildContext context) {
    ctrl.loadLeaves();

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Kelola Pengajuan Ijin',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Get.back(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white70),
            onPressed: () => ctrl.loadLeaves(),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Obx(() {
        if (ctrl.isLoading.value && ctrl.allLeaves.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        final List<LeaveModel> pendingList = ctrl.pendingLeaves;

        if (pendingList.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.check_circle_outline_rounded,
                  size: 64,
                  color: AppColors.success.withValues(alpha: 0.4),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Tidak ada pengajuan ijin pending',
                  style: TextStyle(color: AppColors.textLight, fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: pendingList.length,
          itemBuilder: (context, index) {
            final leave = pendingList[index];
            final dt = DateTime.tryParse(leave.date);
            final formattedDate = dt != null ? DateFormat('EEEE, d MMM yyyy', 'id_ID').format(dt) : leave.date;

            Color typeColor = AppColors.info;
            if (leave.type == 'Sakit') typeColor = AppColors.error;
            if (leave.type == 'Cuti') typeColor = AppColors.success;

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                  ),
                ],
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
                      Text(
                        formattedDate,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    leave.userName ?? 'Karyawan',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    'NIP: ${leave.userNip ?? "-"}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade100),
                    ),
                    child: Text(
                      leave.reason,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textPrimary,
                        height: 1.4,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => ctrl.updateLeaveStatusAdmin(leave.id!, 'Ditolak'),
                          icon: const Icon(Icons.close_rounded, size: 16, color: AppColors.error),
                          label: const Text('TOLAK', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.bold)),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppColors.error),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => ctrl.updateLeaveStatusAdmin(leave.id!, 'Disetujui'),
                          icon: const Icon(Icons.check_rounded, size: 16, color: Colors.white),
                          label: const Text('SETUJUI', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.success,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      }),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════════
// SCREEN 5: ADMIN REIMBURSEMENTS SCREEN — "Kelola Klaim Dana"
// ════════════════════════════════════════════════════════════════════════════════
class AdminReimbursementsScreen extends StatelessWidget {
  AdminReimbursementsScreen({super.key});

  final AdminController ctrl = Get.find<AdminController>();

  void _showReceiptDialog(BuildContext context, String path) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(vertical: 16),
              alignment: Alignment.center,
              child: const Text(
                'Bukti Struk Transaksi',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.primary),
              ),
            ),
            ClipRRect(
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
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

  @override
  Widget build(BuildContext context) {
    ctrl.loadReimbursements();

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Kelola Klaim Dana',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Get.back(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white70),
            onPressed: () => ctrl.loadReimbursements(),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Obx(() {
        if (ctrl.isLoading.value && ctrl.allReimbursements.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        final List<ReimbursementModel> pendingList = ctrl.pendingReimbursements;

        if (pendingList.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.check_circle_outline_rounded,
                  size: 64,
                  color: AppColors.success.withValues(alpha: 0.4),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Tidak ada klaim dana pending',
                  style: TextStyle(color: AppColors.textLight, fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: pendingList.length,
          itemBuilder: (context, index) {
            final item = pendingList[index];
            final dt = DateTime.tryParse(item.date);
            final formattedDate = dt != null ? DateFormat('EEEE, d MMM yyyy', 'id_ID').format(dt) : item.date;
            final formattedAmount = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format(item.amount);

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                  ),
                ],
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
                      Text(
                        formattedDate,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    item.userName ?? 'Karyawan',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    'NIP: ${item.userNip ?? "-"}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade100),
                    ),
                    child: Text(
                      item.description,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textPrimary,
                        height: 1.4,
                      ),
                    ),
                  ),
                  if (item.rekening != null && item.rekening!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.account_balance_outlined, size: 14, color: AppColors.textSecondary),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Rekening: ${item.rekening}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      ElevatedButton.icon(
                        onPressed: () => _showReceiptDialog(context, item.photoPath),
                        icon: const Icon(Icons.receipt_long, size: 16, color: Colors.white),
                        label: const Text('LIHAT STRUK', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => ctrl.updateReimbursementStatusAdmin(item.id!, 'Ditolak'),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppColors.error),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          child: const Text('REJECT', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.bold)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => ctrl.updateReimbursementStatusAdmin(item.id!, 'Disetujui'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.success,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          child: const Text('ACCEPT', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      }),
    );
  }
}


// ════════════════════════════════════════════════════════════════════════════════
// SCREEN 6: ADMIN MONITOR KEHADIRAN — "Status Hadir Karyawan Hari Ini"
// ════════════════════════════════════════════════════════════════════════════════
class AdminMonitorKehadiranScreen extends StatefulWidget {
  const AdminMonitorKehadiranScreen({super.key});

  @override
  State<AdminMonitorKehadiranScreen> createState() => _AdminMonitorKehadiranScreenState();
}

class _AdminMonitorKehadiranScreenState extends State<AdminMonitorKehadiranScreen> {
  late Future<List<Map<String, dynamic>>> _statusFuture;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    setState(() {
      _statusFuture = DatabaseHelper.instance.getTodayStatusPerUser();
    });
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Hadir':
        return AppColors.success;
      case 'Belum Absen':
        return AppColors.textSecondary;
      case 'Sakit':
        return AppColors.error;
      case 'Cuti':
        return AppColors.accentLight;
      default:
        return AppColors.info;
    }
  }

  IconData _statusIcon(String status) {
    switch (status) {
      case 'Hadir':
        return Icons.how_to_reg_rounded;
      case 'Belum Absen':
        return Icons.pending_outlined;
      case 'Sakit':
        return Icons.sick_outlined;
      case 'Cuti':
        return Icons.beach_access_rounded;
      default:
        return Icons.assignment_return_outlined;
    }
  }

  void _showAttendancePhotoDialog(BuildContext context, String name, String? photoPath) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 8, 16),
              child: Row(
                children: [
                  const Icon(Icons.photo_camera_rounded, color: AppColors.primary, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Foto Absen: $name',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: AppColors.primary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            if (photoPath != null && File(photoPath).existsSync())
              ClipRRect(
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
                child: InteractiveViewer(
                  minScale: 0.8,
                  maxScale: 5.0,
                  child: Image.file(
                    File(photoPath),
                    fit: BoxFit.contain,
                    width: double.infinity,
                    height: 340,
                  ),
                ),
              )
            else
              Container(
                height: 180,
                alignment: Alignment.center,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.no_photography_outlined, size: 48, color: Colors.grey.shade400),
                    const SizedBox(height: 8),
                    const Text('Foto tidak ditemukan', style: TextStyle(color: AppColors.textLight)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final dateStr = '${today.day}/${today.month}/${today.year}';

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Monitor Kehadiran',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white),
            ),
            Text(
              'Hari ini, $dateStr',
              style: const TextStyle(fontSize: 11, color: Colors.white70),
            ),
          ],
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Get.back(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white70),
            onPressed: _load,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _statusFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final list = snapshot.data ?? [];

          if (list.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.people_outline, size: 64, color: Colors.grey.shade400),
                  const SizedBox(height: 12),
                  const Text('Belum ada data karyawan', style: TextStyle(color: AppColors.textLight)),
                ],
              ),
            );
          }

          final hadirCount = list.where((e) => e['status'] == 'Hadir').length;
          final belumCount = list.where((e) => e['status'] == 'Belum Absen').length;
          final sakitCount = list.where((e) => e['status'] == 'Sakit').length;
          final cutiCount  = list.where((e) => e['status'] == 'Cuti').length;
          final izinCount  = list.where((e) => e['status'] == 'Izin').length;

          return Column(
            children: [
              // ─── Summary Strip ───────────────────────────────────────────
              Container(
                color: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _MonitorChip(label: 'Hadir', count: hadirCount, color: AppColors.success),
                    _MonitorChip(label: 'Belum', count: belumCount, color: AppColors.textSecondary),
                    _MonitorChip(label: 'Sakit', count: sakitCount, color: AppColors.error),
                    _MonitorChip(label: 'Cuti', count: cutiCount, color: AppColors.accentLight),
                    _MonitorChip(label: 'Izin', count: izinCount, color: AppColors.info),
                  ],
                ),
              ),
              const Divider(height: 1),

              // ─── Employee List ───────────────────────────────────────────
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async => _load(),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final emp = list[index];
                      final status = emp['status'] as String;
                      final statusColor = _statusColor(status);
                      final statusIcon = _statusIcon(status);
                      final checkIn = emp['checkInTime'] as String?;
                      final checkOut = emp['checkOutTime'] as String?;
                      final checkInPhoto = emp['checkInPhoto'] as String?;
                      final name = emp['name'] as String;

                      return Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.grey.shade200),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 22,
                              backgroundColor: statusColor.withValues(alpha: 0.12),
                              child: Text(
                                name.substring(0, 1).toUpperCase(),
                                style: TextStyle(
                                  color: statusColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),

                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: AppColors.textPrimary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    '${emp['jabatan'] ?? "-"} • NIP: ${emp['nip']}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (checkIn != null) ...[
                                    const SizedBox(height: 4),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 4,
                                      children: [
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(Icons.login_rounded, size: 12, color: AppColors.success),
                                            const SizedBox(width: 4),
                                            Text(
                                              'Masuk: $checkIn',
                                              style: const TextStyle(fontSize: 11, color: AppColors.success, fontWeight: FontWeight.w600),
                                            ),
                                          ],
                                        ),
                                        if (checkOut != null)
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(Icons.logout_rounded, size: 12, color: AppColors.textSecondary),
                                              const SizedBox(width: 4),
                                              Text(
                                                'Pulang: $checkOut',
                                                style: const TextStyle(fontSize: 11, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                                              ),
                                            ],
                                          ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),

                            const SizedBox(width: 6),

                            // Camera button for Hadir employees
                            if (status == 'Hadir') ...[
                              IconButton(
                                icon: Icon(
                                  Icons.photo_camera_outlined,
                                  color: checkInPhoto != null ? AppColors.primary : Colors.grey.shade400,
                                  size: 22,
                                ),
                                tooltip: 'Lihat Foto Absen',
                                onPressed: () => _showAttendancePhotoDialog(context, name, checkInPhoto),
                              ),
                            ],

                            // Status badge
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: statusColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(statusIcon, size: 12, color: statusColor),
                                  const SizedBox(width: 4),
                                  Text(
                                    status,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: statusColor,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}



// ════════════════════════════════════════════════════════════════════════════════
// SCREEN 7: PUSAT RIWAYAT DATA ADMIN (3 Tabs)
// ════════════════════════════════════════════════════════════════════════════════
class AdminRiwayatScreen extends StatelessWidget {
  const AdminRiwayatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: Colors.grey[50],
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
            onPressed: () => Get.back(),
          ),
          title: const Text(
            'Pusat Riwayat Data',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white),
          ),
          bottom: const TabBar(
            indicatorColor: Colors.white,
            indicatorWeight: 3,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white60,
            labelStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            unselectedLabelStyle: TextStyle(fontSize: 12),
            tabs: [
              Tab(icon: Icon(Icons.fingerprint, size: 18), text: 'Kehadiran'),
              Tab(icon: Icon(Icons.beach_access_rounded, size: 18), text: 'Cuti & Ijin'),
              Tab(icon: Icon(Icons.payments_rounded, size: 18), text: 'Klaim Dana'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _RiwayatKehadiranTab(),
            _RiwayatCutiTab(),
            _RiwayatKlaimTab(),
          ],
        ),
      ),
    );
  }
}

// ─── TAB 1: RIWAYAT KEHADIRAN ─────────────────────────────────────────────────
class _RiwayatKehadiranTab extends StatelessWidget {
  _RiwayatKehadiranTab();

  final AdminController ctrl = Get.find<AdminController>();

  void _showPhotoDialog(BuildContext context, String title, String? path) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 8, 16),
              child: Row(
                children: [
                  const Icon(Icons.photo_camera_rounded, color: AppColors.primary, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.primary),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            if (path != null && File(path).existsSync())
              ClipRRect(
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
                child: InteractiveViewer(
                  minScale: 0.8,
                  maxScale: 5.0,
                  child: Image.file(
                    File(path),
                    fit: BoxFit.contain,
                    width: double.infinity,
                    height: 340,
                  ),
                ),
              )
            else
              Container(
                height: 180,
                alignment: Alignment.center,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.no_photography_outlined, size: 48, color: Colors.grey.shade400),
                    const SizedBox(height: 8),
                    const Text('Foto tidak tersedia', style: TextStyle(color: AppColors.textLight)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (ctrl.isLoading.value) {
        return const Center(child: CircularProgressIndicator());
      }
      final groups = ctrl.groupedAllAttendances;
      if (groups.isEmpty) {
        return const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.fingerprint, size: 64, color: Colors.grey),
              SizedBox(height: 12),
              Text('Belum ada data kehadiran', style: TextStyle(color: AppColors.textLight)),
            ],
          ),
        );
      }

      return RefreshIndicator(
        onRefresh: () => ctrl.loadAllAttendances(),
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: groups.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final item = groups[index];
            final dateStr = item['date'] as String;
            final dt = DateTime.tryParse(dateStr);
            final formattedDate = dt != null
                ? DateFormat('EEEE, d MMM yyyy', 'id_ID').format(dt)
                : dateStr;

            final userName = item['userName'] as String;
            final userNip  = item['userNip']  as String;
            final masukTime   = item['masukTime']   as String?;
            final masukStatus = item['masukStatus'] as String?;
            final masukPhoto  = item['masukPhoto']  as String?;
            final pulangTime  = item['pulangTime']  as String?;
            final pulangPhoto = item['pulangPhoto'] as String?;

            return Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.grey.shade200),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8)],
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header: nama + tanggal
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                        child: Text(
                          userName.substring(0, 1).toUpperCase(),
                          style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(userName,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textPrimary),
                                overflow: TextOverflow.ellipsis),
                            Text('NIP: $userNip • $formattedDate',
                                style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                overflow: TextOverflow.ellipsis),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Divider(height: 1),
                  const SizedBox(height: 10),

                  // Masuk row
                  if (masukTime != null)
                    _AttendanceTimeRow(
                      label: 'Masuk',
                      time: masukTime,
                      status: masukStatus,
                      color: AppColors.success,
                      icon: Icons.login_rounded,
                      hasPhoto: masukPhoto != null,
                      onPhotoTap: () => _showPhotoDialog(context, 'Foto Absen Masuk – $userName', masukPhoto),
                    ),

                  if (masukTime != null && pulangTime != null) const SizedBox(height: 6),

                  // Pulang row
                  if (pulangTime != null)
                    _AttendanceTimeRow(
                      label: 'Pulang',
                      time: pulangTime,
                      status: null,
                      color: AppColors.textSecondary,
                      icon: Icons.logout_rounded,
                      hasPhoto: pulangPhoto != null,
                      onPhotoTap: () => _showPhotoDialog(context, 'Foto Absen Pulang – $userName', pulangPhoto),
                    ),

                  if (masukTime == null && pulangTime == null)
                    const Text('Tidak ada data waktu', style: TextStyle(color: AppColors.textLight, fontSize: 12)),
                ],
              ),
            );
          },
        ),
      );
    });
  }
}

class _AttendanceTimeRow extends StatelessWidget {
  const _AttendanceTimeRow({
    required this.label,
    required this.time,
    required this.status,
    required this.color,
    required this.icon,
    required this.hasPhoto,
    required this.onPhotoTap,
  });

  final String label;
  final String time;
  final String? status;
  final Color color;
  final IconData icon;
  final bool hasPhoto;
  final VoidCallback onPhotoTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 6),
        Text('$label: ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
        Text(time, style: const TextStyle(fontSize: 12, color: AppColors.textPrimary)),
        if (status != null) ...[
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: (status == 'Tepat Waktu' ? AppColors.success : Colors.orange).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(5),
            ),
            child: Text(
              status!,
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.bold,
                color: status == 'Tepat Waktu' ? AppColors.success : Colors.orange,
              ),
            ),
          ),
        ],
        const Spacer(),
        if (hasPhoto)
          InkWell(
            onTap: onPhotoTap,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.photo_camera_outlined, size: 13, color: AppColors.primary),
                  SizedBox(width: 3),
                  Text('Foto', style: TextStyle(fontSize: 11, color: AppColors.primary, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          )
        else
          const Text('–', style: TextStyle(fontSize: 12, color: AppColors.textLight)),
      ],
    );
  }
}

// ─── TAB 2: RIWAYAT CUTI & IJIN ──────────────────────────────────────────────
class _RiwayatCutiTab extends StatelessWidget {
  _RiwayatCutiTab();

  final AdminController ctrl = Get.find<AdminController>();

  Color _leaveStatusColor(String status) {
    switch (status) {
      case 'Disetujui': return AppColors.success;
      case 'Ditolak':   return AppColors.error;
      default:          return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (ctrl.isLoading.value) {
        return const Center(child: CircularProgressIndicator());
      }
      final list = ctrl.allLeaves;
      if (list.isEmpty) {
        return const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.beach_access_rounded, size: 64, color: Colors.grey),
              SizedBox(height: 12),
              Text('Belum ada pengajuan cuti', style: TextStyle(color: AppColors.textLight)),
            ],
          ),
        );
      }

      return RefreshIndicator(
        onRefresh: () => ctrl.loadLeaves(),
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: list.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final leave = list[index];
            final dt = DateTime.tryParse(leave.date);
            final formattedDate = dt != null
                ? DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(dt)
                : leave.date;
            final statusColor = _leaveStatusColor(leave.status);

            return Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.grey.shade200),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8)],
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              leave.userName ?? 'Karyawan',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${leave.type} • $formattedDate',
                              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          leave.status,
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: statusColor),
                        ),
                      ),
                    ],
                  ),
                  if (leave.reason.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        leave.reason,
                        style: const TextStyle(fontSize: 12, color: AppColors.textPrimary, height: 1.4),
                      ),
                    ),
                  ],
                  // Show approve/reject only for Pending
                  if (leave.status == 'Pending') ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => ctrl.updateLeaveStatusAdmin(leave.id!, 'Ditolak'),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: AppColors.error),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            child: const Text('Tolak', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.bold, fontSize: 12)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () => ctrl.updateLeaveStatusAdmin(leave.id!, 'Disetujui'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.success,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            child: const Text('Setujui', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      );
    });
  }
}

// ─── TAB 3: RIWAYAT KLAIM DANA ────────────────────────────────────────────────
class _RiwayatKlaimTab extends StatelessWidget {
  _RiwayatKlaimTab();

  final AdminController ctrl = Get.find<AdminController>();

  Color _claimStatusColor(String status) {
    switch (status) {
      case 'Disetujui':  return AppColors.success;
      case 'Ditolak':    return AppColors.error;
      case 'Ditransfer': return const Color(0xFF0D9488);
      default:           return Colors.orange;
    }
  }

  void _showPhotoDialog(BuildContext context, String title, String path) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 8, 16),
              child: Row(
                children: [
                  const Icon(Icons.receipt_long_outlined, color: AppColors.primary, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(title,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.primary),
                        overflow: TextOverflow.ellipsis),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            ClipRRect(
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
              child: File(path).existsSync()
                  ? InteractiveViewer(
                      minScale: 0.8,
                      maxScale: 5.0,
                      child: Image.file(
                        File(path),
                        fit: BoxFit.contain,
                        width: double.infinity,
                        height: 340,
                      ),
                    )
                  : Container(
                      height: 180,
                      alignment: Alignment.center,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.broken_image_outlined, size: 48, color: Colors.grey.shade400),
                          const SizedBox(height: 8),
                          const Text('Foto tidak ditemukan', style: TextStyle(color: AppColors.textLight)),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (ctrl.isLoading.value) {
        return const Center(child: CircularProgressIndicator());
      }
      final list = ctrl.allReimbursements;
      if (list.isEmpty) {
        return const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.payments_rounded, size: 64, color: Colors.grey),
              SizedBox(height: 12),
              Text('Belum ada data klaim dana', style: TextStyle(color: AppColors.textLight)),
            ],
          ),
        );
      }

      return RefreshIndicator(
        onRefresh: () => ctrl.loadReimbursements(),
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: list.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final item = list[index];
            final dt = DateTime.tryParse(item.date);
            final formattedDate = dt != null
                ? DateFormat('d MMM yyyy', 'id_ID').format(dt)
                : item.date;
            final formattedAmount = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format(item.amount);
            final statusColor = _claimStatusColor(item.status);

            return Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.grey.shade200),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8)],
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.userName ?? 'Karyawan',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
                            ),
                            Text(
                              '$formattedAmount • $formattedDate',
                              style: const TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w600),
                            ),
                          ],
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
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: statusColor),
                        ),
                      ),
                    ],
                  ),
                  if (item.description.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(item.description, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4)),
                  ],
                  if (item.rekening != null && item.rekening!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.account_balance_outlined, size: 13, color: AppColors.textSecondary),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            'Rekening: ${item.rekening}',
                            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 10),
                  // Photo buttons
                  Row(
                    children: [
                      if (item.photoPath.isNotEmpty)
                        _PhotoBtn(
                          label: 'Lihat Struk',
                          icon: Icons.photo_camera_outlined,
                          color: AppColors.accent,
                          onTap: () => _showPhotoDialog(context, 'Bukti Struk – ${item.userName}', item.photoPath),
                        ),
                      if (item.photoPath.isNotEmpty && item.transferReceiptPath != null)
                        const SizedBox(width: 10),
                      if (item.transferReceiptPath != null && item.transferReceiptPath!.isNotEmpty)
                        _PhotoBtn(
                          label: 'Bukti Transfer',
                          icon: Icons.receipt_long_outlined,
                          color: const Color(0xFF0D9488),
                          onTap: () => _showPhotoDialog(context, 'Bukti Transfer – ${item.userName}', item.transferReceiptPath!),
                        ),
                    ],
                  ),
                  // Action buttons for Pending
                  if (item.status == 'Pending') ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => ctrl.updateReimbursementStatusAdmin(item.id!, 'Ditolak'),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: AppColors.error),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            child: const Text('Tolak', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.bold, fontSize: 12)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () => ctrl.updateReimbursementStatusAdmin(item.id!, 'Disetujui'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.success,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            child: const Text('Transfer', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      );
    });
  }
}

class _PhotoBtn extends StatelessWidget {
  const _PhotoBtn({required this.label, required this.icon, required this.color, required this.onTap});
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
            Text(label, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

class _MonitorChip extends StatelessWidget {
  const _MonitorChip({required this.label, required this.count, required this.color});
  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            count.toString(),
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: color,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}
