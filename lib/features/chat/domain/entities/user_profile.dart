class UserProfileEntity {
  final String uid;
  final String name;
  final String username;
  final String? email;
  final String? pfpURL;
  final String? relationship;

  UserProfileEntity({
    required this.uid,
    required this.name,
    required this.username,
    this.email,
    this.pfpURL,
    this.relationship,
  });

  static String? normalizeRelationship(dynamic rawRelationship) {
    if (rawRelationship == null) return null;

    final normalized = rawRelationship.toString().trim();
    if (normalized.isEmpty) return null;

    final upper = normalized.toUpperCase();

    switch (upper) {
      case 'ACTIVE':
      case 'ACCEPTED':
        return 'ACTIVE';
      case 'PENDING':
      case 'PENDING_RECEIVED':
        return 'PENDING_RECEIVED';
      case 'PENDING_SENT':
        return 'PENDING_SENT';
      case 'REJECTED':
        return 'REJECTED';
      case 'NONE':
      case 'NULL':
        return null;
      default:
        return upper;
    }
  }

  factory UserProfileEntity.fromJson(Map<String, dynamic> json) {
    return UserProfileEntity(
      uid: json['id'] ?? json['uid'] ?? json['_id'] ?? '',
      name: json['name'] ?? '',
      username: json['username'] ?? '',
      email: json['email'],
      pfpURL: json['pfpUrl'] ?? json['pfpURL'],
      relationship: normalizeRelationship(json['relationship']),
    );
  }

  factory UserProfileEntity.fromFirestore(Map<String, dynamic> data) {
    return UserProfileEntity(
      uid: data['uid'] ?? '',
      name: data['name'] ?? '',
      username: data['username'] ?? '',
      pfpURL: data['pfpURL'],
      relationship: normalizeRelationship(data['relationship']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'name': name,
      'username': username,
      'email': email,
      'pfpURL': pfpURL,
      'relationship': relationship,
    };
  }

  Map<String, dynamic> toFirestore() {
    return {
      'uid': uid,
      'name': name,
      'username': username,
      'pfpURL': pfpURL,
      'relationship': relationship,
    };
  }
}
