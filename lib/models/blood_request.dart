class BloodRequest {
  final int? id;
  final int userId;
  final String bloodType;
  final String status;
  final String requestDate;

  BloodRequest({
    this.id,
    required this.userId,
    required this.bloodType,
    required this.status,
    required this.requestDate,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'bloodType': bloodType,
      'status': status,
      'requestDate': requestDate,
    };
  }

  factory BloodRequest.fromMap(Map<String, dynamic> map) {
    return BloodRequest(
      id: map['id'],
      userId: map['userId'],
      bloodType: map['bloodType'],
      status: map['status'],
      requestDate: map['requestDate'],
    );
  }
}