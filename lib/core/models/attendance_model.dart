class AttendanceModel {
  final int? id;
  final int userId;
  final String timestamp;
  final double lat;
  final double lng;
  final String? photoPath;
  final String status;

  // Join fields (populated by rawQuery)
  final String? userName;
  final String? userNip;

  const AttendanceModel({
    this.id,
    required this.userId,
    required this.timestamp,
    required this.lat,
    required this.lng,
    this.photoPath,
    this.status = 'Hadir',
    this.userName,
    this.userNip,
  });

  factory AttendanceModel.fromMap(Map<String, dynamic> map) {
    return AttendanceModel(
      id: map['id'] as int?,
      userId: map['user_id'] as int,
      timestamp: map['timestamp'] as String,
      lat: (map['lat'] as num).toDouble(),
      lng: (map['lng'] as num).toDouble(),
      photoPath: map['photo_path'] as String?,
      status: map['status'] as String? ?? 'Hadir',
      userName: map['user_name'] as String?,
      userNip: map['user_nip'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'user_id': userId,
      'timestamp': timestamp,
      'lat': lat,
      'lng': lng,
      if (photoPath != null) 'photo_path': photoPath,
      'status': status,
    };
  }

  AttendanceModel copyWith({
    int? id,
    int? userId,
    String? timestamp,
    double? lat,
    double? lng,
    String? photoPath,
    String? status,
    String? userName,
    String? userNip,
  }) {
    return AttendanceModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      timestamp: timestamp ?? this.timestamp,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      photoPath: photoPath ?? this.photoPath,
      status: status ?? this.status,
      userName: userName ?? this.userName,
      userNip: userNip ?? this.userNip,
    );
  }
}
