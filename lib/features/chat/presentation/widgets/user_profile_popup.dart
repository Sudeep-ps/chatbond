import 'package:chatbond/features/chat/domain/entities/user_profile.dart';
import 'package:flutter/material.dart';

class UserProfilePopup extends StatelessWidget {
  final UserProfileEntity userProfile;

  const UserProfilePopup({
    super.key,
    required this.userProfile,
  });

  static Future<void> show(
    BuildContext context,
    UserProfileEntity userProfile,
  ) {
    return showDialog(
      context: context,
      builder: (context) {
        return UserProfilePopup(
          userProfile: userProfile,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 180, vertical: 150),
      alignment: Alignment.topCenter,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Profile picture
            CircleAvatar(
              radius: 55,
              backgroundImage:
                  userProfile.pfpURL != null && userProfile.pfpURL!.isNotEmpty
                      ? NetworkImage(userProfile.pfpURL!)
                      : const NetworkImage(
                          'https://t3.ftcdn.net/jpg/05/16/27/58/360_F_516275801_f3Fsp17x6HQK0xQgDQEELoTuERO4SsWV.jpg',
                        ),
            ),

            const SizedBox(height: 16),

            // Name

            const SizedBox(height: 20),

            // Details
            _ProfileDetailTile(
              icon: Icons.person_outline,
              title: 'Name',
              value: userProfile.name,
            ),

            if (userProfile.username.isNotEmpty)
              _ProfileDetailTile(
                icon: Icons.alternate_email,
                title: 'Username',
                value: userProfile.username,
              ),

            if (userProfile.relationship != null)
              _ProfileDetailTile(
                icon: Icons.people_outline,
                title: 'Relationship',
                value: _relationshipText(userProfile.relationship!),
              ),

            if (userProfile.email?.isNotEmpty == true)
              _ProfileDetailTile(
                icon: Icons.email_outlined,
                title: 'Email',
                value: userProfile.email!,
              ),

            const SizedBox(height: 12),

            // Close button
            // SizedBox(
            //   width: double.infinity,
            //   child: FilledButton(
            //     onPressed: () => Navigator.of(context).pop(),
            //     child: const Text('Close'),
            //   ),
            // ),
          ],
        ),
      ),
    );
  }

  static String _relationshipText(String relationship) {
    switch (relationship) {
      case 'ACTIVE':
        return 'Active chat';
      case 'PENDING_SENT':
        return 'Request pending';
      case 'PENDING_RECEIVED':
        return 'Request received';
      case 'REJECTED':
        return 'Request rejected';
      default:
        return relationship;
    }
  }
}

class _ProfileDetailTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const _ProfileDetailTile({
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 20,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
