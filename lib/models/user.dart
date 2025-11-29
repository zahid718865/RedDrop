class User {
  final int? id;
  final String name;
  final String email;
  final String bloodType;
  final String? profilePic;
  final String? password; // Add password field

  User({
    this.id,
    required this.name,
    required this.email,
    required this.bloodType,
    this.profilePic,
    this.password,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'bloodType': bloodType,
      'profilePic': profilePic,
      'password': password,
    };
  }

  static User fromMap(Map<String, dynamic> map) {
    return User(
      id: map['id'],
      name: map['name'],
      email: map['email'],
      bloodType: map['bloodType'],
      profilePic: map['profilePic'],
      password: map['password'],
    );
  }
}