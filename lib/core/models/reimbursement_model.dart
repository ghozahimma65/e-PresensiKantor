class ReimbursementModel {
  final int? id;
  final int userId;
  final double amount;
  final String description;
  final String photoPath;
  final String date; // yyyy-MM-dd
  final String status; // 'Pending' | 'Disetujui' | 'Ditolak' | 'Ditransfer'
  final String? rekening;             // Nama Bank & No Rekening
  final String? transferReceiptPath;  // Path foto bukti transfer

  // Join fields
  final String? userName;
  final String? userNip;

  const ReimbursementModel({
    this.id,
    required this.userId,
    required this.amount,
    required this.description,
    required this.photoPath,
    required this.date,
    this.status = 'Pending',
    this.rekening,
    this.transferReceiptPath,
    this.userName,
    this.userNip,
  });

  factory ReimbursementModel.fromMap(Map<String, dynamic> map) {
    return ReimbursementModel(
      id: map['id'] as int?,
      userId: map['user_id'] as int,
      amount: (map['amount'] as num).toDouble(),
      description: map['description'] as String,
      photoPath: map['photo_path'] as String,
      date: map['date'] as String,
      status: map['status'] as String? ?? 'Pending',
      rekening: map['rekening'] as String?,
      transferReceiptPath: map['transfer_receipt_path'] as String?,
      userName: map['user_name'] as String?,
      userNip: map['user_nip'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'user_id': userId,
      'amount': amount,
      'description': description,
      'photo_path': photoPath,
      'date': date,
      'status': status,
      if (rekening != null) 'rekening': rekening,
      if (transferReceiptPath != null) 'transfer_receipt_path': transferReceiptPath,
    };
  }
}
