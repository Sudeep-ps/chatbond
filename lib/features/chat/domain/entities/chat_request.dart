import 'package:chatbond/features/chat/domain/entities/user_profile.dart';

enum ChatRequestStatus { pending, accepted, rejected }

class ChatRequestEntity {
  final String id;
  final UserProfileEntity fromUser;
  final UserProfileEntity toUser;
  final ChatRequestStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? chatId;

  ChatRequestEntity({
    required this.id,
    required this.fromUser,
    required this.toUser,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.chatId,
  });

  factory ChatRequestEntity.fromJson(Map<String, dynamic> json) {
    final statusStr = json['status'] ?? 'PENDING';
    final status = statusStr == 'ACCEPTED'
        ? ChatRequestStatus.accepted
        : statusStr == 'REJECTED'
            ? ChatRequestStatus.rejected
            : ChatRequestStatus.pending;

    return ChatRequestEntity(
      id: json['id'] ?? json['_id'] ?? '',
      fromUser: json['fromUser'] is Map
          ? UserProfileEntity(
              uid: json['fromUser']['uid'] ?? json['fromUser']['_id'] ?? '',
              name: json['fromUser']['name'] ?? '',
              username: json['fromUser']['username'] ?? '',
              pfpURL: json['fromUser']['pfpUrl'] ?? json['fromUser']['pfpURL'],
            )
          : UserProfileEntity(uid: '', name: '', username: ''),
      toUser: json['toUser'] is Map
          ? UserProfileEntity(
              uid: json['toUser']['uid'] ?? json['toUser']['_id'] ?? '',
              name: json['toUser']['name'] ?? '',
              username: json['toUser']['username'] ?? '',
              pfpURL: json['toUser']['pfpUrl'] ?? json['toUser']['pfpURL'],
            )
          : UserProfileEntity(uid: '', name: '', username: ''),
      status: status,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? '') ??
          DateTime.now(),
      chatId: json['chatId'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'fromUser': fromUser.toJson(),
      'toUser': toUser.toJson(),
      'status': status == ChatRequestStatus.accepted
          ? 'ACCEPTED'
          : status == ChatRequestStatus.rejected
              ? 'REJECTED'
              : 'PENDING',
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'chatId': chatId,
    };
  }
}
