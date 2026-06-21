import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../controllers/attendance_controller.dart';

class AbsenHarianPage extends StatefulWidget {
  const AbsenHarianPage({super.key});

  @override
  State<AbsenHarianPage> createState() => _AbsenHarianPageState();
}

class _AbsenHarianPageState extends State<AbsenHarianPage> {
  late Timer _clockTimer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _clockTimer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final attendanceCtrl = Get.find<AttendanceController>();

    // Refresh data saat layar dibuka
    attendanceCtrl.loadMyAttendances();

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => Get.back(),
        ),
        title: const Text(
          'ABSEN HARIAN',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            letterSpacing: 2,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          // ─── FlutterMap fullscreen ────────────────────────────────────────
          Obx(() {
            final office = attendanceCtrl.officeLocation.value;

            if (office == null) {
              return Container(
                color: AppColors.primary,
                child: const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                ),
              );
            }

            return FlutterMap(
              options: MapOptions(
                initialCenter: LatLng(office.lat, office.lng),
                initialZoom: 17,
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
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
                    // Marker kantor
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
                    // Marker posisi user
                    if (attendanceCtrl.currentPosition.value != null)
                      Marker(
                        point: LatLng(
                          attendanceCtrl.currentPosition.value!.latitude,
                          attendanceCtrl.currentPosition.value!.longitude,
                        ),
                        width: 40,
                        height: 40,
                        child: const Icon(
                          Icons.person_pin_circle,
                          color: AppColors.error,
                          size: 36,
                        ),
                      ),
                  ],
                ),
              ],
            );
          }),

          // ─── Top gradient overlay ─────────────────────────────────────────
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 150,
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xDD0D1B3E),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          // ─── Floating Bottom Panel ────────────────────────
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _buildFloatingPanel(attendanceCtrl),
          ),
        ],
      ),
    );
  }

  Widget _buildFloatingPanel(AttendanceController ctrl) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0D1B3E).withValues(alpha: 0.18),
            blurRadius: 32,
            spreadRadius: 0,
            offset: const Offset(0, -4),
          ),
          BoxShadow(
            color: const Color(0xFF0D1B3E).withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.6),
          width: 1.5,
        ),
      ),
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.divider,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 18),
          _buildDigitalClock(),
          const SizedBox(height: 4),
          Text(
            DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(_now),
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [
                Colors.transparent,
                AppColors.divider,
                Colors.transparent,
              ]),
            ),
          ),
          const SizedBox(height: 16),
          Obx(() => _buildDistanceIndicator(ctrl)),
          const SizedBox(height: 16),
          Obx(() => _buildAttendanceButton(ctrl)),
          const SizedBox(height: 10),
          Obx(() => _buildLastAttendanceInfo(ctrl)),
        ],
      ),
    );
  }

  Widget _buildDigitalClock() {
    final hourMin = DateFormat('HH:mm').format(_now);
    final sec     = DateFormat('ss').format(_now);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          hourMin,
          style: const TextStyle(
            fontSize: 52,
            fontWeight: FontWeight.w800,
            color: AppColors.primary,
            letterSpacing: -2,
            height: 1,
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 6, left: 4),
          child: Text(
            ':$sec',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: AppColors.primary.withValues(alpha: 0.45),
              letterSpacing: -0.5,
              height: 1,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDistanceIndicator(AttendanceController ctrl) {
    final isInside  = ctrl.isWithinRadius;
    final distance  = ctrl.currentDistance.value;
    final color     = isInside ? AppColors.success : AppColors.error;
    final distText  = distance < 1000
        ? '${distance.toStringAsFixed(0)} meter'
        : '${(distance / 1000).toStringAsFixed(2)} km';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: color.withValues(alpha: 0.25),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.4),
                  blurRadius: 6,
                  spreadRadius: 2,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isInside ? 'Anda berada di area kantor' : 'Jarak Anda ke Kantor',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: color.withValues(alpha: 0.75),
                    letterSpacing: 0.2,
                  ),
                ),
                Text(
                  isInside ? 'Dalam radius ✓' : distText,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            isInside ? Icons.location_on : Icons.location_off_outlined,
            color: color,
            size: 22,
          ),
        ],
      ),
    );
  }

  Widget _buildAttendanceButton(AttendanceController ctrl) {
    final hasIn = ctrl.hasCheckedInToday;
    final hasOut = ctrl.hasCheckedOutToday;

    String btnText = 'ABSEN MASUK';
    Color btnColor = AppColors.accent; // Blue
    IconData btnIcon = Icons.fingerprint;

    if (hasIn && !hasOut) {
      btnText = 'ABSEN PULANG';
      btnColor = AppColors.warning; // Orange
      btnIcon = Icons.logout;
    } else if (hasIn && hasOut) {
      btnText = 'SUDAH SELESAI ABSEN';
      btnColor = AppColors.textLight; // Grey
      btnIcon = Icons.check_circle_outline;
    }

    final isLoading = ctrl.isLoading.value || ctrl.isCapturing.value;
    final showBtnColor = (hasIn && hasOut) 
        ? AppColors.textLight 
        : (ctrl.isWithinRadius ? btnColor : AppColors.textLight);

    return GestureDetector(
      onTap: () {
        if (hasIn && hasOut) return;
        if (ctrl.isLoading.value || ctrl.isCapturing.value) return;
        if (!ctrl.isWithinRadius) {
          ctrl.showOutsideRadiusSnackbar();
          return;
        }
        ctrl.doAttendance();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        width: double.infinity,
        height: 62,
        decoration: BoxDecoration(
          color: showBtnColor,
          borderRadius: BorderRadius.circular(18),
          boxShadow: (ctrl.isWithinRadius && !(hasIn && hasOut))
              ? [
                  BoxShadow(
                    color: btnColor.withValues(alpha: 0.35),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ]
              : [],
        ),
        child: Center(
          child: isLoading
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2.5,
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      btnIcon,
                      color: Colors.white,
                      size: 26,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      btnText,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.5,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildLastAttendanceInfo(AttendanceController ctrl) {
    if (ctrl.myAttendances.isEmpty) {
      return Text(
        'Belum ada absensi hari ini',
        style: TextStyle(fontSize: 12, color: AppColors.textLight),
      );
    }

    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final todayLogs = ctrl.myAttendances.where((a) => a.timestamp.startsWith(todayStr)).toList();

    if (todayLogs.isEmpty) {
      return Text(
        'Belum ada absensi hari ini',
        style: TextStyle(fontSize: 12, color: AppColors.textLight),
      );
    }

    final last = todayLogs.first;
    final dt = DateTime.tryParse(last.timestamp);
    final timeStr = dt != null ? DateFormat('HH:mm').format(dt) : '-';

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.check_circle, size: 14, color: AppColors.success),
        const SizedBox(width: 6),
        Text(
          'Absensi terakhir: $timeStr  •  ${last.status}',
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.success,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
