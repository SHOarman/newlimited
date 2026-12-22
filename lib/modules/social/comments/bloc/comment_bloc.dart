import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:limlit_new/modules/social/comments/bloc/comment_event.dart';
import 'package:limlit_new/modules/social/comments/bloc/comment_state.dart';
import 'package:limlit_new/modules/social/comments/data/model/comment_model.dart';
import 'package:limlit_new/modules/social/comments/data/model/stories/story_comment_res.dart';
import 'package:limlit_new/modules/social/comments/domain/comment_repository.dart';

class CommentBloc extends Bloc<CommentEvent, CommentState> {
  final CommentRepository repository;

  CommentBloc(this.repository) : super(CommentsLoading()) {
    /// 🔹 FETCH COMMENTS
    on<FetchComments>((event, emit) async {
      emit(CommentsLoading());
      await _fetchCommentsInternal(
        event.postId,
        isStory: event.isStory,
        emit: emit,
      );
    });

    /// 🔹 ADD COMMENT / REPLY
    on<AddComment>((event, emit) async {
      if (state is! CommentsLoaded) return;
      final currentState = state as CommentsLoaded;

      if (currentState.isSubmitting) return;

      final userDetails = await repository.getAuthUserDetails();
      final currentUid = (userDetails['userId'] ?? currentState.currentUserId).toString();
      final name = ((userDetails['fullName'] ?? '') as String).isNotEmpty
          ? userDetails['fullName']
          : (userDetails['username'] ?? '');
      final avatar = userDetails['profilePicture'] ?? currentState.currentUserAvatar;

      final tempComment = CommentModel(
        id: 'temp_${DateTime.now().millisecondsSinceEpoch}',
        userId: currentUid,
        userName: (name as String).isNotEmpty ? name : 'Me',
        userAvatar: avatar ?? '',
        text: event.text,
        createdAt: DateTime.now(),
        parentId: event.parentId,
        isSending: true,
      );

      List<CommentModel> optimisticComments;
      if (event.parentId == null) {
        optimisticComments = [tempComment, ...currentState.comments];
      } else {
        optimisticComments = _addReply(currentState.comments, event.parentId!, tempComment);
      }

      emit(CommentsLoaded(
        optimisticComments,
        currentState.replyingTo,
        currentUserAvatar: currentState.currentUserAvatar,
        currentUserId: currentUid,
        totalCount: currentState.totalCount + 1,
        isSubmitting: true,
      ));

      try {
        print("\n=== DEBUG: ADDING COMMENT VIA API ===");
        print("Type: ${event.isStory ? 'STORY' : 'POST'} | TargetID: ${event.postId} | Text: ${event.text}");

        if (event.parentId == null) {
          if (event.isStory) {
            await repository.sendStoriesComment(event.postId, event.text);
          } else {
            await repository.sendComment(event.postId, event.text);
          }
        } else {
          await repository.sendCommentReply(
            event.parentId!,
            event.postId,
            event.text,
            isStory: event.isStory,
          );
        }

        print("=== DEBUG: COMMENT API SENT -> FETCHING REAL COMMENTS ===");

        await _fetchCommentsInternal(
          event.postId,
          isStory: event.isStory,
          targetParentId: event.parentId,
          emit: emit,
          currentState: currentState,
        );
      } catch (e, stacktrace) {
        print("❌ Error adding comment: $e\n$stacktrace");
        emit(CommentsLoaded(
          currentState.comments,
          currentState.replyingTo,
          currentUserAvatar: currentState.currentUserAvatar,
          currentUserId: currentState.currentUserId,
          totalCount: currentState.totalCount,
          isSubmitting: false,
        ));
      }
    });

    /// 🔹 SET REPLY MODE
    on<SetReplyMode>((event, emit) {
      if (state is CommentsLoaded) {
        final current = state as CommentsLoaded;
        emit(CommentsLoaded(
          current.comments,
          event.comment,
          currentUserAvatar: current.currentUserAvatar,
          currentUserId: current.currentUserId,
          totalCount: current.totalCount,
        ));
      }
    });

    /// 🔹 CANCEL REPLY MODE
    on<CancelReplyMode>((event, emit) {
      if (state is CommentsLoaded) {
        final current = state as CommentsLoaded;
        emit(CommentsLoaded(
          current.comments,
          null,
          currentUserAvatar: current.currentUserAvatar,
          currentUserId: current.currentUserId,
          totalCount: current.totalCount,
        ));
      }
    });

    /// 🔹 TOGGLE LIKE ON COMMENT (Optimistic update → then API call)
    on<ToggleCommentLike>((event, emit) async {
      print("💖 ToggleCommentLike EVENT RECEIVED: commentId=${event.commentId}, parentId=${event.parentId}");
      if (state is! CommentsLoaded) {
        print("💖 STATE IS NOT CommentsLoaded — skipping. Current state: ${state.runtimeType}");
        return;
      }
      final currentState = state as CommentsLoaded;
      List<CommentModel> updatedComments = List.from(currentState.comments);
      bool newIsLiked = false;

      if (event.parentId == null) {
        // Top-level comment
        final idx = updatedComments.indexWhere((c) => c.id == event.commentId);
        if (idx != -1) {
          newIsLiked = !updatedComments[idx].isLiked;
          updatedComments[idx] = updatedComments[idx].copyWith(
            isLiked: newIsLiked,
            likeCount: newIsLiked
                ? updatedComments[idx].likeCount + 1
                : (updatedComments[idx].likeCount > 0 ? updatedComments[idx].likeCount - 1 : 0),
          );
        }
      } else {
        // Reply
        final parentIdx = updatedComments.indexWhere((c) => c.id == event.parentId);
        if (parentIdx != -1) {
          final parent = updatedComments[parentIdx];
          final replies = List<CommentModel>.from(parent.replies);
          final idx = replies.indexWhere((r) => r.id == event.commentId);
          if (idx != -1) {
            newIsLiked = !replies[idx].isLiked;
            replies[idx] = replies[idx].copyWith(
              isLiked: newIsLiked,
              likeCount: newIsLiked
                  ? replies[idx].likeCount + 1
                  : (replies[idx].likeCount > 0 ? replies[idx].likeCount - 1 : 0),
            );
            updatedComments[parentIdx] = parent.copyWith(replies: replies);
          }
        }
      }

      final previousComments = List<CommentModel>.from(currentState.comments);

      // Emit optimistic UI update immediately
      emit(CommentsLoaded(
        updatedComments,
        currentState.replyingTo,
        currentUserAvatar: currentState.currentUserAvatar,
        currentUserId: currentState.currentUserId,
        totalCount: currentState.totalCount,
      ));

      // Then call API in the background and handle 404 / errors gracefully
      try {
        final res = await repository.toggleCommentLike(
          event.commentId,
          newIsLiked,
          isStory: event.isStory,
          reaction: event.reaction,
        );
        if (res is Map && (res['error'] != null || (res['status'] is num && (res['status'] as num) >= 400))) {
          final statusCode = res['status'];
          final errorMsg = statusCode == 404
              ? 'Comment not found'
              : 'Failed to update comment reaction';
          emit(CommentsLoaded(
            previousComments,
            currentState.replyingTo,
            currentUserAvatar: currentState.currentUserAvatar,
            currentUserId: currentState.currentUserId,
            totalCount: currentState.totalCount,
          ));
          Fluttertoast.showToast(msg: errorMsg);
        }
      } catch (e) {
        emit(CommentsLoaded(
          previousComments,
          currentState.replyingTo,
          currentUserAvatar: currentState.currentUserAvatar,
          currentUserId: currentState.currentUserId,
          totalCount: currentState.totalCount,
        ));
        Fluttertoast.showToast(msg: 'Failed to update comment reaction');
      }
    });

    /// 🔹 DELETE COMMENT OR REPLY (Optimistic remove + revert on 403/404/error)
    on<DeleteCommentRequested>((event, emit) async {
      if (state is! CommentsLoaded) return;
      final currentState = state as CommentsLoaded;
      final previousComments = List<CommentModel>.from(currentState.comments);
      final previousTotalCount = currentState.totalCount;

      List<CommentModel> updatedComments = List.from(currentState.comments);
      int removedDelta = 1;

      if (event.parentId == null) {
        final targetIdx = updatedComments.indexWhere((c) => c.id == event.commentId);
        if (targetIdx != -1) {
          removedDelta = 1 + updatedComments[targetIdx].replyCount;
          updatedComments.removeAt(targetIdx);
        }
      } else {
        final parentIndex = updatedComments.indexWhere((c) => c.id == event.parentId);
        if (parentIndex != -1) {
          final parent = updatedComments[parentIndex];
          final updatedReplies = List<CommentModel>.from(parent.replies)
            ..removeWhere((r) => r.id == event.commentId);
          updatedComments[parentIndex] = parent.copyWith(
            replies: updatedReplies,
            replyCount: parent.replyCount > 0 ? parent.replyCount - 1 : 0,
          );
        }
      }

      final nextTotalCount =
          (previousTotalCount - removedDelta) > 0 ? (previousTotalCount - removedDelta) : 0;

      // Optimistic removal
      emit(CommentsLoaded(
        updatedComments,
        currentState.replyingTo,
        currentUserAvatar: currentState.currentUserAvatar,
        currentUserId: currentState.currentUserId,
        totalCount: nextTotalCount,
      ));

      try {
        if (event.isStory && event.storyId != null && event.storyId!.isNotEmpty) {
          await repository.deleteStoryComment(event.storyId!, event.commentId);
        } else {
          await repository.deleteComment(event.commentId);
        }
        event.onSuccess?.call();
      } catch (e) {
        // Revert state on 403 / 404 / error and show message
        final msg = e.toString().replaceFirst('Exception: ', '');
        emit(CommentsLoaded(
          previousComments,
          currentState.replyingTo,
          currentUserAvatar: currentState.currentUserAvatar,
          currentUserId: currentState.currentUserId,
          totalCount: previousTotalCount,
        ));
        Fluttertoast.showToast(
          msg: msg.isNotEmpty ? msg : 'Failed to delete comment',
        );
      }
    });

    /// 🔹 FETCH REPLIES FOR A SPECIFIC COMMENT
    on<FetchReplies>((event, emit) async {
      if (state is! CommentsLoaded) return;
      final currentState = state as CommentsLoaded;

      // Mark this comment as loading replies in the state
      List<CommentModel> updatedComments = currentState.comments.map((comment) {
        if (comment.id == event.commentId) {
          return comment.copyWith(isRepliesLoading: true);
        }
        return comment;
      }).toList();
      emit(CommentsLoaded(
        updatedComments,
        currentState.replyingTo,
        currentUserAvatar: currentState.currentUserAvatar,
        currentUserId: currentState.currentUserId,
        totalCount: currentState.totalCount,
      ));

      // Check if replies are already fetched in memory
      final targetComment = currentState.comments.firstWhere(
        (c) => c.id == event.commentId,
        orElse: () => CommentModel(id: '', userName: '', userAvatar: '', text: '', createdAt: DateTime.now()),
      );

      if (targetComment.replies.isNotEmpty) {
        // Small delay for smooth loading indicator feedback if desired, or instant load
        await Future.delayed(const Duration(milliseconds: 150));
        updatedComments = currentState.comments.map((comment) {
          if (comment.id == event.commentId) {
            return comment.copyWith(
              isRepliesLoading: false,
              isRepliesLoaded: true,
            );
          }
          return comment;
        }).toList();
        emit(CommentsLoaded(
          updatedComments,
          currentState.replyingTo,
          currentUserAvatar: currentState.currentUserAvatar,
          currentUserId: currentState.currentUserId,
          totalCount: currentState.totalCount,
        ));
        return;
      }

      try {
        final repliesResponse = await repository.getCommentReplies(
          event.commentId,
          forceRefresh: true,
          isStory: event.isStory,
        );

        List<dynamic> repliesList = [];
        if (repliesResponse is List) {
          repliesList = repliesResponse;
        } else if (repliesResponse is Map) {
          if (repliesResponse['replies'] is List) {
            repliesList = repliesResponse['replies'];
          } else if (repliesResponse['data'] is List) {
            repliesList = repliesResponse['data'];
          } else if (repliesResponse['data'] is Map &&
              repliesResponse['data']['replies'] is List) {
            repliesList = repliesResponse['data']['replies'];
          } else if (repliesResponse['comments'] is List) {
            repliesList = repliesResponse['comments'];
          }
        }

        final parsedReplies = repliesList.map((r) {
          final reply = Comment.fromJson(r);
          final int liveReactionCount = r is Map
              ? ((r['reaction_count'] is num)
                  ? (r['reaction_count'] as num).toInt()
                  : ((r['like_count'] is num)
                      ? (r['like_count'] as num).toInt()
                      : reply.likeCount))
              : reply.likeCount;
          final bool hasUserReacted =
              (reply.userReaction != null && reply.userReaction!.isNotEmpty);
          return CommentModel(
            id: reply.id,
            userId: reply.userId,
            userName: reply.user.fullName.isNotEmpty ? reply.user.fullName : reply.user.username,
            userAvatar: reply.user.profilePicture,
            isVerified: reply.user.isVerified,
            text: reply.text,
            createdAt: reply.createdAt,
            likeCount: liveReactionCount,
            isLiked: hasUserReacted,
            parentId: event.commentId,
          );
        }).toList();

        // Get auth user info for reactions
        final userDetails = await repository.getAuthUserDetails();
        final currentUserId = userDetails['userId'] ?? '';

        // Fetch reactions for post comment replies (story replies already carry live reaction_count & user_reaction)
        final finalReplies = event.isStory
            ? parsedReplies
            : await Future.wait(parsedReplies.map((reply) async {
          int rLikeCount = 0;
          bool rIsLiked = false;
          try {
            final rReactResp = await repository.getCommentReactions(reply.id);
            List<dynamic> rList = [];
            if (rReactResp is Map) {
              if (rReactResp['data'] is List) {
                rList = rReactResp['data'];
              } else if (rReactResp['data'] is Map && rReactResp['data']['data'] is List) {
                rList = rReactResp['data']['data'];
              }
            } else if (rReactResp is List) {
              rList = rReactResp;
            }
            rLikeCount = rList.length;
            if (currentUserId.isNotEmpty) {
              rIsLiked = rList.any((r) {
                if (r is Map) {
                  return r['user_id'] == currentUserId ||
                      r['UserID'] == currentUserId ||
                      (r['user'] is Map && r['user']['id'] == currentUserId) ||
                      (r['User'] is Map && r['User']['ID'] == currentUserId) ||
                      (r['User'] is Map && r['User']['id'] == currentUserId);
                }
                return false;
              });
            }
          } catch (_) {}

          return reply.copyWith(
            likeCount: rLikeCount,
            isLiked: rIsLiked,
          );
        }));

        // Update the comment replies and set loading state to false, loaded to true
        updatedComments = currentState.comments.map((comment) {
          if (comment.id == event.commentId) {
            return comment.copyWith(
              replies: finalReplies,
              replyCount: finalReplies.length,
              isRepliesLoading: false,
              isRepliesLoaded: true,
            );
          }
          return comment;
        }).toList();

        emit(CommentsLoaded(
          updatedComments,
          currentState.replyingTo,
          currentUserAvatar: currentState.currentUserAvatar,
          currentUserId: currentState.currentUserId,
          totalCount: currentState.totalCount,
        ));
      } catch (e, stacktrace) {
        print('CommentBloc FetchReplies error: $e\n$stacktrace');
        // Reset loading state on error
        updatedComments = currentState.comments.map((comment) {
          if (comment.id == event.commentId) {
            return comment.copyWith(isRepliesLoading: false);
          }
          return comment;
        }).toList();
        emit(CommentsLoaded(
          updatedComments,
          currentState.replyingTo,
          currentUserAvatar: currentState.currentUserAvatar,
          currentUserId: currentState.currentUserId,
          totalCount: currentState.totalCount,
        ));
      }
    });

    on<CollapseReplies>((event, emit) {
      if (state is! CommentsLoaded) return;
      final currentState = state as CommentsLoaded;
      final updatedComments = currentState.comments.map((comment) {
        if (comment.id == event.commentId) {
          return comment.copyWith(isRepliesLoaded: false);
        }
        return comment;
      }).toList();
      emit(CommentsLoaded(
        updatedComments,
        currentState.replyingTo,
        currentUserAvatar: currentState.currentUserAvatar,
        currentUserId: currentState.currentUserId,
        totalCount: currentState.totalCount,
      ));
    });
  }

  // ============================
  // 🔥 HELPER FUNCTIONS
  // ============================

  Future<void> _fetchCommentsInternal(
    String postId, {
    required bool isStory,
    String? targetParentId,
    required Emitter<CommentState> emit,
    CommentsLoaded? currentState,
  }) async {
    try {
      print("\n=== DEBUG: FETCHING COMMENTS FROM API ===");
      print("Type: ${isStory ? 'STORY' : 'POST'} | ID: $postId");
      final response = isStory
          ? await repository.getStoriesComments(postId)
          : await repository.getPostComments(postId, forceRefresh: true);

      List<dynamic> commentsList = [];
      int? backendTotalCount;
      if (response is List) {
        commentsList = response;
      } else if (response is Map) {
        if (response['total_count'] is num) {
          backendTotalCount = (response['total_count'] as num).toInt();
        }
        if (response['comments'] != null) {
          commentsList = response['comments'];
        } else if (response['data'] != null && response['data'] is List) {
          commentsList = response['data'];
        } else if (response.containsKey('id') || response.containsKey('text')) {
          commentsList = [response];
        }
      }

      final comments = commentsList.map((c) {
        final comment = Comment.fromJson(c);
        final int liveReactionCount = c is Map
            ? ((c['reaction_count'] is num)
                ? (c['reaction_count'] as num).toInt()
                : ((c['like_count'] is num)
                    ? (c['like_count'] as num).toInt()
                    : comment.likeCount))
            : comment.likeCount;
        final bool hasUserReacted =
            (comment.userReaction != null && comment.userReaction!.isNotEmpty);
        return CommentModel(
          id: comment.id,
          userId: comment.userId,
          userName: comment.user.fullName.isNotEmpty ? comment.user.fullName : comment.user.username,
          userAvatar: comment.user.profilePicture,
          isVerified: comment.user.isVerified,
          text: comment.text,
          createdAt: comment.createdAt,
          likeCount: liveReactionCount,
          isLiked: hasUserReacted,
          replyCount: c is Map
              ? (c['reply_count'] ??
              c['replies_count'] ??
              c['replyCount'] ??
              (c['replies'] is List ? (c['replies'] as List).length : 0))
              : 0,
        );
      }).toList();

      final userDetails = await repository.getAuthUserDetails();
      final currentUserId = (userDetails['userId'] ?? '').toString();
      final avatar = userDetails['profilePicture'] ?? (currentState?.currentUserAvatar ?? '');

      final nestedComments = _buildCommentTree(comments);

      final updatedNestedComments = await Future.wait(nestedComments.map((comment) async {
        try {
          final shouldFetchReplies = (targetParentId != null && comment.id == targetParentId);
          List<dynamic> repliesList = [];
          if (shouldFetchReplies) {
            final repliesResponse = await repository.getCommentReplies(
              comment.id,
              forceRefresh: true,
              isStory: isStory,
            );
            if (repliesResponse is List) {
              repliesList = repliesResponse;
            } else if (repliesResponse is Map) {
              if (repliesResponse['replies'] is List) {
                repliesList = repliesResponse['replies'];
              } else if (repliesResponse['data'] is List) {
                repliesList = repliesResponse['data'];
              } else if (repliesResponse['data'] is Map &&
                  repliesResponse['data']['replies'] is List) {
                repliesList = repliesResponse['data']['replies'];
              } else if (repliesResponse['comments'] is List) {
                repliesList = repliesResponse['comments'];
              }
            }
          }

          final parsedReplies = repliesList.map((r) {
            final reply = Comment.fromJson(r);
            return CommentModel(
              id: reply.id,
              userId: reply.userId,
              userName: reply.user.fullName.isNotEmpty ? reply.user.fullName : reply.user.username,
              userAvatar: reply.user.profilePicture,
              isVerified: reply.user.isVerified,
              text: reply.text,
              createdAt: reply.createdAt,
              parentId: comment.id,
            );
          }).toList();

          int newLikeCount = comment.likeCount;
          bool newIsLiked = comment.isLiked;
          if (!isStory) {
            try {
              final reactResp = await repository.getCommentReactions(comment.id);
              List<dynamic> reactionsList = [];
              if (reactResp is Map) {
                if (reactResp['data'] is List) {
                  reactionsList = reactResp['data'];
                } else if (reactResp['data'] is Map && reactResp['data']['data'] is List) {
                  reactionsList = reactResp['data']['data'];
                }
              } else if (reactResp is List) {
                reactionsList = reactResp;
              }
              newLikeCount = reactionsList.length;

              if (currentUserId.isNotEmpty) {
                newIsLiked = reactionsList.any((r) {
                  if (r is Map) {
                    return r['user_id'] == currentUserId ||
                        r['UserID'] == currentUserId ||
                        (r['user'] is Map && r['user']['id'] == currentUserId) ||
                        (r['User'] is Map && r['User']['ID'] == currentUserId) ||
                        (r['User'] is Map && r['User']['id'] == currentUserId);
                  }
                  return false;
                });
              }
            } catch (_) {}
          }

          final finalReplies = await Future.wait(parsedReplies.map((reply) async {
            int rLikeCount = 0;
            bool rIsLiked = false;
            try {
              final rReactResp = await repository.getCommentReactions(reply.id);
              List<dynamic> rList = [];
              if (rReactResp is Map) {
                if (rReactResp['data'] is List) {
                  rList = rReactResp['data'];
                } else if (rReactResp['data'] is Map && rReactResp['data']['data'] is List) {
                  rList = rReactResp['data']['data'];
                }
              } else if (rReactResp is List) {
                rList = rReactResp;
              }
              rLikeCount = rList.length;
              if (currentUserId.isNotEmpty) {
                rIsLiked = rList.any((r) {
                  if (r is Map) {
                    return r['user_id'] == currentUserId ||
                        r['UserID'] == currentUserId ||
                        (r['user'] is Map && r['user']['id'] == currentUserId) ||
                        (r['User'] is Map && r['User']['ID'] == currentUserId) ||
                        (r['User'] is Map && r['User']['id'] == currentUserId);
                  }
                  return false;
                });
              }
            } catch (_) {}

            return reply.copyWith(
              likeCount: rLikeCount,
              isLiked: rIsLiked,
            );
          }));

          return comment.copyWith(
            replies: shouldFetchReplies ? finalReplies : comment.replies,
            replyCount: shouldFetchReplies ? finalReplies.length : (comment.replyCount > 0 ? comment.replyCount : finalReplies.length),
            likeCount: newLikeCount,
            isLiked: newIsLiked,
            isRepliesLoaded: shouldFetchReplies ? true : comment.isRepliesLoaded,
            isRepliesLoading: false,
          );
        } catch (_) {
          return comment;
        }
      }));

      int computedTotal = 0;
      for (final c in updatedNestedComments) {
        computedTotal += 1 + c.replyCount;
      }
      final effectiveTotalCount = backendTotalCount ?? computedTotal;

      emit(CommentsLoaded(
        updatedNestedComments,
        null,
        currentUserAvatar: avatar,
        currentUserId: currentUserId,
        totalCount: effectiveTotalCount,
        isSubmitting: false,
      ));
    } catch (e, stacktrace) {
      print('CommentBloc FetchComments error: $e\n$stacktrace');
      emit(CommentsLoaded(
        [],
        null,
        currentUserAvatar: currentState?.currentUserAvatar ?? '',
        currentUserId: currentState?.currentUserId ?? '',
        totalCount: currentState?.totalCount ?? 0,
        isSubmitting: false,
      ));
    }
  }

  List<CommentModel> _buildCommentTree(List<CommentModel> comments) {
    final Map<String, CommentModel> map = {for (var c in comments) c.id: c};
    final List<CommentModel> root = [];

    for (var comment in comments) {
      if (comment.parentId == null) {
        root.add(comment);
      } else {
        final parent = map[comment.parentId];
        if (parent != null) {
          parent.replies.add(comment);
        }
      }
    }

    return root;
  }

  /// Add reply recursively
  List<CommentModel> _addReply(
      List<CommentModel> comments,
      String parentId,
      CommentModel reply,
      ) {
    return comments.map((comment) {
      if (comment.id == parentId) {
        return comment.copyWith(
          replies: [...comment.replies, reply],
          replyCount: comment.replyCount + 1,
          isRepliesLoaded: true, // Show replies since user just added one
        );
      }
      return comment.copyWith(
        replies: _addReply(comment.replies, parentId, reply),
      );
    }).toList();
  }
}