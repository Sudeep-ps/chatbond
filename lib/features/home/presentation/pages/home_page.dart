import 'package:chatbond/core/constants/app_constants.dart';
import 'package:chatbond/features/chat/presentation/pages/chat_page.dart';
import 'package:chatbond/features/chat/presentation/providers/chat_provider.dart';
import 'package:chatbond/features/chat/presentation/widgets/chat_tile.dart';
import 'package:chatbond/features/home/presentation/widgets/chat_requests_section.dart';
import 'package:delightful_toast/delight_toast.dart';
import 'package:delightful_toast/toast/components/toast_card.dart';
import 'package:delightful_toast/toast/utils/enums.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/storage/token_storage.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  bool _isRefreshing = false;
  late final PageController _pageController;
  late final TextEditingController _activeSearchController;
  late final TextEditingController _requestSearchController;
  String _activeSearchQuery = '';
  String _requestSearchQuery = '';
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _connectSocket();
    _pageController = PageController(initialPage: 0);
    _activeSearchController = TextEditingController();
    _requestSearchController = TextEditingController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _activeSearchController.dispose();
    _requestSearchController.dispose();
    super.dispose();
  }

  Future<void> _refreshHomeData() async {
    if (_isRefreshing) return;

    setState(() {
      _isRefreshing = true;
    });

    try {
      ref.invalidate(userProfilesProvider);
      ref.invalidate(chatRequestsProvider);
      ref.invalidate(currentUserProfileProvider);

      await Future.wait([
        ref.read(userProfilesProvider.future),
        ref.read(chatRequestsProvider.future),
      ]);
    } catch (e) {
      if (mounted) {
        _showToast(
          'Failed to refresh data',
          Icons.error,
          color: Colors.red,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isRefreshing = false;
        });
      }
    }
  }

  void _onPageChanged(int page) {
    setState(() {
      _currentPage = page;
    });
  }

  void _onTabTapped(int page) {
    _pageController.animateToPage(
      page,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
    );
  }

  Widget _buildSearchBar({
    required TextEditingController controller,
    required String hintText,
    required ValueChanged<String> onChanged,
  }) {
    return SizedBox(
      height: 52,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search),
          prefixIconColor: Theme.of(context).colorScheme.primary,
          hintText: hintText,
          filled: true,
          fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _activeChatsList(BuildContext context) {
    final userProfiles = ref.watch(userProfilesProvider);
    final query = _activeSearchQuery.trim().toLowerCase();

    return userProfiles.when(
      data: (profiles) {
        final activeProfiles = profiles
            .where((profile) => profile.relationship == 'ACTIVE')
            .where((profile) {
          if (query.isEmpty) return true;
          final haystack = '${profile.name} ${profile.username}'.toLowerCase();
          return haystack.contains(query);
        }).toList();

        if (activeProfiles.isEmpty) {
          return RefreshIndicator(
            onRefresh: _refreshHomeData,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [
                SizedBox(
                  height: 300,
                  child: Center(
                    child: Text('No active chats'),
                  ),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: _refreshHomeData,
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: activeProfiles.length,
            itemBuilder: (context, index) {
              final userProfile = activeProfiles[index];

              return Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 2,
                  horizontal: 3,
                ),
                child: ChatTile(
                  userProfile: userProfile,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => ChatPage(
                          chatUser: userProfile,
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        );
      },
      loading: () => const Center(
        child: CircularProgressIndicator(),
      ),
      error: (error, stackTrace) => Center(
        child: Text('Error: $error'),
      ),
    );
  }

  Widget _profileAvatar(String? imageUrl, {double radius = 20}) {
    final hasImage = imageUrl != null && imageUrl.trim().isNotEmpty;

    if (!hasImage) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: Colors.blueGrey,
        child: const Icon(Icons.person, color: Colors.white),
      );
    }

    return CircleAvatar(
      radius: radius,
      backgroundColor: Colors.blueGrey.shade100,
      child: ClipOval(
        child: Image.network(
          imageUrl,
          width: radius * 2,
          height: radius * 2,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const Icon(
            Icons.person,
            color: Colors.blueGrey,
          ),
        ),
      ),
    );
  }

  Future<void> _connectSocket() async {
    final token = await TokenStorage.getAccessToken();
    if (token != null) ref.read(socketServiceProvider).connect(token);
  }

  void _showToast(String text, IconData icon, {Color color = Colors.grey}) {
    try {
      DelightToastBar(
        autoDismiss: true,
        position: DelightSnackbarPosition.top,
        builder: (context) {
          return ToastCard(
            color: color,
            leading: Icon(icon, size: 20),
            title: Text(
              text,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
            ),
          );
        },
      ).show(context);
    } catch (e) {
      print(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUserProfile = ref.watch(currentUserProfileProvider);

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: const Text(
          'Messages',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: Colors.blueAccent,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: Center(
              child: InkWell(
                onTap: () async {
                  Navigator.of(context).pushNamed(AppConstants.profileRoute);
                },
                child: _profileAvatar(
                  currentUserProfile.hasValue &&
                          currentUserProfile.value != null
                      ? currentUserProfile.value!.pfpURL
                      : null,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: RefreshIndicator(
            onRefresh: _refreshHomeData,
            child: Column(
              children: [
                const SizedBox(height: 6),
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    onPageChanged: _onPageChanged,
                    physics: const BouncingScrollPhysics(),
                    children: [
                      _activeChatsPage(),
                      _chatRequestsPage(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentPage,
        onTap: _onTabTapped,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.chat_bubble_outline),
            activeIcon: Icon(Icons.chat_bubble),
            label: 'Active Chats',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.mail_outline),
            activeIcon: Icon(Icons.mail),
            label: 'Chat Requests',
          ),
        ],
      ),
    );
  }

  Widget _activeChatsPage() {
    final hasSearchQuery = _activeSearchQuery.trim().isNotEmpty;

    return Column(
      children: [
        _buildSearchBar(
          controller: _activeSearchController,
          hintText: 'Search active chats...',
          onChanged: (value) {
            setState(() {
              _activeSearchQuery = value;
            });
            ref.read(searchQueryProvider.notifier).state = value;
          },
        ),
        const SizedBox(height: 12),
        Expanded(
          child: hasSearchQuery
              ? _searchResults(context)
              : _activeChatsList(context),
        ),
      ],
    );
  }

  Widget _chatRequestsPage() {
    final currentUserProfile = ref.watch(currentUserProfileProvider);

    return Column(
      children: [
        _buildSearchBar(
          controller: _requestSearchController,
          hintText: 'Search requests...',
          onChanged: (value) {
            setState(() {
              _requestSearchQuery = value;
            });
            ref.read(searchQueryProvider.notifier).state = value;
          },
        ),
        const SizedBox(height: 12),
        Expanded(
          child: ChatRequestsSection(
            currentUserId:
                currentUserProfile.hasValue && currentUserProfile.value != null
                    ? currentUserProfile.value!.uid
                    : '',
            searchQuery: _requestSearchQuery,
            onAccept: (request) {
              if (!mounted) return;

              _showToast(
                'Request accepted',
                Icons.check,
                color: Colors.green,
              );

              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ChatPage(
                    chatUser: request.fromUser,
                  ),
                ),
              );
            },
            onReject: (request) {
              _showToast(
                'Request rejected',
                Icons.close,
                color: Colors.orange,
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _searchResults(BuildContext context) {
    final userProfiles = ref.watch(searchedUserProfilesProvider);

    return userProfiles.when(
      data: (profiles) {
        if (profiles.isEmpty) {
          return const Center(child: Text('No users found'));
        }
        profiles.sort((a, b) {
          const priority = {
            'ACTIVE': 0,
            'PENDING_RECEIVED': 1,
            'PENDING_SENT': 2,
            'REJECTED': 3,
          };

          final aPriority = priority[a.relationship] ?? 4;
          final bPriority = priority[b.relationship] ?? 4;

          return aPriority.compareTo(bPriority);
        });
        return ListView.builder(
          itemCount: profiles.length,
          itemBuilder: (context, index) {
            final userProfile = profiles[index];
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 3),
              child: ChatTile(
                userProfile: userProfile,
                onTap: () async {
                  switch (userProfile.relationship) {
                    case 'ACTIVE':
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => ChatPage(
                            chatUser: userProfile,
                          ),
                        ),
                      );
                      break;

                    case 'PENDING_SENT':
                      _showToast(
                        'Chat request already sent',
                        Icons.access_time,
                      );
                      break;

                    case 'PENDING_RECEIVED':
                      _showToast(
                        'This user has already sent you a chat request',
                        Icons.info,
                      );
                      break;

                    default:
                      try {
                        final response = await ref
                            .read(createChatRequestProvider.notifier)
                            .createRequest(userProfile.uid);

                        if (!mounted) return;

                        if (response.isAccepted) {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => ChatPage(
                                chatUser: userProfile,
                              ),
                            ),
                          );
                        } else if (response.isPending) {
                          ref.invalidate(chatRequestsProvider);
                          ref.invalidate(searchedUserProfilesProvider);
                          ref.invalidate(userProfilesProvider);

                          _showToast(
                            'Chat request sent',
                            Icons.access_time,
                          );
                        }
                      } catch (e) {
                        if (!mounted) return;

                        _showToast(
                          'Error: $e',
                          Icons.error,
                          color: Colors.red,
                        );
                      }
                  }
                },
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stackTrace) => Center(
        child: Text('Error: $error'),
      ),
    );
  }
}
