class LeaveModel {
  final int? id;
  final int userId;
  final String type; // 'Sakit' | 'Izin' | 'Cuti'
  final String date; // yyyy-MM-dd
  final String reason;
  final String status; // 'Pending' | 'Approved' | 'Rejected'

  // Join fields
  final String? userName;
  final String? userNip;

  const LeaveModel({
    this.id,
    required this.userId,
    required this.type,
    required this.date,
    required this.reason,
    this.status = 'Pending',
    this.userName,
    this.userNip,
  });

  factory LeaveModel.fromMap(Map<String, dynamic> map) {
    return LeaveModel(
      id: map['id'] as int?,
      userId: map['user_id'] as int,
      type: map['type'] as String,
      date: map['date'] as String,
      reason: map['reason'] as String,
      status: map['status'] as String? ?? 'Pending',
      userName: map['user_name'] as String?,
      userNip: map['user_nip'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'user_id': userId,
      'type': type,
      'date': date,
      'reason': reason,
      'status': status,
    };
  }
}
