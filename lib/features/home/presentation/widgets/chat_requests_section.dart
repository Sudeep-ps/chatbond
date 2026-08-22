import 'package:chatbond/features/chat/domain/entities/chat_request.dart';
import 'package:chatbond/features/chat/presentation/providers/chat_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ChatRequestsSection extends ConsumerWidget {
  final String currentUserId;
  final Function(ChatRequestEntity) onAccept;
  final Function(ChatRequestEntity) onReject;
  final String searchQuery;

  const ChatRequestsSection({
    super.key,
    required this.currentUserId,
    required this.onAccept,
    required this.onReject,
    this.searchQuery = '',
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requestsAsync = ref.watch(chatRequestsProvider);

    return requestsAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(12),
        child: Center(
          child: CircularProgressIndicator(),
        ),
      ),
      error: (error, stackTrace) => Padding(
        padding: const EdgeInsets.all(12),
        child: Text(
          'Unable to load chat requests',
          style: TextStyle(
            color: Theme.of(context).colorScheme.error,
          ),
        ),
      ),
      data: (requests) {
        final normalizedQuery = searchQuery.trim().toLowerCase();

        final receivedRequests = requests
            .where(
          (request) =>
              request.toUser.uid == currentUserId &&
              request.status == ChatRequestStatus.pending,
        )
            .where((request) {
          if (normalizedQuery.isEmpty) return true;
          final user = request.fromUser;
          final haystack = '${user.name} ${user.username}'.toLowerCase();
          return haystack.contains(normalizedQuery);
        }).toList();

        final sentRequests = requests
            .where(
          (request) =>
              request.fromUser.uid == currentUserId &&
              request.status == ChatRequestStatus.pending,
        )
            .where((request) {
          if (normalizedQuery.isEmpty) return true;
          final user = request.toUser;
          final haystack = '${user.name} ${user.username}'.toLowerCase();
          return haystack.contains(normalizedQuery);
        }).toList();
        // Don't show anything if there are no requests.
        if (receivedRequests.isEmpty && sentRequests.isEmpty) {
          return const Center(
            child: Text('No chat requests'),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (receivedRequests.isNotEmpty)
              _buildReceivedRequests(
                context,
                ref,
                receivedRequests,
              ),
            if (sentRequests.isNotEmpty)
              _buildSentRequests(
                context,
                ref,
                sentRequests,
              ),
            const Divider(),
          ],
        );
      },
    );
  }

  Widget _buildReceivedRequests(
    BuildContext context,
    WidgetRef ref,
    List<ChatRequestEntity> requests,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: _sectionTitle(
                context,
                'Received Requests',
                requests.length,
              ),
            ),
            IconButton(
              onPressed: () {
                ref.invalidate(chatRequestsProvider);
              },
              icon: const Icon(Icons.refresh),
              tooltip: 'Refresh requests',
            ),
          ],
        ),
        const SizedBox(height: 4),
        ...requests.map(
          (request) => _ReceivedRequestTile(
            request: request,
            onAccept: () async {
              try {
                await ref
                    .read(acceptChatRequestProvider.notifier)
                    .acceptRequest(request.id);

                ref.invalidate(chatRequestsProvider);
                ref.invalidate(userProfilesProvider);
                ref.invalidate(searchedUserProfilesProvider);

                onAccept(request);

                if (context.mounted) {
                  _showSuccess(
                    context,
                    'Chat request accepted',
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  _showError(context, e.toString());
                }
              }
            },
            onReject: () async {
              try {
                await ref
                    .read(rejectChatRequestProvider.notifier)
                    .rejectRequest(request.id);

                ref.invalidate(chatRequestsProvider);
                ref.invalidate(userProfilesProvider);
                ref.invalidate(searchedUserProfilesProvider);

                onReject(request);

                if (context.mounted) {
                  _showSuccess(
                    context,
                    'Chat request rejected',
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  _showError(context, e.toString());
                }
              }
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSentRequests(
    BuildContext context,
    WidgetRef ref,
    List<ChatRequestEntity> requests,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _sectionTitle(
                context,
                'Sent Requests',
                requests.length,
              ),
            ),
            IconButton(
              onPressed: () {
                ref.invalidate(chatRequestsProvider);
              },
              icon: const Icon(Icons.refresh),
              tooltip: 'Refresh requests',
            ),
          ],
        ),
        const SizedBox(height: 4),
        ...requests.map(
          (request) => _SentRequestTile(
            request: request,
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(
    BuildContext context,
    String title,
    int count,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 4,
      ),
      child: Row(
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 7,
              vertical: 2,
            ),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.secondaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '$count',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showSuccess(
    BuildContext context,
    String message,
  ) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showError(
    BuildContext context,
    String message,
  ) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

class _ReceivedRequestTile extends StatelessWidget {
  final ChatRequestEntity request;
  final VoidCallback onAccept;
  final VoidCallback onReject;

  const _ReceivedRequestTile({
    required this.request,
    required this.onAccept,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    final user = request.fromUser;

    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: 4,
        vertical: 4,
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 4,
        ),
        leading: CircleAvatar(
          radius: 25,
          backgroundImage:
              user.pfpURL != null ? NetworkImage(user.pfpURL!) : null,
          child: user.pfpURL == null
              ? Text(
                  user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
                )
              : null,
        ),
        title: Text(
          user.name,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: const Text(
          'Wants to start a conversation',
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Accept',
              onPressed: onAccept,
              icon: const Icon(
                Icons.check_circle,
                color: Colors.green,
              ),
            ),
            IconButton(
              tooltip: 'Reject',
              onPressed: onReject,
              icon: const Icon(
                Icons.cancel,
                color: Colors.red,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SentRequestTile extends StatelessWidget {
  final ChatRequestEntity request;

  const _SentRequestTile({
    required this.request,
  });

  @override
  Widget build(BuildContext context) {
    final user = request.toUser;

    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: 4,
        vertical: 4,
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 4,
        ),
        leading: CircleAvatar(
          radius: 25,
          backgroundImage:
              user.pfpURL != null ? NetworkImage(user.pfpURL!) : null,
          child: user.pfpURL == null
              ? Text(
                  user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
                )
              : null,
        ),
        title: Text(
          user.name,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          _statusText(request.status),
        ),
        trailing: _statusChip(
          context,
          request.status,
        ),
      ),
    );
  }

  String _statusText(ChatRequestStatus status) {
    switch (status) {
      case ChatRequestStatus.pending:
        return 'Waiting for acceptance';
      case ChatRequestStatus.accepted:
        return 'Request accepted';
      case ChatRequestStatus.rejected:
        return 'Request rejected';
    }
  }

  Widget _statusChip(
    BuildContext context,
    ChatRequestStatus status,
  ) {
    String text;

    switch (status) {
      case ChatRequestStatus.pending:
        text = 'Pending';
        break;
      case ChatRequestStatus.accepted:
        text = 'Accepted';
        break;
      case ChatRequestStatus.rejected:
        text = 'Rejected';
        break;
    }

    return Chip(
      label: Text(
        text,
        style: const TextStyle(fontSize: 11),
      ),
      visualDensity: VisualDensity.compact,
    );
  }
}
