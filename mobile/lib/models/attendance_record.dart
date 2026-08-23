class AttendanceRecord {
  final String rollNumber;
  final String memberName;
  final String date;
  final String method;
  final DateTime markedAt;

  AttendanceRecord({
    required this.rollNumber,
    required this.memberName,
    required this.date,
    required this.method,
    required this.markedAt,
  });

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) {
    return AttendanceRecord(
      rollNumber: json['rollNumber']?.toString() ?? '',
      memberName: json['memberName']?.toString() ?? '',
      date: json['date']?.toString() ?? '',
      method: json['method']?.toString() ?? '',
      markedAt: DateTime.tryParse(json['markedAt']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}
