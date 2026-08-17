import 'package:chatbond/features/chat/domain/entities/user_profile.dart';
import 'package:chatbond/features/chat/presentation/providers/chat_provider.dart';
import 'package:chatbond/features/home/presentation/pages/home_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('home page shows active chat and request tabs', (tester) async {
    final profile = UserProfileEntity(
      uid: 'user-1',
      name: 'Test User',
      username: 'testuser',
      pfpURL: null,
      relationship: 'ACTIVE',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProfileProvider
              .overrideWith((ref) => Future.value(profile)),
          userProfilesProvider.overrideWith((ref) => Stream.value([])),
          chatRequestsProvider.overrideWith((ref) => Future.value([])),
          searchedUserProfilesProvider.overrideWith((ref) => Stream.value([])),
        ],
        child: const MaterialApp(
          home: HomePage(),
        ),
      ),
    );

    expect(find.byType(BottomNavigationBar), findsOneWidget);
    expect(find.text('Active Chats'), findsOneWidget);
    expect(find.text('Chat Requests'), findsOneWidget);
  });
}
