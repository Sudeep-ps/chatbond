import 'dart:async';

import 'package:chatbond/core/exceptions/exceptions.dart';
import 'package:chatbond/core/network/api_client.dart';
import 'package:chatbond/core/websocket/socket_service.dart';
import 'package:chatbond/features/chat/data/datasources/chat_remote_data_source.dart';
import 'package:chatbond/features/chat/data/dto/create_chat_response.dart';
import 'package:chatbond/features/chat/domain/entities/chat.dart';
import 'package:chatbond/features/chat/domain/entities/chat_request.dart';
import 'package:chatbond/features/chat/domain/entities/message.dart';
import 'package:chatbond/features/chat/domain/entities/user_profile.dart';
import 'package:dio/dio.dart';

class ChatRemoteDataSourceImpl implements ChatRemoteDataSource {
  final ApiClient _apiClient;
  final SocketService _socketService;
  final Map<String, String> _chatIdCache = {}; // "uidA-uidB" (sorted) -> chatId

  ChatRemoteDataSourceImpl(this._apiClient, this._socketService);

  static List<Map<String, dynamic>> extractUserList(dynamic responseData) {
    if (responseData is List) {
      return responseData
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }

    if (responseData is Map) {
      final candidateKeys = ['users', 'results', 'data', 'items', 'matches'];

      for (final key in candidateKeys) {
        final value = responseData[key];
        if (value is List) {
          return value
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList();
        }
      }

      final directUser = responseData['user'];
      if (directUser is Map) {
        return [Map<String, dynamic>.from(directUser)];
      }
    }

    return const [];
  }

  Future<String?> _resolveImageKey(String? key) async {
    if (key == null || key.isEmpty) return key;
    try {
      final response =
          await _apiClient.dio.post('/storage/view-url', data: {'key': key});
      // Handle different response formats: plain string or {url: "..."}
      if (response.data is String) {
        return response.data as String;
      } else if (response.data is Map && response.data['url'] != null) {
        return response.data['url'] as String;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<MessageEntity> _resolveMessage(MessageEntity m) async {
    if (m.messageType != MessageType.Image) return m;
    final url = await _resolveImageKey(m.content);
    return MessageEntity(
        id: m.id,
        senderID: m.senderID,
        content: url ?? m.content,
        messageType: m.messageType,
        sentAt: m.sentAt);
  }

  String _pairKey(String uid1, String uid2) {
    final sorted = [uid1, uid2]..sort();
    return '${sorted[0]}-${sorted[1]}';
  }

  Future<String> _resolveChatId(String uid1, String uid2) async {
    final key = _pairKey(uid1, uid2);
    if (_chatIdCache.containsKey(key)) return _chatIdCache[key]!;
    try {
      final response =
          await _apiClient.dio.post('/chats', data: {'otherUserId': uid2});

      // Handle new response structure: {status, chat?, request?}
      String? chatId;

      if (response.data['chat'] != null) {
        // Chat was accepted or found
        chatId = response.data['chat']['id'] ?? response.data['chat']['_id'];
      } else if (response.data['request'] != null) {
        // Chat request was created (status: PENDING)
        // Extract chatId from the request or navigate differently
        // For now, get from the request's chat field if available
        chatId = response.data['request']['chatId'] ??
            response.data['request']['chat']?['id'] ??
            response.data['request']['chat']?['_id'];
      } else {
        // Fallback for old format
        chatId = response.data['id'] ?? response.data['_id'];
      }

      if (chatId == null || chatId.isEmpty) {
        throw FirestoreException('Could not extract chat ID from response');
      }

      _chatIdCache[key] = chatId;
      return chatId;
    } on DioException catch (e) {
      throw FirestoreException(
          e.response?.data['message']?.toString() ?? 'Could not resolve chat');
    }
  }

  @override
  Future<bool> checkChatExists(String uid1, String uid2) async {
    await _resolveChatId(
        uid1, uid2); // find-or-create is idempotent on the backend
    return true;
  }

  @override
  Future<void> createNewChat(String uid1, String uid2) async {
    await _resolveChatId(uid1, uid2);
  }

  @override
  Future<void> createUserProfile(UserProfileEntity userProfile) async {
    try {
      await _apiClient.dio.patch('/users/me', data: {
        'name': userProfile.name,
        if (userProfile.pfpURL != null) 'pfpUrl': userProfile.pfpURL,
      });
    } on DioException catch (e) {
      throw FirestoreException(e.response?.data['message']?.toString() ??
          'Could not update profile');
    }
  }

  @override
  Future<UserProfileEntity> getCurrentUserProfile() async {
    try {
      final response = await _apiClient.dio.get('/users/me');
      final profile = UserProfileEntity.fromJson(response.data);
      final resolvedUrl = await _resolveImageKey(profile.pfpURL);
      return UserProfileEntity(
        uid: profile.uid,
        name: profile.name,
        email: profile.email,
        username: profile.username,
        pfpURL: resolvedUrl,
        relationship: profile.relationship,
      );
    } on DioException catch (e) {
      throw FirestoreException(
          e.response?.data['message']?.toString() ?? 'Could not load profile');
    }
  }

  @override
  Stream<List<UserProfileEntity>> getUserProfiles() {
    // one-shot fetch (REST, not a live Firestore stream) — refresh by re-watching the provider
    return Stream.fromFuture(_fetchProfiles(''));
  }

  @override
  Stream<List<UserProfileEntity>> searchUserProfiles(String query) {
    return Stream.fromFuture(_fetchProfiles(query));
  }

  Future<List<UserProfileEntity>> _fetchProfiles(String query) async {
    try {
      final trimmedQuery = query.trim();

      print('SEARCH API CALLED');
      print('SEARCH QUERY: "$query"');
      final response = await _apiClient.dio.get(
        '/users',
        queryParameters: {
          if (trimmedQuery.isNotEmpty) 'q': trimmedQuery,
          if (trimmedQuery.isNotEmpty) 'search': trimmedQuery,
          if (trimmedQuery.isNotEmpty) 'username': trimmedQuery,
        },
      );
      print('SEARCH API RESPONSE: ${response.data}');

      final rawProfiles = extractUserList(response.data);
      final profiles = rawProfiles.map(UserProfileEntity.fromJson).toList();

      return Future.wait(profiles.map((p) async {
        final url = await _resolveImageKey(p.pfpURL);
        return UserProfileEntity(
            uid: p.uid,
            name: p.name,
            username: p.username,
            pfpURL: url,
            relationship: p.relationship);
      }));
    } on DioException catch (e) {
      throw FirestoreException(
          e.response?.data['message']?.toString() ?? 'Could not load users');
    }
  }

  @override
  Future<void> sendMessage(
      String uid1, String uid2, MessageEntity message) async {
    final chatId = await _resolveChatId(uid1, uid2);
    _socketService.sendMessage({
      'chatId': chatId,
      'content': message.content,
      'messageType':
          message.messageType == MessageType.Image ? 'IMAGE' : 'TEXT',
    });
  }

  @override
  Stream<ChatEntity> getChatData(String uid1, String uid2) {
    late final Stream<ChatEntity> stream;
    final controller = StreamController<ChatEntity>.broadcast(
      onCancel: () {},
    );

    () async {
      try {
        final chatId = await _resolveChatId(uid1, uid2);
        final history = await _apiClient.dio
            .get('/chats/$chatId/messages', queryParameters: {'take': 50});
        final messages = await Future.wait(
          (history.data as List)
              .map((j) => MessageEntity.fromJson(j))
              .toList()
              .reversed
              .map(_resolveMessage),
        );

        controller.add(ChatEntity(
            id: chatId, participants: [uid1, uid2], messages: messages));

        _socketService.joinChat(chatId);
        _socketService.onNewMessage((data) async {
          final incomingChatId = data['chatId'] ?? chatId;
          if (incomingChatId != chatId) return;
          final rawMessage = MessageEntity.fromJson(
              data is Map && data['message'] != null ? data['message'] : data);
          final newMessage = await _resolveMessage(rawMessage);
          messages.add(newMessage);
          controller.add(ChatEntity(
              id: chatId,
              participants: [uid1, uid2],
              messages: List.of(messages)));
        });
      } catch (e) {
        controller.addError(FirestoreException('Error loading chat: $e'));
      }
    }();

    stream = controller.stream;
    return stream;
  }

  @override
  Future<CreateChatResponseDto> createChatRequest(String otherUserId) async {
    try {
      final response = await _apiClient.dio
          .post('/chats', data: {'otherUserId': otherUserId});
      final dto = CreateChatResponseDto.fromJson(response.data);

      // Cache the chat ID if accepted
      if (dto.isAccepted && dto.chat != null) {
        // Note: We don't know the current user ID here, so we can't use _pairKey
        // This will be handled at a higher level
      }

      return dto;
    } on DioException catch (e) {
      throw FirestoreException(e.response?.data['message']?.toString() ??
          'Could not create chat request');
    }
  }

  Future<UserProfileEntity> _resolveUserProfile(dynamic userJson) async {
    if (userJson is! Map<String, dynamic>) {
      return UserProfileEntity(
        uid: '',
        name: '',
        username: '',
      );
    }
    final profile = UserProfileEntity.fromJson(userJson);
    final resolvedUrl = await _resolveImageKey(profile.pfpURL);
    return UserProfileEntity(
      uid: profile.uid,
      name: profile.name,
      username: profile.username,
      pfpURL: resolvedUrl,
      relationship: profile.relationship,
    );
  }

  @override
  Future<List<ChatRequestEntity>> getChatRequests() async {
    try {
      final response = await _apiClient.dio.get('/chats/requests');
      final requests = (response.data as List)
          .map((j) => ChatRequestEntity.fromJson(j))
          .toList();

      // Resolve image URLs for all user profiles in requests
      return Future.wait(requests.map((request) async {
        final fromUserResolved =
            await _resolveUserProfile(request.fromUser.toJson());
        final toUserResolved =
            await _resolveUserProfile(request.toUser.toJson());

        return ChatRequestEntity(
          id: request.id,
          fromUser: fromUserResolved,
          toUser: toUserResolved,
          status: request.status,
          createdAt: request.createdAt,
          updatedAt: request.updatedAt,
          chatId: request.chatId,
        );
      }));
    } on DioException catch (e) {
      throw FirestoreException(e.response?.data['message']?.toString() ??
          'Could not load chat requests');
    }
  }

  @override
  Future<ChatEntity> acceptChatRequest(String requestId) async {
    try {
      final response =
          await _apiClient.dio.patch('/chats/requests/$requestId/accept');

      if (response.data['chat'] != null) {
        return ChatEntity.fromJson(response.data['chat']);
      }

      throw FirestoreException('No chat returned after accepting request');
    } on DioException catch (e) {
      throw FirestoreException(e.response?.data['message']?.toString() ??
          'Could not accept chat request');
    }
  }

  @override
  Future<void> rejectChatRequest(String requestId) async {
    try {
      await _apiClient.dio.patch('/chats/requests/$requestId/reject');
    } on DioException catch (e) {
      throw FirestoreException(e.response?.data['message']?.toString() ??
          'Could not reject chat request');
    }
  }
}
