import 'package:chatbond/features/chat/domain/entities/user_profile.dart';
import 'package:chatbond/features/chat/presentation/widgets/user_profile_popup.dart';
import 'package:flutter/material.dart';

class ChatTile extends StatelessWidget {
  final UserProfileEntity userProfile;
  final Function onTap;

  const ChatTile({
    super.key,
    required this.userProfile,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      tileColor: Theme.of(context).colorScheme.secondaryContainer,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(10))),
      contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
      splashColor: Theme.of(context).colorScheme.surfaceDim,
      horizontalTitleGap: 10.0,
      minVerticalPadding: 4,
      onTap: () {
        onTap();
      },
      dense: false,
      leading: InkWell(
        onTap: () {
          UserProfilePopup.show(context, userProfile);
        },
        child: CircleAvatar(
          radius: 28,
          backgroundImage: userProfile.pfpURL != null
              ? NetworkImage(userProfile.pfpURL!)
              : const NetworkImage(
                  'https://t3.ftcdn.net/jpg/05/16/27/58/360_F_516275801_f3Fsp17x6HQK0xQgDQEELoTuERO4SsWV.jpg'),
        ),
      ),
      title: Text(
        userProfile.name,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
        ),
      ),
      // subtitle: Column(
      //   crossAxisAlignment: CrossAxisAlignment.start,
      //   children: [
      //     if (userProfile.username.isNotEmpty)
      //       Text(
      //         '${userProfile.username}',
      //         style: const TextStyle(
      //           fontSize: 13,
      //           color: Colors.grey,
      //         ),
      //       ),
      //     if (userProfile.relationship != null)
      //       Text(
      //         _relationshipText(userProfile.relationship!),
      //         style: TextStyle(
      //           fontSize: 12,
      //           color: _relationshipColor(
      //             context,
      //             userProfile.relationship!,
      //           ),
      //           fontWeight: FontWeight.w500,
      //         ),
      //       ),
      //   ],
      // ),
    );
  }

  String _relationshipText(String relationship) {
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
        return 'Start a conversation';
    }
  }

  Color _relationshipColor(
    BuildContext context,
    String relationship,
  ) {
    switch (relationship) {
      case 'ACTIVE':
        return Colors.green;

      case 'PENDING_SENT':
        return Colors.orange;

      case 'PENDING_RECEIVED':
        return Colors.blue;

      case 'REJECTED':
        return Colors.red;

      default:
        return Theme.of(context).colorScheme.primary;
    }
  }
}
