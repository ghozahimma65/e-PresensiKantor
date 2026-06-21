import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._internal();
  static Database? _database;

  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'epresensi_corporate.db');

    return await openDatabase(
      path,
      version: 5,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      try {
        await db.execute("ALTER TABLE users ADD COLUMN jabatan TEXT;");
        await db.execute("ALTER TABLE users ADD COLUMN no_hp TEXT;");
      } catch (e) {
        // ignore: avoid_print
        print('Database migration to v2 failed: $e');
      }
    }
    if (oldVersion < 3) {
      try {
        await db.execute('''
          CREATE TABLE leaves (
            id      INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER NOT NULL,
            type    TEXT NOT NULL,
            date    TEXT NOT NULL,
            reason  TEXT NOT NULL,
            status  TEXT NOT NULL DEFAULT 'Pending',
            FOREIGN KEY (user_id) REFERENCES users(id)
          )
        ''');
      } catch (e) {
        // ignore: avoid_print
        print('Database migration to v3 failed: $e');
      }
    }
    if (oldVersion < 4) {
      try {
        await db.execute('''
          CREATE TABLE reimbursements (
            id                   INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id              INTEGER NOT NULL,
            amount               REAL    NOT NULL,
            description          TEXT    NOT NULL,
            photo_path           TEXT    NOT NULL,
            date                 TEXT    NOT NULL,
            status               TEXT    NOT NULL DEFAULT 'Pending',
            rekening             TEXT,
            transfer_receipt_path TEXT,
            FOREIGN KEY (user_id) REFERENCES users(id)
          )
        ''');
      } catch (e) {
        // ignore: avoid_print
        print('Database migration to v4 failed: $e');
      }
    }
    if (oldVersion < 5) {
      try {
        await db.execute("ALTER TABLE reimbursements ADD COLUMN rekening TEXT;");
        await db.execute("ALTER TABLE reimbursements ADD COLUMN transfer_receipt_path TEXT;");
      } catch (e) {
        // ignore: avoid_print
        print('Database migration to v5 failed: $e');
      }
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    // ─── Tabel Users ───────────────────────────────────────────────────────────
    await db.execute('''
      CREATE TABLE users (
        id       INTEGER PRIMARY KEY AUTOINCREMENT,
        name     TEXT    NOT NULL,
        nip      TEXT    NOT NULL UNIQUE,
        password TEXT    NOT NULL,
        role     TEXT    NOT NULL DEFAULT 'User',
        jabatan  TEXT,
        no_hp    TEXT
      )
    ''');

    // ─── Tabel Office Location ─────────────────────────────────────────────────
    await db.execute('''
      CREATE TABLE office_location (
        id     INTEGER PRIMARY KEY AUTOINCREMENT,
        lat    REAL    NOT NULL,
        lng    REAL    NOT NULL,
        radius REAL    NOT NULL DEFAULT 100.0
      )
    ''');

    // ─── Tabel Attendances ─────────────────────────────────────────────────────
    await db.execute('''
      CREATE TABLE attendances (
        id         INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id    INTEGER NOT NULL,
        timestamp  TEXT    NOT NULL,
        lat        REAL    NOT NULL,
        lng        REAL    NOT NULL,
        photo_path TEXT,
        status     TEXT    NOT NULL DEFAULT 'Hadir',
        FOREIGN KEY (user_id) REFERENCES users(id)
      )
    ''');

    // ─── Tabel Leaves ──────────────────────────────────────────────────────────
    await db.execute('''
      CREATE TABLE leaves (
        id      INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        type    TEXT NOT NULL,
        date    TEXT NOT NULL,
        reason  TEXT NOT NULL,
        status  TEXT NOT NULL DEFAULT 'Pending',
        FOREIGN KEY (user_id) REFERENCES users(id)
      )
    ''');

    // ─── Tabel Reimbursements ──────────────────────────────────────────────────
    await db.execute('''
      CREATE TABLE reimbursements (
        id                   INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id              INTEGER NOT NULL,
        amount               REAL    NOT NULL,
        description          TEXT    NOT NULL,
        photo_path           TEXT    NOT NULL,
        date                 TEXT    NOT NULL,
        status               TEXT    NOT NULL DEFAULT 'Pending',
        rekening             TEXT,
        transfer_receipt_path TEXT,
        FOREIGN KEY (user_id) REFERENCES users(id)
      )
    ''');

    // ─── Seed: Admin default ───────────────────────────────────────────────────
    await db.insert('users', {
      'name': 'Administrator',
      'nip': 'ADMIN001',
      'password': 'admin123',
      'role': 'Admin',
    });

    // ─── Seed: Lokasi Kantor default (contoh: Jakarta) ─────────────────────────
    await db.insert('office_location', {
      'lat': -6.200000,
      'lng': 106.816666,
      'radius': 100.0,
    });
  }

  // ════════════════════════════════════════════════════════════════════════════
  // CRUD USERS
  // ════════════════════════════════════════════════════════════════════════════

  Future<int> insertUser(Map<String, dynamic> user) async {
    final db = await database;
    return await db.insert('users', user,
        conflictAlgorithm: ConflictAlgorithm.fail);
  }

  Future<Map<String, dynamic>?> getUserByNip(String nip) async {
    final db = await database;
    final result =
        await db.query('users', where: 'nip = ?', whereArgs: [nip], limit: 1);
    return result.isNotEmpty ? result.first : null;
  }

  Future<Map<String, dynamic>?> getUserById(int id) async {
    final db = await database;
    final result =
        await db.query('users', where: 'id = ?', whereArgs: [id], limit: 1);
    return result.isNotEmpty ? result.first : null;
  }

  Future<List<Map<String, dynamic>>> getAllUsers() async {
    final db = await database;
    return await db.query('users', orderBy: 'name ASC');
  }

  Future<int> updateUser(int id, Map<String, dynamic> data) async {
    final db = await database;
    return await db.update('users', data, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteUser(int id) async {
    final db = await database;
    return await db.delete('users', where: 'id = ?', whereArgs: [id]);
  }

  // ════════════════════════════════════════════════════════════════════════════
  // CRUD OFFICE LOCATION
  // ════════════════════════════════════════════════════════════════════════════

  Future<Map<String, dynamic>?> getActiveOfficeLocation() async {
    final db = await database;
    final result =
        await db.query('office_location', orderBy: 'id DESC', limit: 1);
    return result.isNotEmpty ? result.first : null;
  }

  Future<List<Map<String, dynamic>>> getAllOfficeLocations() async {
    final db = await database;
    return await db.query('office_location', orderBy: 'id DESC');
  }

  Future<int> insertOfficeLocation(Map<String, dynamic> data) async {
    final db = await database;
    return await db.insert('office_location', data);
  }

  Future<int> updateOfficeLocation(int id, Map<String, dynamic> data) async {
    final db = await database;
    return await db
        .update('office_location', data, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteOfficeLocation(int id) async {
    final db = await database;
    return await db
        .delete('office_location', where: 'id = ?', whereArgs: [id]);
  }

  // ════════════════════════════════════════════════════════════════════════════
  // CRUD ATTENDANCES
  // ════════════════════════════════════════════════════════════════════════════

  Future<int> insertAttendance(Map<String, dynamic> data) async {
    final db = await database;
    return await db.insert('attendances', data);
  }

  Future<List<Map<String, dynamic>>> getAttendancesByUserId(
      int userId) async {
    final db = await database;
    return await db.query('attendances',
        where: 'user_id = ?',
        whereArgs: [userId],
        orderBy: 'timestamp DESC');
  }

  Future<List<Map<String, dynamic>>> getAllAttendancesWithUser() async {
    final db = await database;
    return await db.rawQuery('''
      SELECT a.*, u.name as user_name, u.nip as user_nip
      FROM attendances a
      LEFT JOIN users u ON a.user_id = u.id
      ORDER BY a.timestamp DESC
    ''');
  }

  Future<int> updateAttendance(int id, Map<String, dynamic> data) async {
    final db = await database;
    return await db
        .update('attendances', data, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteAttendance(int id) async {
    final db = await database;
    return await db.delete('attendances', where: 'id = ?', whereArgs: [id]);
  }

  // ════════════════════════════════════════════════════════════════════════════
  // CRUD LEAVES
  // ════════════════════════════════════════════════════════════════════════════

  Future<int> insertLeave(Map<String, dynamic> leave) async {
    final db = await database;
    return await db.insert('leaves', leave);
  }

  Future<List<Map<String, dynamic>>> getLeavesByUserId(int userId) async {
    final db = await database;
    return await db.query('leaves', where: 'user_id = ?', whereArgs: [userId], orderBy: 'date DESC');
  }

  Future<List<Map<String, dynamic>>> getAllLeavesWithUser() async {
    final db = await database;
    return await db.rawQuery('''
      SELECT l.*, u.name as user_name, u.nip as user_nip
      FROM leaves l
      LEFT JOIN users u ON l.user_id = u.id
      ORDER BY l.date DESC
    ''');
  }

  Future<int> updateLeaveStatus(int leaveId, String status) async {
    final db = await database;
    return await db.update('leaves', {'status': status}, where: 'id = ?', whereArgs: [leaveId]);
  }

  // ════════════════════════════════════════════════════════════════════════════
  // CRUD REIMBURSEMENTS
  // ════════════════════════════════════════════════════════════════════════════

  Future<int> insertReimbursement(Map<String, dynamic> data) async {
    final db = await database;
    return await db.insert('reimbursements', data);
  }

  Future<List<Map<String, dynamic>>> getReimbursementsByUserId(int userId) async {
    final db = await database;
    return await db.query('reimbursements',
        where: 'user_id = ?',
        whereArgs: [userId],
        orderBy: 'date DESC');
  }

  Future<List<Map<String, dynamic>>> getAllReimbursementsWithUser() async {
    final db = await database;
    return await db.rawQuery('''
      SELECT r.*, u.name as user_name, u.nip as user_nip
      FROM reimbursements r
      LEFT JOIN users u ON r.user_id = u.id
      ORDER BY r.date DESC
    ''');
  }

  Future<int> updateReimbursementStatus(int id, String status) async {
    final db = await database;
    return await db.update('reimbursements', {'status': status}, where: 'id = ?', whereArgs: [id]);
  }

  /// Update status + simpan path bukti transfer (Ditransfer)
  Future<int> updateReimbursementTransfer(int id, String transferReceiptPath) async {
    final db = await database;
    return await db.update(
      'reimbursements',
      {'status': 'Ditransfer', 'transfer_receipt_path': transferReceiptPath},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ════════════════════════════════════════════════════════════════════════════
  // STATISTICS (Executive Summary)
  // ════════════════════════════════════════════════════════════════════════════

  /// Jumlah total karyawan (role = 'User')
  Future<int> countUsers() async {
    final db = await database;
    final result = await db.rawQuery(
        "SELECT COUNT(*) as cnt FROM users WHERE role = 'User'");
    return Sqflite.firstIntValue(result) ?? 0;
  }

  /// Jumlah absensi hari ini (berdasarkan DATE(timestamp))
  Future<int> countTodayAttendances() async {
    final db    = await database;
    final today = DateTime.now();
    final dateStr =
        '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    final result = await db.rawQuery(
        "SELECT COUNT(*) as cnt FROM attendances WHERE DATE(timestamp) = ?",
        [dateStr]);
    return Sqflite.firstIntValue(result) ?? 0;
  }

  // ════════════════════════════════════════════════════════════════════════════
  // MONITOR KEHADIRAN — Status per karyawan hari ini
  // ════════════════════════════════════════════════════════════════════════════

  /// Mengembalikan daftar semua karyawan beserta status kehadiran hari ini.
  /// Status: 'Hadir' | 'Belum Absen' | 'Cuti' | 'Sakit' | 'Izin'
  Future<List<Map<String, dynamic>>> getTodayStatusPerUser() async {
    final db = await database;
    final today = DateTime.now();
    final dateStr =
        '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

    // All employees
    final users = await db.query('users',
        where: "role = 'User'", orderBy: 'name ASC');

    final List<Map<String, dynamic>> result = [];

    for (final user in users) {
      final userId = user['id'] as int;

      // Check attendance today
      final attendanceRows = await db.rawQuery(
        "SELECT * FROM attendances WHERE user_id = ? AND DATE(timestamp) = ? ORDER BY timestamp ASC LIMIT 2",
        [userId, dateStr],
      );

      // Check approved leave today
      final leaveRows = await db.rawQuery(
        "SELECT * FROM leaves WHERE user_id = ? AND date = ? AND status = 'Disetujui'",
        [userId, dateStr],
      );

      String status;
      String? checkInTime;
      String? checkOutTime;
      String? checkInPhoto;
      String? leaveType;

      if (attendanceRows.isNotEmpty) {
        status = 'Hadir';
        final inTs = attendanceRows.first['timestamp'] as String;
        final parts = inTs.split(' ');
        checkInTime = parts.length > 1 ? parts[1].substring(0, 5) : '-';
        checkInPhoto = attendanceRows.first['photo_path'] as String?;
        if (attendanceRows.length >= 2) {
          final outTs = attendanceRows[1]['timestamp'] as String;
          final outParts = outTs.split(' ');
          checkOutTime = outParts.length > 1 ? outParts[1].substring(0, 5) : '-';
        }
      } else if (leaveRows.isNotEmpty) {
        leaveType = leaveRows.first['type'] as String;
        status = leaveType;
      } else {
        status = 'Belum Absen';
      }

      result.add({
        'id': userId,
        'name': user['name'],
        'nip': user['nip'],
        'jabatan': user['jabatan'],
        'status': status,
        'checkInTime': checkInTime,
        'checkOutTime': checkOutTime,
        'checkInPhoto': checkInPhoto,
        'leaveType': leaveType,
      });
    }

    return result;
  }
}
