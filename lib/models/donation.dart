class Donation {
  final int? id;
  final int userId;
  final String bloodType;
  final String date;
  final String status;

  Donation({
    this.id,
    required this.userId,
    required this.bloodType,
    required this.date,
    required this.status,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'bloodType': bloodType,
      'date': date,
      'status': status,
    };
  }

  factory Donation.fromMap(Map<String, dynamic> map) {
    return Donation(
      id: map['id'],
      userId: map['userId'],
      bloodType: map['bloodType'],
      date: map['date'],
      status: map['status'],
    );
  }
}