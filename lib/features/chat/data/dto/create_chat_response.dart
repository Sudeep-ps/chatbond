/// Models to handle the POST /chats response which can be either ACCEPTED or PENDING
/// The response structure varies based on the status

class CreateChatResponseDto {
  final String status; // 'ACCEPTED' or 'PENDING'
  final Map<String, dynamic>? chat;
  final Map<String, dynamic>? request;

  CreateChatResponseDto({
    required this.status,
    this.chat,
    this.request,
  });

  factory CreateChatResponseDto.fromJson(Map<String, dynamic> json) {
    return CreateChatResponseDto(
      status: json['status'] ?? '',
      chat: json['chat'] as Map<String, dynamic>?,
      request: json['request'] as Map<String, dynamic>?,
    );
  }

  bool get isAccepted => status == 'ACCEPTED';
  bool get isPending => status == 'PENDING';
}
