class User {
  final String id;
  final String username;
  final String role;
  final String status;

  const User({
    required this.id,
    required this.username,
    this.role = 'USER',
    this.status = 'ACTIVE',
  });

  bool get isAdmin => role == 'ADMIN';
  bool get isActive => status == 'ACTIVE';
  bool get isPending => status == 'PENDING';
  bool get isDisabled => status == 'DISABLED';

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'role': role,
      'status': status,
    };
  }

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: (json['id'] ?? '').toString(),
      username: (json['username'] ?? json['title'] ?? '').toString(),
      role: (json['role'] ?? 'USER').toString(),
      status: (json['status'] ?? 'ACTIVE').toString(),
    );
  }
}
