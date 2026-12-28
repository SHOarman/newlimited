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

  static const Color primaryColor = Color(0xFFF50083);

  @override
  Widget build(BuildContext context) {
    final user = state.user;
    final isOwnProfile =
        userId.isEmpty || userId == currentUserId || user.id == currentUserId;

    if (isOwnProfile) {
      return Padding(
        padding: const EdgeInsets.only(
          left: 25.0,
          right: 25.0,
          top: 10.0,
          bottom: 5.0,
        ),
        child: Row(
          children: [
            Expanded(
              child: _actionButton(
                'Edit profile',
                onTap: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => EditProfilePage(user: user),
                    ),
                  );
                  if (context.mounted) {
                    context
                        .read<ProfileBloc>()
                        .add(FetchProfileData(forceRefresh: true));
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

    final isAccepted = user.isFriendAccepted;
    final isRequestReceived = user.isFriendRequestReceived;
    final isRequestSent = user.isFriendRequestSent;
    final isFollowing = user.isFollowing;

    final followButton = _buildFollowButton(context, isFollowing);

    return Padding(
      padding: const EdgeInsets.only(
        left: 25.0,
        right: 25.0,
        top: 12.0,
        bottom: 6.0,
      ),
      child: isRequestReceived
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _primaryButton(
                        label: 'Accept',
                        icon: Icons.check_rounded,
                        onTap: () {
                          context.read<ProfileBloc>().add(
                                AcceptFriendRequestOnProfile(
                                  targetUserId: user.id,
                                  requestId: user.effectiveFriendRequestTargetId,
                                ),
                              );
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _secondaryButton(
                        label: 'Decline',
                        icon: Icons.close_rounded,
                        onTap: () {
                          context.read<ProfileBloc>().add(
                                RejectFriendRequestOnProfile(
                                  targetUserId: user.id,
                                  requestId: user.effectiveFriendRequestTargetId,
                                ),
                              );
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                followButton,
              ],
            )
          : Row(
              children: [
                Expanded(
                  child: isAccepted
                      ? _connectedButton(
                          context,
                          onTap: () => _confirmUnfriend(context),
                        )
                      : isRequestSent
                          ? _secondaryButton(
                              label: 'Cancel Request',
                              icon: Icons.person_remove_alt_1_outlined,
                              onTap: () {
                                context.read<ProfileBloc>().add(
                                      CancelFriendRequest(
                                        targetUserId: user.id,
                                        requestId:
                                            user.effectiveFriendRequestTargetId,
                                      ),
                                    );
                              },
                            )
                          : _primaryButton(
                              label: 'Connect',
                              icon: Icons.person_add_alt_1_rounded,
                              onTap: () {
                                context.read<ProfileBloc>().add(
                                      AddFriendRequest(targetUserId: user.id),
                                    );
                              },
                            ),
                ),
                const SizedBox(width: 10),
                Expanded(child: followButton),
              ],
            ),
    );
  }

  Widget _buildFollowButton(BuildContext context, bool isFollowing) {
    final user = state.user;
    if (isFollowing) {
      return SizedBox(
        height: 40,
        child: ElevatedButton.icon(
          onPressed: () {
            context.read<ProfileBloc>().add(
                  ToggleFollowUser(
                    targetUserId: user.id,
                    isFollowing: true,
                  ),
                );
          },
          icon: const Icon(Icons.check_rounded, size: 17),
          label: const Text(
            'Following',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFF0F2F5),
            foregroundColor: const Color(0xFF1F2937),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12),
          ),
        ),
      );
    }

    final followLabel = user.isFollowedBy ? 'Follow Back' : 'Follow';
    return SizedBox(
      height: 40,
      child: OutlinedButton.icon(
        onPressed: () {
          context.read<ProfileBloc>().add(
                ToggleFollowUser(
                  targetUserId: user.id,
                  isFollowing: false,
                ),
              );
        },
        icon: const Icon(Icons.add_rounded, size: 18),
        label: Text(
          followLabel,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryColor,
          backgroundColor: const Color(0xFFFFF0F6),
          side: BorderSide(color: primaryColor.withValues(alpha: 0.45)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12),
        ),
      ),
    );
  }

  Widget _primaryButton({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      height: 40,
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 17),
        label: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12),
        ),
      ),
    );
  }

  Widget _secondaryButton({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      height: 40,
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 17),
        label: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFF0F2F5),
          foregroundColor: const Color(0xFF1F2937),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 10),
        ),
      ),
    );
  }

  Widget _connectedButton(BuildContext context, {required VoidCallback onTap}) {
    return SizedBox(
      height: 40,
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: const Icon(Icons.how_to_reg_rounded, size: 17),
        label: const Text(
          'Connected',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryColor,
          backgroundColor: const Color(0xFFFFF0F6),
          side: BorderSide(color: primaryColor.withValues(alpha: 0.45)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12),
        ),
      ),
    );
  }

  void _confirmUnfriend(BuildContext context) {
    final profileBloc = context.read<ProfileBloc>();
    final user = state.user;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => Material(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Text(
                  'Connected with ${user.fullName}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF111827),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Remove ${user.fullName} from your connections?',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                ),
                const SizedBox(height: 18),
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  tileColor: const Color(0xFFFEF2F2),
                  leading: const Icon(
                    Icons.person_remove_rounded,
                    color: Color(0xFFDC2626),
                  ),
                  title: const Text(
                    'Unfriend / Disconnect',
                    style: TextStyle(
                      color: Color(0xFFDC2626),
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    profileBloc.add(
                      CancelFriendRequest(
                        targetUserId: user.id,
                        requestId: user.effectiveFriendRequestTargetId,
                        isUnfriend: true,
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: () => Navigator.pop(sheetCtx),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(
                        color: Colors.black54,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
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
            borderRadius: BorderRadius.circular(10),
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
}
