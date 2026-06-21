class UserModel {
  final String uid;
  final String fullName;
  final String email;
  final String role; // 'user' or 'admin'

  UserModel({
    required this.uid,
    required this.fullName,
    required this.email,
    required this.role,
  });

  factory UserModel.fromMap(Map<String, dynamic> data, String uid) {
    return UserModel(
      uid: uid,
      fullName: data['fullName'] ?? '',
      email: data['email'] ?? '',
      role: data['role'] ?? 'user',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'fullName': fullName,
      'email': email,
      'role': role,
    };
  }
}
