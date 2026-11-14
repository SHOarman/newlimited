import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_bloc.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_event.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_state.dart';
import 'package:limlit_new/modules/social/profiles/ui/edit/edit_profile_page.dart';

class ProfileActions extends StatelessWidget {
  final String userId;
  final String? currentUserId;
  final ProfileLoaded state;

  const ProfileActions({
    super.key,
    required this.userId,
    required this.currentUserId,
    required this.state,
  });

  static const Color primaryColor = Color(0xfff50083);

  @override
  Widget build(BuildContext context) {
    final isOwnProfile = userId.isEmpty || userId == currentUserId || state.user.id == currentUserId;

    if (isOwnProfile) {
      return Padding(
        padding: const EdgeInsets.only(left: 25.0, right: 25.0, top: 10.0, bottom: 5.0),
        child: Row(
          children: [
            Expanded(
              child: _actionButton(
                'Edit profile',
                onTap: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => EditProfilePage(user: state.user),
                    ),
                  );
                  if (context.mounted) {
                    context.read<ProfileBloc>().add(FetchProfileData());
                  }
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _actionButton(
                'Share profile',
                onTap: () {
                  Fluttertoast.showToast(msg: 'Share profile action triggered');
                },
              ),
            ),
          ],
        ),
      );
    }

    final friendStatus = state.user.friendshipStatus.toUpperCase();

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Padding(
        padding: const EdgeInsets.only(left: 25.0, right: 25.0, top: 10.0, bottom: 5.0),
        child: Row(
          children: [
            // --- Friend Request / Friendship Button ---
            if (friendStatus == 'ACCEPTED')
              _actionBtn('Friends', () {
                context.read<ProfileBloc>().add(
                  CancelFriendRequest(targetUserId: state.user.id),
                );
              })
            else if (friendStatus == 'PENDING')
              _actionBtn('Cancel Request', () {
                context.read<ProfileBloc>().add(
                  CancelFriendRequest(targetUserId: state.user.id),
                );
              })
            else if (friendStatus == 'PENDING_RECEIVED') ...[
              _actionBtn('Accept', () {
                context.read<ProfileBloc>().add(
                  AcceptFriendRequestOnProfile(
                    targetUserId: state.user.id,
                    requestId: state.user.friendRequestId,
                  ),
                );
              }),
              const SizedBox(width: 8),
              _actionBtn('Reject', () {
                context.read<ProfileBloc>().add(
                  RejectFriendRequestOnProfile(
                    targetUserId: state.user.id,
                    requestId: state.user.friendRequestId,
                  ),
                );
              }),
            ] else
              _actionBtn('Connect', () {
                context.read<ProfileBloc>().add(
                  AddFriendRequest(targetUserId: state.user.id),
                );
              }),
            
            const SizedBox(width: 8),

            // Follow/Unfollow button removed as requested to avoid 3-button layout



          ],
        ),
      ),
    );
  }

  Widget _actionButton(String text, {required VoidCallback onTap}) {
    return SizedBox(
      height: 40,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFF0F2F5),
          foregroundColor: Colors.black87,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          padding: EdgeInsets.zero,
        ),
        onPressed: onTap,
        child: Text(
          text,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  Widget _actionBtn(String text, VoidCallback onTap) {
    return ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: text == 'Accept' || text == 'Connect' || text == 'Follow'
            ? primaryColor
            : const Color(0xFFF0F2F5),
        foregroundColor: text == 'Accept' || text == 'Connect' || text == 'Follow'
            ? Colors.white
            : Colors.black87,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0)),
        elevation: 0,
      ),
      child: Text(
        text,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
      ),
    );
  }
}
