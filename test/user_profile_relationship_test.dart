import 'package:chatbond/features/chat/data/datasources/chat_remote_data_source_impl.dart';
import 'package:chatbond/features/chat/domain/entities/user_profile.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('UserProfileEntity relationship normalization', () {
    test('normalizes accepted and active values to ACTIVE', () {
      expect(
        UserProfileEntity.fromJson({'relationship': 'accepted'}).relationship,
        'ACTIVE',
      );
      expect(
        UserProfileEntity.fromJson({'relationship': 'ACTIVE'}).relationship,
        'ACTIVE',
      );
    });

    test('normalizes pending variants to pending relationship values', () {
      expect(
        UserProfileEntity.fromJson({'relationship': 'pending'}).relationship,
        'PENDING_RECEIVED',
      );
      expect(
        UserProfileEntity.fromJson({'relationship': 'pending_sent'})
            .relationship,
        'PENDING_SENT',
      );
      expect(
        UserProfileEntity.fromJson({'relationship': 'pending_received'})
            .relationship,
        'PENDING_RECEIVED',
      );
    });

    test('keeps rejected values normalized', () {
      expect(
        UserProfileEntity.fromJson({'relationship': 'rejected'}).relationship,
        'REJECTED',
      );
    });
  });

  group('ChatRemoteDataSourceImpl user search payload parsing', () {
    test('extracts list data from direct and wrapped backend responses', () {
      final directList = ChatRemoteDataSourceImpl.extractUserList([
        {'id': '1', 'username': 'alex'},
      ]);
      expect(directList.length, 1);
      expect(directList.first['username'], 'alex');

      final wrappedList = ChatRemoteDataSourceImpl.extractUserList({
        'users': [
          {'id': '2', 'username': 'zoe'},
        ],
      });
      expect(wrappedList.length, 1);
      expect(wrappedList.first['username'], 'zoe');
    });
  });
}
