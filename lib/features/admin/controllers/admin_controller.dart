
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/database/db_helper.dart';
import '../../../core/models/attendance_model.dart';
import '../../../core/models/office_location_model.dart';
import '../../../core/models/leave_model.dart';
import '../../../core/models/reimbursement_model.dart';

class AdminController extends GetxController {
  // ─── Observable state ─────────────────────────────────────────────────────────────────
  final Rx<OfficeLocationModel?> officeLocation   = Rx<OfficeLocationModel?>(null);
  final RxList<AttendanceModel>  allAttendances   = <AttendanceModel>[].obs;
  final RxList<LeaveModel>       allLeaves        = <LeaveModel>[].obs;
  final RxList<ReimbursementModel> allReimbursements = <ReimbursementModel>[].obs;
  final RxBool                   isLoading        = false.obs;
  final RxInt                    currentTabIndex  = 0.obs;

  // ─── Executive Summary Stats ───────────────────────────────────────────────────────
  final RxInt totalUsers        = 0.obs;
  final RxInt todayAttendances  = 0.obs;

  List<LeaveModel> get pendingLeaves =>
      allLeaves.where((l) => l.status == 'Pending').toList();

  List<ReimbursementModel> get pendingReimbursements =>
      allReimbursements.where((r) => r.status == 'Pending').toList();

  // Controller untuk edit koordinat
  final TextEditingController latCtrl    = TextEditingController();
  final TextEditingController lngCtrl    = TextEditingController();
  final TextEditingController radiusCtrl = TextEditingController();

  final DatabaseHelper _db = DatabaseHelper.instance;

  final MapController mapController = MapController();

  // ────────────────────────────────────────────────────────────────────────────
  @override
  void onInit() {
    super.onInit();
    loadOfficeLocation();
    loadAllAttendances();
    loadLeaves();
    loadReimbursements();
    loadSummaryStats();
  }

  @override
  void onClose() {
    latCtrl.dispose();
    lngCtrl.dispose();
    radiusCtrl.dispose();
    mapController.dispose();
    super.onClose();
  }

  // ─── Office Location ─────────────────────────────────────────────────────────
  Future<void> loadOfficeLocation() async {
    isLoading.value = true;
    try {
      final data = await _db.getActiveOfficeLocation();
      if (data != null) {
        final loc = OfficeLocationModel.fromMap(data);
        officeLocation.value = loc;
        _syncFieldsFromModel(loc);
        // Pindahkan peta ke lokasi kantor yang dimuat
        mapController.move(LatLng(loc.lat, loc.lng), 17.0);
      }
    } finally {
      isLoading.value = false;
    }
  }

  // ─── Executive Summary ──────────────────────────────────────────────────────────
  Future<void> loadSummaryStats() async {
    totalUsers.value       = await _db.countUsers();
    todayAttendances.value = await _db.countTodayAttendances();
  }

  void _syncFieldsFromModel(OfficeLocationModel loc) {
    latCtrl.text    = loc.lat.toStringAsFixed(6);
    lngCtrl.text    = loc.lng.toStringAsFixed(6);
    radiusCtrl.text = loc.radius.toStringAsFixed(1);
  }

  /// Dipanggil saat user men-tap peta untuk memindahkan marker kantor
  void onMapTap(LatLng latLng) {
    final updated = (officeLocation.value ??
            const OfficeLocationModel(lat: 0, lng: 0))
        .copyWith(lat: latLng.latitude, lng: latLng.longitude);

    officeLocation.value = updated;
    _syncFieldsFromModel(updated);
  }

  Future<void> saveOfficeLocation() async {
    final lat    = double.tryParse(latCtrl.text.trim());
    final lng    = double.tryParse(lngCtrl.text.trim());
    final radius = double.tryParse(radiusCtrl.text.trim()) ?? 100.0;

    if (lat == null || lng == null) {
      _showSnackbar('Error', 'Koordinat tidak valid.', isError: true);
      return;
    }

    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Konfirmasi Simpan'),
        content: const Text('Apakah Anda yakin ingin menyimpan lokasi kantor baru ini?'),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Get.back(result: true),
            child: const Text('Yakin'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    isLoading.value = true;

    try {
      if (officeLocation.value?.id != null) {
        await _db.updateOfficeLocation(officeLocation.value!.id!, {
          'lat': lat,
          'lng': lng,
          'radius': radius,
        });
      } else {
        await _db.insertOfficeLocation({'lat': lat, 'lng': lng, 'radius': radius});
      }

      await loadOfficeLocation();

      // Pindahkan kamera ke lokasi baru
      mapController.move(LatLng(lat, lng), 17.0);

      _showSnackbar('Berhasil', 'Lokasi kantor berhasil disimpan.', isError: false);
    } catch (e) {
      _showSnackbar('Error', e.toString(), isError: true);
    } finally {
      isLoading.value = false;
    }
  }

  // ─── Attendances CRUD ────────────────────────────────────────────────────────
  Future<void> loadAllAttendances() async {
    isLoading.value = true;
    try {
      final raw = await _db.getAllAttendancesWithUser();
      allAttendances.value =
          raw.map((m) => AttendanceModel.fromMap(m)).toList();
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> updateAttendanceStatus(int attendanceId, String newStatus) async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Konfirmasi Update'),
        content: Text('Apakah Anda yakin ingin mengubah status kehadiran menjadi "$newStatus"?'),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Get.back(result: true),
            child: const Text('Yakin'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _db.updateAttendance(attendanceId, {'status': newStatus});
      await loadAllAttendances();
      Get.back(); // tutup dialog
      _showSnackbar('Berhasil', 'Status kehadiran diperbarui.', isError: false);
    } catch (e) {
      _showSnackbar('Error', e.toString(), isError: true);
    }
  }

  Future<void> deleteAttendance(int attendanceId) async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Hapus Absensi'),
        content: const Text('Yakin ingin menghapus log absensi ini?'),
        actions: [
          TextButton(
              onPressed: () => Get.back(result: false),
              child: const Text('Batal')),
          ElevatedButton(
            onPressed: () => Get.back(result: true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
            ),
            child: const Text('Yakin'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _db.deleteAttendance(attendanceId);
      await loadAllAttendances();
      _showSnackbar('Berhasil', 'Log absensi dihapus.', isError: false);
    } catch (e) {
      _showSnackbar('Error', e.toString(), isError: true);
    }
  }

  /// Dialog edit status kehadiran
  void showEditStatusDialog(AttendanceModel attendance) {
    final RxString selectedStatus = attendance.status.obs;
    const statuses = ['Hadir', 'Izin', 'Sakit', 'Alpha'];

    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Edit Status Kehadiran'),
        content: Obx(() => Column(
          mainAxisSize: MainAxisSize.min,
          children: statuses.map((s) {
            return RadioListTile<String>(
              title: Text(s),
              value: s,
              groupValue: selectedStatus.value,
              onChanged: (v) => selectedStatus.value = v!,
            );
          }).toList(),
        )),
        actions: [
          TextButton(
              onPressed: () => Get.back(),
              child: const Text('Batal')),
          ElevatedButton(
              onPressed: () =>
                  updateAttendanceStatus(attendance.id!, selectedStatus.value),
              child: const Text('Simpan')),
        ],
      ),
    );
  }

  Future<void> loadLeaves() async {
    isLoading.value = true;
    try {
      final raw = await _db.getAllLeavesWithUser();
      allLeaves.value = raw.map((m) => LeaveModel.fromMap(m)).toList();
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> updateLeaveStatusAdmin(int leaveId, String status) async {
    final actionText = status == 'Disetujui' ? 'menyetujui' : 'menolak';
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Konfirmasi Pengajuan'),
        content: Text('Apakah Anda yakin ingin $actionText pengajuan ijin ini?'),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Get.back(result: true),
            style: ElevatedButton.styleFrom(
              backgroundColor: status == 'Disetujui' ? const Color(0xFF10B981) : const Color(0xFFEF4444),
            ),
            child: const Text('Yakin'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    isLoading.value = true;
    try {
      await _db.updateLeaveStatus(leaveId, status);
      await loadLeaves();
      _showSnackbar('Berhasil', 'Status pengajuan ijin diperbarui.', isError: false);
    } catch (e) {
      _showSnackbar('Error', e.toString(), isError: true);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadReimbursements() async {
    isLoading.value = true;
    try {
      final raw = await _db.getAllReimbursementsWithUser();
      allReimbursements.value = raw.map((m) => ReimbursementModel.fromMap(m)).toList();
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> updateReimbursementStatusAdmin(int id, String status) async {
    if (status == 'Disetujui') {
      // SOP Transfer: Admin harus upload bukti transfer terlebih dahulu
      await _approveReimbursementWithTransfer(id);
      return;
    }

    // Tolak
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Tolak Klaim Dana'),
        content: const Text('Apakah Anda yakin ingin menolak pengajuan klaim dana ini?'),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Get.back(result: true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
            ),
            child: const Text('Yakin'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    isLoading.value = true;
    try {
      await _db.updateReimbursementStatus(id, 'Ditolak');
      await loadReimbursements();
      _showSnackbar('Berhasil', 'Klaim dana ditolak.', isError: false);
    } catch (e) {
      _showSnackbar('Error', e.toString(), isError: true);
    } finally {
      isLoading.value = false;
    }
  }

  /// SOP: Admin pilih foto bukti transfer → simpan path → ubah status 'Ditransfer'
  Future<void> _approveReimbursementWithTransfer(int id) async {
    final ImagePicker picker = ImagePicker();

    // Step 1: Tanya sumber foto lewat BottomSheet sederhana
    final ImageSource? source = await Get.bottomSheet<ImageSource>(
      Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Upload Bukti Transfer',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text(
              'Pilih foto mutasi bank sebagai bukti transfer dana klaim ini.',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 20),
            ListTile(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              tileColor: const Color(0xFFF0FDF4),
              leading: const Icon(Icons.photo_library_outlined, color: Color(0xFF10B981)),
              title: const Text('Pilih dari Galeri', style: TextStyle(fontWeight: FontWeight.w600)),
              onTap: () => Get.back(result: ImageSource.gallery),
            ),
            const SizedBox(height: 10),
            ListTile(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              tileColor: const Color(0xFFEFF6FF),
              leading: const Icon(Icons.photo_camera_outlined, color: Color(0xFF2563EB)),
              title: const Text('Ambil Foto (Kamera)', style: TextStyle(fontWeight: FontWeight.w600)),
              onTap: () => Get.back(result: ImageSource.camera),
            ),
            const SizedBox(height: 10),
            ListTile(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              tileColor: Colors.grey.shade100,
              leading: Icon(Icons.close_rounded, color: Colors.grey.shade600),
              title: Text('Batal', style: TextStyle(color: Colors.grey.shade700)),
              onTap: () => Get.back(result: null),
            ),
          ],
        ),
      ),
      isScrollControlled: true,
    );

    if (source == null) {
      _showSnackbar('Batal', 'Batal mengunggah bukti', isError: true);
      return;
    }

    // Step 2: Langsung panggil picker SETELAH BottomSheet ditutup
    XFile? photo;
    try {
      photo = await picker.pickImage(source: source, imageQuality: 80);
    } catch (e) {
      _showSnackbar('Error', 'Gagal membuka ${source == ImageSource.camera ? "kamera" : "galeri"}: $e', isError: true);
      return;
    }

    if (photo == null) {
      _showSnackbar('Batal', 'Batal mengunggah bukti', isError: true);
      return;
    }

    // Step 3: Simpan ke DB dan update status
    isLoading.value = true;
    try {
      await _db.updateReimbursementTransfer(id, photo.path);
      await loadReimbursements();
      _showSnackbar(
        'Klaim Disetujui & Ditransfer ✓',
        'Status klaim diperbarui ke Ditransfer. Bukti transfer tersimpan.',
        isError: false,
      );
    } catch (e) {
      _showSnackbar('Error', e.toString(), isError: true);
    } finally {
      isLoading.value = false;
    }
  }

  List<Map<String, dynamic>> get groupedAllAttendances {
    final Map<String, Map<String, dynamic>> groups = {};

    // Sort chronologically
    final sorted = List<AttendanceModel>.from(allAttendances);
    sorted.sort((a, b) => a.timestamp.compareTo(b.timestamp));

    for (var item in sorted) {
      final dateKey = item.timestamp.split(' ').first;
      final userKey = item.userId.toString();
      final compositeKey = '${dateKey}_$userKey';

      if (!groups.containsKey(compositeKey)) {
        groups[compositeKey] = {
          'date': dateKey,
          'userId': item.userId,
          'userName': item.userName ?? 'Karyawan',
          'userNip': item.userNip ?? '-',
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

      if (groups[compositeKey]!['masukTime'] == null) {
        groups[compositeKey]!['masukId'] = item.id;
        groups[compositeKey]!['masukTime'] = timeStr;
        groups[compositeKey]!['masukStatus'] = item.status;
        groups[compositeKey]!['masukPhoto'] = item.photoPath;
        groups[compositeKey]!['masukLat'] = item.lat;
        groups[compositeKey]!['masukLng'] = item.lng;
      } else {
        groups[compositeKey]!['pulangId'] = item.id;
        groups[compositeKey]!['pulangTime'] = timeStr;
        groups[compositeKey]!['pulangStatus'] = item.status;
        groups[compositeKey]!['pulangPhoto'] = item.photoPath;
        groups[compositeKey]!['pulangLat'] = item.lat;
        groups[compositeKey]!['pulangLng'] = item.lng;
      }
    }

    final result = groups.values.toList();
    result.sort((a, b) {
      final dateComp = b['date'].compareTo(a['date']);
      if (dateComp != 0) return dateComp;
      return (a['userName'] as String).compareTo(b['userName'] as String);
    });
    return result;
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
      duration: const Duration(seconds: 3),
    );
  }
}
