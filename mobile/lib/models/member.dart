class Member {
  final String id;
  final String rollNumber;
  final String name;
  final String dept;
  final int? year;
  final String phone;
  final String email;

  Member({
    required this.id,
    required this.rollNumber,
    required this.name,
    this.dept = '',
    this.year,
    this.phone = '',
    this.email = '',
  });

  factory Member.fromJson(Map<String, dynamic> json) {
    return Member(
      id: json['_id']?.toString() ?? '',
      rollNumber: json['rollNumber']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      dept: json['dept']?.toString() ?? '',
      year: json['year'] is int ? json['year'] : int.tryParse('${json['year'] ?? ''}'),
      phone: json['phone']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'rollNumber': rollNumber,
        'name': name,
        'dept': dept,
        'year': year,
        'phone': phone,
        'email': email,
      };
}
