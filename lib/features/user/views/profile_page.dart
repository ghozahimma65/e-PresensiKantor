import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../auth/controllers/auth_controller.dart';
import '../controllers/attendance_controller.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final authCtrl       = Get.find<AuthController>();
    final attendanceCtrl = Get.find<AttendanceController>();

    return Scaffold(
      backgroundColor: AppColors.offWhite,
      body: CustomScrollView(
        slivers: [
          // ─── SliverAppBar dengan info user ──────────────────────────────────
          SliverAppBar(
            expandedHeight: 240,
            pinned: true,
            backgroundColor: AppColors.primary,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new,
                  color: Colors.white, size: 20),
              onPressed: () => Get.back(),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.logout, color: Colors.white),
                onPressed: authCtrl.logout,
                tooltip: 'Logout',
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: AppColors.headerGradient,
                ),
                child: SafeArea(
                  child: Obx(() {
                    final user = authCtrl.currentUser.value;
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 48),
                        // Avatar
                        Container(
                          width: 82,
                          height: 82,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.15),
                            border: Border.all(
                                color: Colors.white.withValues(alpha: 0.4),
                                width: 2.5),
                          ),
                          child: Center(
                            child: Text(
                              user != null
                                  ? user.name
                                      .substring(0, 1)
                                      .toUpperCase()
                                  : 'U',
                              style: const TextStyle(
                                fontSize: 34,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          user?.name ?? '-',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'NIP: ${user?.nip ?? '-'}',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.white.withValues(alpha: 0.7),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Text(
                            user?.role ?? '-',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    );
                  }),
                ),
              ),
            ),
            title: const Text(
              'Profil Saya',
              style: TextStyle(color: Colors.white, fontSize: 17),
            ),
          ),

          // ─── Stats Row ───────────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Obx(() {
              final all    = attendanceCtrl.myAttendances;
              final hadir  = all.where((a) => a.status == 'Hadir').length;
              final izin   = all.where((a) => a.status == 'Izin').length;
              final sakit  = all.where((a) => a.status == 'Sakit').length;

              return Container(
                margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                padding: const EdgeInsets.symmetric(
                    vertical: 16, horizontal: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Row(
                  children: [
                    _StatItem(
                        label: 'Total Hadir',
                        value: '$hadir',
                        color: AppColors.success),
                    _dividerV(),
                    _StatItem(
                        label: 'Izin',
                        value: '$izin',
                        color: AppColors.warning),
                    _dividerV(),
                    _StatItem(
                        label: 'Sakit',
                        value: '$sakit',
                        color: AppColors.info),
                    _dividerV(),
                    _StatItem(
                        label: 'Total',
                        value: '${all.length}',
                        color: AppColors.primary),
                  ],
                ),
              );
            }),
          ),

          // ─── Section Title ───────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
              child: Row(
                children: [
                  Container(
                    width: 4,
                    height: 18,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Recent Activity History',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ─── Daftar Absensi ──────────────────────────────────────────────────
          Obx(() {
            final list = attendanceCtrl.myAttendances;

            if (list.isEmpty) {
              return SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(40),
                  child: Column(
                    children: [
                      Icon(Icons.assignment_outlined,
                          size: 64,
                           color: AppColors.textLight.withValues(alpha: 0.5)),
                      const SizedBox(height: 12),
                      const Text(
                        'Belum ada riwayat absensi',
                        style: TextStyle(
                          color: AppColors.textLight,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            return SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final item = list[index];
                  return _AttendanceListTile(attendance: item);
                },
                childCount: list.length,
              ),
            );
          }),

          const SliverToBoxAdapter(child: SizedBox(height: 32)),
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
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ─── Attendance List Tile ─────────────────────────────────────────────────────
class _AttendanceListTile extends StatelessWidget {
  const _AttendanceListTile({required this.attendance});

  final dynamic attendance;

  Color _statusColor(String status) {
    switch (status) {
      case 'Hadir':  return AppColors.success;
      case 'Izin':   return AppColors.warning;
      case 'Sakit':  return AppColors.info;
      default:       return AppColors.error;
    }
  }

  IconData _statusIcon(String status) {
    switch (status) {
      case 'Hadir':  return Icons.check_circle;
      case 'Izin':   return Icons.event_note;
      case 'Sakit':  return Icons.local_hospital;
      default:       return Icons.cancel;
    }
  }

  @override
  Widget build(BuildContext context) {
    final dt = DateTime.tryParse(attendance.timestamp as String);
    final dateStr = dt != null
        ? DateFormat('EEEE, d MMM yyyy', 'id_ID').format(dt)
        : '-';
    final timeStr =
        dt != null ? DateFormat('HH:mm').format(dt) : '-';
    final status   = attendance.status as String;
    final color    = _statusColor(status);
    final photoPath = attendance.photoPath as String?;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.divider),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            // Status bar
            Container(
              width: 4,
              decoration: BoxDecoration(
                color: color,
                borderRadius: const BorderRadius.horizontal(
                    left: Radius.circular(12)),
              ),
            ),

            // Content
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Tanggal & Status
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            dateStr,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(_statusIcon(status),
                                  size: 12, color: color),
                              const SizedBox(width: 4),
                              Text(
                                status,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: color,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 4),

                    // Jam
                    Row(
                      children: [
                        const Icon(Icons.access_time,
                            size: 13, color: AppColors.textLight),
                        const SizedBox(width: 4),
                        Text(
                          'Jam: $timeStr WIB',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),

                    // Koordinat
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(Icons.location_on_outlined,
                            size: 13, color: AppColors.textLight),
                        const SizedBox(width: 4),
                        Text(
                          '${(attendance.lat as double).toStringAsFixed(5)}, '
                          '${(attendance.lng as double).toStringAsFixed(5)}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textLight,
                          ),
                        ),
                      ],
                    ),

                    // Tombol Lihat Foto
                    if (photoPath != null && photoPath.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      GestureDetector(
                        onTap: () => _showPhotoDialog(context, photoPath),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.photo_camera,
                                size: 14,
                                color: AppColors.accent),
                            const SizedBox(width: 4),
                            const Text(
                              'Lihat Foto Absensi',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.accent,
                                fontWeight: FontWeight.w600,
                                decoration: TextDecoration.underline,
                                decorationColor: AppColors.accent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showPhotoDialog(BuildContext context, String path) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(20)),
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
                      child: const Center(
                        child: Text('Foto tidak ditemukan'),
                      ),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Tutup'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
