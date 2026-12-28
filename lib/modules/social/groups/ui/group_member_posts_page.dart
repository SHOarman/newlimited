import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:limlit_new/modules/social/groups/controllers/group_member_posts_controller.dart';
import 'package:limlit_new/modules/social/groups/ui/widgets/group_post_card.dart';
import 'package:limlit_new/modules/social/profiles/ui/profile_page.dart';
import 'package:limlit_new/shared/widgets/verified_badge.dart';
import 'package:limlit_new/shared/widgets/web_centered_container.dart';

class GroupMemberPostsPage extends StatelessWidget {
  final String groupId;
  final String groupName;
  final String userId;
  final String? initialName;
  final String? initialAvatar;

  static const Color primaryColor = Color(0xfff50083);

  const GroupMemberPostsPage({
    super.key,
    required this.groupId,
    required this.groupName,
    required this.userId,
    this.initialName,
    this.initialAvatar,
  });

  @override
  Widget build(BuildContext context) {
    return GetX<GroupMemberPostsController>(
      tag: '${groupId}_$userId',
      autoRemove: true,
      init: GroupMemberPostsController(groupId: groupId, userId: userId),
      builder: (controller) {
        final memberMap = controller.member.value;
        final fullName = (memberMap?['full_name'] ?? initialName ?? 'Member').toString();
        final username = (memberMap?['username'] ?? '').toString();
        final avatar = (memberMap?['profile_picture'] ?? initialAvatar ?? '').toString();
        final isVerified = memberMap?['is_verified'] == true;
        final role = (memberMap?['role'] ?? (memberMap?['is_owner'] == true ? 'owner' : 'member')).toString();
        final totalPosts = (memberMap?['total_post_count'] is num)
            ? (memberMap!['total_post_count'] as num).toInt()
            : controller.posts.length;
        final joinedAtRaw = memberMap?['joined_at']?.toString();
        final joinedAt = joinedAtRaw != null ? DateTime.tryParse(joinedAtRaw) : null;

        return WebPageFrame(
          maxWidth: 760,
          child: Scaffold(
          backgroundColor: Colors.grey[100],
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0.5,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new, color: primaryColor, size: 22),
              onPressed: () => Navigator.pop(context),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fullName,
                  style: const TextStyle(
                    color: Colors.black87,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Text(
                  'in $groupName',
                  style: TextStyle(color: Colors.grey[600], fontSize: 11),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => ProfilePage(userId: userId)),
                ),
                child: const Text(
                  'View Profile',
                  style: TextStyle(color: primaryColor, fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: controller.loadData,
            color: primaryColor,
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 12),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: _buildMemberSummaryCard(
                    fullName: fullName,
                    username: username,
                    avatar: avatar,
                    isVerified: isVerified,
                    role: role,
                    totalPosts: totalPosts,
                    joinedAt: joinedAt,
                  ),
                ),
                const SizedBox(height: 12),
                if (controller.isLoading.value)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Center(child: CircularProgressIndicator(color: primaryColor)),
                  )
                else if (controller.error.value != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: Column(
                        children: [
                          Text(controller.error.value!, style: const TextStyle(color: Colors.grey)),
                          const SizedBox(height: 10),
                          ElevatedButton(
                            onPressed: controller.loadData,
                            style: ElevatedButton.styleFrom(backgroundColor: primaryColor),
                            child: const Text('Retry', style: TextStyle(color: Colors.white)),
                          ),
                        ],
                      ),
                    ),
                  )
                else if (controller.posts.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 48),
                    child: Center(
                      child: Text(
                        'No posts in this group yet',
                        style: TextStyle(color: Colors.grey[600], fontSize: 14),
                      ),
                    ),
                  )
                else
                  ...controller.posts.map(
                    (post) => GroupPostCard(
                      key: ValueKey('member_post_${post.id}'),
                      post: post,
                      primaryColor: primaryColor,
                      canPin: false,
                      fallbackAuthorName: fullName,
                      fallbackAuthorAvatar: avatar,
                      disableAuthorTap: true,
                      onReactionChanged: (reaction, isRemoving) {
                        controller.togglePostReaction(post.id, reaction, isRemoving);
                      },
                      onCommentDelta: (delta) {
                        controller.updatePostCommentCount(post.id, delta);
                      },
                      onCommentTotal: (total) {
                        controller.setPostCommentCount(post.id, total);
                      },
                      onSharePost: (caption, visibility) {
                        return controller.sharePost(
                          post.id,
                          caption: caption,
                          visibility: visibility,
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
        );
      },
    );
  }

  Widget _buildMemberSummaryCard({
    required String fullName,
    required String username,
    required String avatar,
    required bool isVerified,
    required String role,
    required int totalPosts,
    required DateTime? joinedAt,
  }) {
    return Card(
      color: Colors.white,
      elevation: 0.5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            ClipOval(
              child: avatar.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: avatar,
                      width: 58,
                      height: 58,
                      memCacheWidth: 200,
                      fadeInDuration: Duration.zero,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => _fallbackAvatar(58, 28),
                    )
                  : _fallbackAvatar(58, 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          fullName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                      if (isVerified) ...[
                        const SizedBox(width: 4),
                        const VerifiedBadge(size: 16),
                      ],
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: role.toLowerCase() == 'owner'
                              ? primaryColor.withValues(alpha: 0.12)
                              : Colors.grey[200],
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          role.isNotEmpty
                              ? '${role[0].toUpperCase()}${role.substring(1).toLowerCase()}'
                              : 'Member',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: role.toLowerCase() == 'owner' ? primaryColor : Colors.black87,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (username.isNotEmpty)
                    Text('@$username', style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                  const SizedBox(height: 6),
                  Text(
                    '$totalPosts ${totalPosts == 1 ? 'post' : 'posts'} in this group'
                    '${joinedAt != null ? ' • Joined ${DateFormat('MMM yyyy').format(joinedAt.toLocal())}' : ''}',
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fallbackAvatar(double size, double iconSize) => Container(
        width: size,
        height: size,
        color: Colors.grey[200],
        child: Icon(Icons.person, color: Colors.grey, size: iconSize),
      );
}
