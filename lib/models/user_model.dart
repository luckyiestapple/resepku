/// Domain model representing a locally registered user account.
class UserModel {
  const UserModel({
    required this.id,
    required this.name,
    required this.username,
    required this.email,
    this.createdAt = '',
  });

  final int id;
  final String name;
  final String username;
  final String email;
  final String createdAt;

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'] as int,
      name: (map['name'] ?? '').toString(),
      username: (map['username'] ?? '').toString(),
      email: (map['email'] ?? '').toString(),
      createdAt: (map['created_at'] ?? '').toString(),
    );
  }
}
