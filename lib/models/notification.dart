class Notification {
  final int? id;
  final int userId;
  final String message;
  final bool isRead;
  final String createdAt;

  Notification({
    this.id,
    required this.userId,
    required this.message,
    this.isRead = false,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'message': message,
      'isRead': isRead ? 1 : 0,
      'createdAt': createdAt,
    };
  }

  static Notification fromMap(Map<String, dynamic> map) {
    return Notification(
      id: map['id'],
      userId: map['userId'],
      message: map['message'],
      isRead: map['isRead'] == 1,
      createdAt: map['createdAt'],
    );
  }
}