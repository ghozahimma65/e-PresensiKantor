import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../core/database/db_helper.dart';
import '../../../core/models/attendance_model.dart';
import '../../../core/models/office_location_model.dart';
import '../../../core/models/leave_model.dart';
import '../../../core/models/reimbursement_model.dart';
import '../../auth/controllers/auth_controller.dart';

class AttendanceController extends GetxController {
  // ─── Observable state ──────────────────────────────────────────────────────
  final Rx<OfficeLocationModel?> officeLocation = Rx<OfficeLocationModel?>(null);
  final RxList<AttendanceModel>  myAttendances  = <AttendanceModel>[].obs;
  final RxList<LeaveModel>       myLeaves        = <LeaveModel>[].obs;
  final RxList<ReimbursementModel> myReimbursements = <ReimbursementModel>[].obs;
  final RxDouble                 currentDistance = 0.0.obs;
  final RxBool                   isLoading       = false.obs;
  final RxBool                   isCapturing     = false.obs;
  final RxString                 locationStatus  = 'Memuat lokasi...'.obs;
  final Rx<Position?>            currentPosition = Rx<Position?>(null);

  final DatabaseHelper _db          = DatabaseHelper.instance;
  final ImagePicker    _picker      = ImagePicker();
  AuthController get _auth          => Get.find<AuthController>();

  // ────────────────────────────────────────────────────────────────────────────
  @override
  void onInit() {
    super.onInit();
    _initialize();
  }

  Future<void> _initialize() async {
    await loadOfficeLocation();
    await loadMyAttendances();
    await loadMyLeaves();
    await loadMyReimbursements();
    await _startLocationTracking();
  }

  // ─── Muat lokasi kantor dari SQLite ─────────────────────────────────────────
  Future<void> loadOfficeLocation() async {
    final data = await _db.getActiveOfficeLocation();
    if (data != null) {
      officeLocation.value = OfficeLocationModel.fromMap(data);
    }
  }

  // ─── Muat riwayat absensi user yang login ────────────────────────────────────
  Future<void> loadMyAttendances() async {
    final userId = _auth.currentUser.value?.id;
    if (userId == null) return;

    final raw = await _db.getAttendancesByUserId(userId);
    myAttendances.value =
        raw.map((m) => AttendanceModel.fromMap(m)).toList();
  }

  // ─── Muat riwayat ijin/cuti user yang login ──────────────────────────────────
  Future<void> loadMyLeaves() async {
    final userId = _auth.currentUser.value?.id;
    if (userId == null) return;

    final raw = await _db.getLeavesByUserId(userId);
    myLeaves.value =
        raw.map((m) => LeaveModel.fromMap(m)).toList();
  }

  // ─── Muat riwayat klaim dana (reimbursement) user yang login ──────────────────
  Future<void> loadMyReimbursements() async {
    final userId = _auth.currentUser.value?.id;
    if (userId == null) return;

    final raw = await _db.getReimbursementsByUserId(userId);
    myReimbursements.value =
        raw.map((m) => ReimbursementModel.fromMap(m)).toList();
  }

  // ─── Tracking lokasi real-time ───────────────────────────────────────────────
  Future<void> _startLocationTracking() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      locationStatus.value = 'GPS tidak aktif. Hidupkan lokasi.';
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        locationStatus.value = 'Izin lokasi ditolak.';
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      locationStatus.value = 'Izin lokasi ditolak permanen. Buka pengaturan.';
      return;
    }

    // Stream posisi real-time
    Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 5, // update setiap 5 meter
      ),
    ).listen((Position position) {
      currentPosition.value = position;
      _updateDistance(position);
    });
  }

  void _updateDistance(Position position) {
    if (officeLocation.value == null) return;

    final distance = Geolocator.distanceBetween(
      position.latitude,
      position.longitude,
      officeLocation.value!.lat,
      officeLocation.value!.lng,
    );

    currentDistance.value = distance;

    if (distance <= officeLocation.value!.radius) {
      locationStatus.value = 'Anda berada di area kantor ✓';
    } else {
      locationStatus.value =
          'Jarak: ${distance.toStringAsFixed(0)} m dari kantor';
    }
  }

  bool get isWithinRadius {
    if (officeLocation.value == null) return false;
    return currentDistance.value <= officeLocation.value!.radius;
  }

  List<AttendanceModel> get todayAttendances {
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    return myAttendances.where((a) => a.timestamp.startsWith(todayStr)).toList();
  }

  bool get hasCheckedInToday {
    return todayAttendances.isNotEmpty;
  }

  bool get hasCheckedOutToday {
    return todayAttendances.length >= 2;
  }

  List<Map<String, dynamic>> get groupedMyAttendances {
    final Map<String, Map<String, dynamic>> groups = {};

    // Sort chronologically to determine masuk (first) and pulang (second)
    final sorted = List<AttendanceModel>.from(myAttendances);
    sorted.sort((a, b) => a.timestamp.compareTo(b.timestamp));

    for (var item in sorted) {
      final dateKey = item.timestamp.split(' ').first;
      if (!groups.containsKey(dateKey)) {
        groups[dateKey] = {
          'date': dateKey,
          'masukId': null,
          'masukTime': null,
          'masukStatus': null,
          'masukPhoto': null,
          'masukLat': null,
          'masukLng': null,
          'pulangId': null,
          'pulangTime': null,
          'pulangStatus': null,
          'pulangPhoto': null,
          'pulangLat': null,
          'pulangLng': null,
        };
      }

      final parts = item.timestamp.split(' ');
      final timeStr = parts.length > 1 ? parts[1].substring(0, 5) : '-';

      if (groups[dateKey]!['masukTime'] == null) {
        groups[dateKey]!['masukId'] = item.id;
        groups[dateKey]!['masukTime'] = timeStr;
        groups[dateKey]!['masukStatus'] = item.status;
        groups[dateKey]!['masukPhoto'] = item.photoPath;
        groups[dateKey]!['masukLat'] = item.lat;
        groups[dateKey]!['masukLng'] = item.lng;
      } else {
        groups[dateKey]!['pulangId'] = item.id;
        groups[dateKey]!['pulangTime'] = timeStr;
        groups[dateKey]!['pulangStatus'] = item.status;
        groups[dateKey]!['pulangPhoto'] = item.photoPath;
        groups[dateKey]!['pulangLat'] = item.lat;
        groups[dateKey]!['pulangLng'] = item.lng;
      }
    }

    final result = groups.values.toList();
    result.sort((a, b) => b['date'].compareTo(a['date']));
    return result;
  }

  void showOutsideRadiusSnackbar() {
    final distance = currentDistance.value.toStringAsFixed(0);
    _showSnackbar(
      'Di Luar Area Kantor',
      'Anda berada ${distance}m dari kantor. Harap berada dalam radius ${officeLocation.value?.radius.toStringAsFixed(0) ?? "100"}m.',
      isError: true,
    );
  }

  // ─── FUNGSI ABSEN ────────────────────────────────────────────────────────────
  Future<void> doAttendance() async {
    if (currentPosition.value == null) {
      _showSnackbar('Lokasi Belum Tersedia',
          'Tunggu GPS mendeteksi posisi Anda.', isError: true);
      return;
    }

    if (!isWithinRadius) {
      showOutsideRadiusSnackbar();
      return;
    }

    if (hasCheckedInToday && hasCheckedOutToday) {
      _showSnackbar('Selesai Absen', 'Anda sudah melakukan absen masuk dan pulang hari ini.', isError: true);
      return;
    }

    // ── Validasi jam pulang: hanya boleh >= 17:00 ──────────────────────────────
    if (hasCheckedInToday && !hasCheckedOutToday) {
      final now = DateTime.now();
      if (now.hour < 17) {
        Get.snackbar(
          'Belum Waktunya',
          'Absen pulang dimulai pukul 17:00. Saat ini masih pukul ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}.',
          snackPosition: SnackPosition.TOP,
          backgroundColor: const Color(0xFFF59E0B),
          colorText: const Color(0xFFFFFFFF),
          margin: const EdgeInsets.all(16),
          borderRadius: 12,
          duration: const Duration(seconds: 4),
          icon: const Icon(Icons.access_time_outlined, color: Color(0xFFFFFFFF)),
        );
        return;
      }
    }

    // Jika dalam radius → buka kamera
    isCapturing.value = true;

    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 75,
        preferredCameraDevice: CameraDevice.front,
      );

      if (photo == null) {
        isCapturing.value = false;
        return; // Pengguna membatalkan
      }

      isLoading.value = true;

      final now       = DateTime.now();
      final timestamp = DateFormat('yyyy-MM-dd HH:mm:ss').format(now);
      final userId    = _auth.currentUser.value!.id!;

      final String targetStatus;
      if (!hasCheckedInToday) {
        // Cek telat jika > 08:00 AM
        final bool isLate = now.hour > 8 || (now.hour == 8 && now.minute > 0);
        targetStatus = isLate ? 'Telat' : 'Tepat Waktu';
      } else {
        // Cek lembur jika > 17:00
        final bool isOvertime = now.hour > 17 || (now.hour == 17 && now.minute > 0);
        targetStatus = isOvertime ? 'Lembur' : 'Tepat Waktu';
      }

      await _db.insertAttendance({
        'user_id':    userId,
        'timestamp':  timestamp,
        'lat':        currentPosition.value!.latitude,
        'lng':        currentPosition.value!.longitude,
        'photo_path': photo.path,
        'status':     targetStatus,
      });

      await loadMyAttendances();

      _showSnackbar(
        'Absensi Berhasil! ✓',
        'Absen $targetStatus Anda telah tercatat pada ${DateFormat('HH:mm').format(now)}.',
        isError: false,
      );
    } catch (e) {
      _showSnackbar('Error', e.toString(), isError: true);
    } finally {
      isLoading.value   = false;
      isCapturing.value = false;
    }
  }

  // ─── Helper ──────────────────────────────────────────────────────────────────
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
      duration: const Duration(seconds: 4),
      icon: Icon(
        isError ? Icons.location_off : Icons.check_circle_outline,
        color: const Color(0xFFFFFFFF),
      ),
    );
  }
}
