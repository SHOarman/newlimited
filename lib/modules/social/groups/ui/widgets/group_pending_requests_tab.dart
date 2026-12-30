import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/social/groups/controllers/group_detail_controller.dart';
import 'package:limlit_new/modules/social/groups/data/models/group_model.dart';
import 'package:limlit_new/shared/widgets/hashtag_text.dart';

class GroupPendingRequestsTab extends StatelessWidget {
  final GroupDetailController controller;
  final GroupModel currentGroup;
  final Color primaryColor;

  const GroupPendingRequestsTab({
    super.key,
    required this.controller,
    required this.currentGroup,
    required this.primaryColor,
  });

  Future<void> _handleApprove(BuildContext context, PostModel post) async {
    final ok = await controller.approvePendingPost(post);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ok ? "Post approved!" : "Failed to approve post"),
          backgroundColor: ok ? Colors.green : Colors.red,
        ),
      );
    }
  }

  Future<void> _handleReject(BuildContext context, PostModel post) async {
    final reasonController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text("Reject Post"),
        content: TextField(
          controller: reasonController,
          maxLines: 2,
          decoration: const InputDecoration(
            hintText: "Reason (optional, e.g. Not relevant)",
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: const Text("Reject", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    final reason = reasonController.text.trim();
    reasonController.dispose();
    if (confirmed != true) return;

    final ok = await controller.rejectPendingPost(
      post,
      reason: reason.isEmpty ? null : reason,
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ok ? "Post rejected" : "Failed to reject post"),
          backgroundColor: ok ? Colors.orange : Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () => controller.fetchPendingPosts(),
      color: primaryColor,
      child: Obx(() {
        final statusFilter = controller.pendingStatusFilter.value;
        final isLoading = controller.isLoadingPending.value;
        final showModButtons =
            controller.canModerate.value || controller.isModerator(currentGroup);
        final pendingPosts = controller.pendingPosts;

        return ListView(
          padding: const EdgeInsets.all(14),
          children: [
            Row(
              children: [
                ChoiceChip(
                  label: const Text("Pending"),
                  selected: statusFilter == 'pending',
                  selectedColor: primaryColor.withValues(alpha: 0.14),
                  labelStyle: TextStyle(
                    color: statusFilter == 'pending' ? primaryColor : Colors.black87,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                  onSelected: (_) => controller.fetchPendingPosts(status: 'pending'),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text("Rejected"),
                  selected: statusFilter == 'rejected',
                  selectedColor: Colors.red.withValues(alpha: 0.12),
                  labelStyle: TextStyle(
                    color: statusFilter == 'rejected' ? Colors.red : Colors.black87,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                  onSelected: (_) => controller.fetchPendingPosts(status: 'rejected'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator(color: Color(0xfff50083))),
              )
            else if (pendingPosts.isEmpty)
              Card(
                color: Colors.white,
                elevation: 0.5,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(Icons.check_circle_outline, size: 42, color: Colors.grey[400]),
                        const SizedBox(height: 10),
                        Text(
                          statusFilter == 'rejected'
                              ? "No rejected posts"
                              : "No pending post requests",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: Colors.grey[700],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              ...pendingPosts.map((post) {
                final authorName = post.user?.fullName.isNotEmpty == true
                    ? post.user!.fullName
                    : (post.user?.username ?? 'Member');
                final authorAvatar = post.user?.profilePicture ?? '';
                final postTime = post.createdAt != null
                    ? DateFormat('MMM d, yyyy • h:mm a').format(post.createdAt!.toLocal())
                    : 'Just now';
                final isRejected =
                    post.approvalStatus.toLowerCase() == 'rejected' ||
                    statusFilter == 'rejected';

                return RepaintBoundary(
                  key: ValueKey('pending_post_${post.id}'),
                  child: Card(
                    color: Colors.white,
                    margin: const EdgeInsets.only(bottom: 12),
                    elevation: 0.5,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              ClipOval(
                                child: authorAvatar.isNotEmpty
                                    ? CachedNetworkImage(
                                        imageUrl: authorAvatar,
                                        width: 38,
                                        height: 38,
                                        memCacheWidth: 120,
                                        fadeInDuration: Duration.zero,
                                        fit: BoxFit.cover,
                                        errorWidget: (_, __, ___) => const CircleAvatar(
                                          radius: 19,
                                          child: Icon(Icons.person, size: 18),
                                        ),
                                      )
                                    : const CircleAvatar(
                                        radius: 19,
                                        child: Icon(Icons.person, size: 18),
                                      ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      authorName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                    Text(
                                      postTime,
                                      style: TextStyle(color: Colors.grey[500], fontSize: 11),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: isRejected
                                      ? Colors.red.withValues(alpha: 0.1)
                                      : Colors.orange.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  isRejected ? 'Rejected' : 'Pending',
                                  style: TextStyle(
                                    color: isRejected ? Colors.red : Colors.orange[800],
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (post.caption.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            HashtagText(
                              post.caption,
                              style: const TextStyle(
                                fontSize: 14,
                                color: Colors.black87,
                                height: 1.4,
                              ),
                            ),
                          ],
                          if (post.media.isNotEmpty && post.media.first.url.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: CachedNetworkImage(
                                imageUrl: post.media.first.thumbnailUrl?.isNotEmpty == true
                                    ? post.media.first.thumbnailUrl!
                                    : post.media.first.url,
                                height: 180,
                                width: double.infinity,
                                memCacheWidth: 600,
                                fadeInDuration: Duration.zero,
                                fit: BoxFit.cover,
                                errorWidget: (_, __, ___) => Container(
                                  height: 120,
                                  color: Colors.grey[200],
                                  child: const Center(child: Icon(Icons.videocam, color: Colors.grey)),
                                ),
                              ),
                            ),
                          ],
                          if (isRejected && post.rejectionReason.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.red.withValues(alpha: 0.06),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                "Reason: ${post.rejectionReason}",
                                style: const TextStyle(color: Colors.red, fontSize: 12),
                              ),
                            ),
                          ],
                          if (showModButtons && !isRejected) ...[
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: () => _handleApprove(context, post),
                                    icon: const Icon(Icons.check, size: 18),
                                    label: const Text("Approve", style: TextStyle(fontWeight: FontWeight.bold)),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.green,
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () => _handleReject(context, post),
                                    icon: const Icon(Icons.close, size: 18),
                                    label: const Text("Reject", style: TextStyle(fontWeight: FontWeight.bold)),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.red,
                                      side: const BorderSide(color: Colors.red),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              }),
          ],
        );
      }),
    );
  }
}
