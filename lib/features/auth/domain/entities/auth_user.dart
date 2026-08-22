class AuthUser {
  final String uid;
  final String? email;
  final String? username;
  final String? name;
  final String? pfpUrl;
  final bool isVerified;

  AuthUser({
    required this.uid,
    this.email,
    this.username,
    this.name,
    this.pfpUrl,
    this.isVerified = false,
  });

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      uid: json['id'] ?? '',
      email: json['email'],
      username: json['username'],
      name: json['name'],
      pfpUrl: json['pfpUrl'],
      isVerified: json['isVerified'] ?? json['verified'] ?? false,
    );
  }
}
