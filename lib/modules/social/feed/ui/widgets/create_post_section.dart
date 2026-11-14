import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:limlit_new/core/utils/deferred_widget.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_block.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_event.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_state.dart';
import 'package:limlit_new/modules/social/posts/create/ui/create_post_page.dart' deferred as create_post;

import '../../../profiles/ui/profile_page.dart';

class CreatePostSection extends StatelessWidget {
  final FeedState? state;
  final Color primaryColor;

  const CreatePostSection({
    super.key,
    required this.state,
    required this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    String userPic = state is FeedLoaded
        ? (state as FeedLoaded).userDetails!.profilePicture
        : "";

    String firstName = "";
    if (state is FeedLoaded) {
      final fullName = (state as FeedLoaded).userDetails!.fullName;
      if (fullName.isNotEmpty) {
        firstName = fullName.split(" ").first;
      } else {
        firstName = (state as FeedLoaded).userDetails!.username;
      }
    }
    final hintText = firstName.isNotEmpty
        ? "Share with your community, $firstName"
        : "Share with your community...";

    return GestureDetector(
      onTap: () {
        final bool isWide = MediaQuery.of(context).size.width > 600;
        if (isWide) {
          showDialog(
            context: context,
            barrierColor: Colors.black.withValues(alpha: 0.4),
            builder: (dialogContext) => Dialog(
              backgroundColor: Colors.transparent,
              elevation: 0,
              insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: DeferredWidget(
                loader: create_post.loadLibrary,
                builder: () => create_post.CreatePostPage(
                  userName: state is FeedLoaded
                      ? ((state as FeedLoaded).userDetails!.fullName.isNotEmpty
                          ? (state as FeedLoaded).userDetails!.fullName
                          : (state as FeedLoaded).userDetails!.username)
                      : 'User',
                  userAvatarUrl: state is FeedLoaded
                      ? (state as FeedLoaded).userDetails!.profilePicture
                      : "",
                ),
              ),
            ),
          ).then((_) {
            if (context.mounted) {
              context.read<FeedBloc>().add(FeedRequested());
            }
          });
        } else {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => DeferredWidget(
                loader: create_post.loadLibrary,
                builder: () => create_post.CreatePostPage(
                  userName: state is FeedLoaded
                      ? ((state as FeedLoaded).userDetails!.fullName.isNotEmpty
                          ? (state as FeedLoaded).userDetails!.fullName
                          : (state as FeedLoaded).userDetails!.username)
                      : 'User',
                  userAvatarUrl: state is FeedLoaded
                      ? (state as FeedLoaded).userDetails!.profilePicture
                      : "",
                ),
              ),
            ),
          ).then((_) {
            if (context.mounted) {
              context.read<FeedBloc>().add(FeedRequested());
            }
          });
        }
      },
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF5F8), // Soft light pink instead of heavy white
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.pink.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                GestureDetector(
                  onTap: () => state is FeedLoaded
                      ? Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) =>
                                ProfilePage(userId: (state as FeedLoaded).userId!),
                          ),
                        )
                      : null,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.grey,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: userPic.isNotEmpty
                        ? Image.network(
                            userPic,
                            fit: BoxFit.cover,
                            loadingBuilder: (context, child, loadingProgress) {
                              if (loadingProgress == null) return child;
                              return const Center(
                                child: SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Color(0xfff50083),
                                  ),
                                ),
                              );
                            },
                            errorBuilder: (_, __, ___) =>
                                const Icon(Icons.person, color: Colors.white),
                          )
                        : const Icon(Icons.person, color: Colors.white),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    onTap: () async {
                      await create_post.loadLibrary();
                      if (!context.mounted) return;
                      final bool isWide = MediaQuery.of(context).size.width > 600;
                      if (isWide) {
                        showDialog(
                          context: context,
                          barrierColor: Colors.black.withValues(alpha: 0.4),
                          builder: (dialogContext) => Dialog(
                            backgroundColor: Colors.transparent,
                            elevation: 0,
                            insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                            child: create_post.CreatePostPage(
                              userName: state is FeedLoaded
                                  ? ((state as FeedLoaded).userDetails!.fullName.isNotEmpty
                                      ? (state as FeedLoaded).userDetails!.fullName
                                      : (state as FeedLoaded).userDetails!.username)
                                  : 'User',
                              userAvatarUrl: state is FeedLoaded
                                  ? (state as FeedLoaded).userDetails!.profilePicture
                                  : "",
                            ),
                          ),
                        ).then((_) {
                          if (context.mounted) {
                            context.read<FeedBloc>().add(FeedRequested());
                          }
                        });
                      } else {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => create_post.CreatePostPage(
                              userName: state is FeedLoaded
                                  ? ((state as FeedLoaded).userDetails!.fullName.isNotEmpty
                                      ? (state as FeedLoaded).userDetails!.fullName
                                      : (state as FeedLoaded).userDetails!.username)
                                  : 'User',
                              userAvatarUrl: state is FeedLoaded
                                  ? (state as FeedLoaded).userDetails!.profilePicture
                                  : "",
                            ),
                          ),
                        ).then((_) {
                          if (context.mounted) {
                            context.read<FeedBloc>().add(FeedRequested());
                          }
                        });
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white, // Pure white inside the card to look crisp
                        borderRadius: BorderRadius.circular(25),
                        border: Border.all(color: const Color(0xFFFFD5E5)), // Subtle pink border
                      ),
                      child: Text(
                        hintText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Colors.grey[600], fontSize: 10),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                _postOption(Icons.photo_library_rounded, primaryColor, ""),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _postOption(IconData icon, Color color, String label) {
    return InkWell(
      onTap: () {},
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
