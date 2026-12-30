import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/core/utils/number_formatter.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_bloc.dart';
import 'package:limlit_new/modules/social/profiles/data/model/profile_model.dart';
import 'package:limlit_new/modules/social/profiles/data/model/review_model.dart';
import 'package:limlit_new/modules/social/profiles/domain/profile_repository.dart';
import 'package:limlit_new/shared/widgets/verified_badge.dart';

class ProfileReviewsPage extends StatefulWidget {
  final ProfileModel user;

  const ProfileReviewsPage({super.key, required this.user});

  @override
  State<ProfileReviewsPage> createState() => _ProfileReviewsPageState();
}

class _ProfileReviewsPageState extends State<ProfileReviewsPage> {
  final Color primaryColor = const Color(0xfff50083);

  String _selectedSort = 'Most Recent';

  final List<ReviewModel> _reviews = [];
  bool _isLoading = false;
  bool _hasMore = true;
  int _currentPage = 1;
  int _totalReviews = 0;
  double _overallRating = 0.0;
  bool _didMutate = false;

  final ScrollController _scrollController = ScrollController();
  bool _alreadyReviewedConflict = false;
  bool? _serverHasReviewed;
  bool? _serverCanReview;
  String _serverCanReviewReason = '';
  bool _lockedForbidden = false;
  final Set<String> _likingReviewIds = {};
  final Set<String> _reportedReviewIds = {};
  String _currentUserId = '';

  bool get _isOwnProfile =>
      _currentUserId.isNotEmpty && _currentUserId == widget.user.id;

  bool get _isLockedForViewer =>
      widget.user.isProfileLocked &&
      !_isOwnProfile &&
      widget.user.friendshipStatus.toLowerCase() != 'accepted';

  bool get _isReviewLocked =>
      _lockedForbidden ||
      _isLockedForViewer ||
      (_serverCanReview == false &&
          _serverCanReviewReason.toLowerCase() ==
              'profile_locked_friends_only');

  bool get _hasAlreadyReviewed =>
      _alreadyReviewedConflict ||
      _serverHasReviewed == true ||
      (_currentUserId.isNotEmpty &&
          _reviews.any((r) => r.author.id == _currentUserId));

  bool get _canWriteReview =>
      !_isOwnProfile &&
      !_hasAlreadyReviewed &&
      !_isReviewLocked &&
      _serverCanReview != false;

  @override
  void initState() {
    super.initState();
    _currentUserId = getIt<AuthLocalDataSource>().getUserIdSync() ?? '';
    _totalReviews = widget.user.totalReviewCount;
    _overallRating = widget.user.overallRating;
    _scrollController.addListener(_onScroll);
    _ensureCurrentUserId();
    _fetchReviews();
  }

  Future<void> _ensureCurrentUserId() async {
    if (_currentUserId.isNotEmpty) return;
    final id = await getIt<AuthLocalDataSource>().getUserId();
    if (mounted && id != null && id.isNotEmpty) {
      setState(() {
        _currentUserId = id;
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 200 &&
        !_isLoading &&
        _hasMore) {
      _fetchReviews(isLoadMore: true);
    }
  }

  void _onSortChanged(String newSort) {
    if (newSort == _selectedSort) return;
    setState(() {
      _selectedSort = newSort;
      _reviews.clear();
      _currentPage = 1;
      _hasMore = true;
    });
    _fetchReviews();
  }

  String _getSortKey() {
    switch (_selectedSort) {
      case 'Oldest':
        return 'oldest';
      case 'Highest Rated':
        return 'highest';
      case 'Lowest Rated':
        return 'lowest';
      case 'Most Liked':
        return 'most_liked';
      case 'Most Recent':
      default:
        return 'newest';
    }
  }

  void _showFeedback(
    String message, {
    _FeedbackType type = _FeedbackType.info,
  }) {
    if (!mounted) return;
    final Color bgColor;
    final IconData icon;
    switch (type) {
      case _FeedbackType.success:
        bgColor = const Color(0xFF059669);
        icon = Icons.check_circle_rounded;
        break;
      case _FeedbackType.error:
        bgColor = const Color(0xFFDC2626);
        icon = Icons.error_outline_rounded;
        break;
      case _FeedbackType.warning:
        bgColor = const Color(0xFFD97706);
        icon = Icons.info_outline_rounded;
        break;
      case _FeedbackType.info:
        bgColor = const Color(0xFF1F2937);
        icon = Icons.info_outline_rounded;
        break;
    }

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: bgColor,
        elevation: 6,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        duration: const Duration(seconds: 3),
        content: Row(
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _refreshReviews() async {
    if (!mounted) return;
    setState(() {
      _currentPage = 1;
      _hasMore = true;
    });
    await _fetchReviews(isLoadMore: false, force: true);
  }

  Future<void> _fetchReviews({bool isLoadMore = false, bool force = false}) async {
    if (_isLoading && !force) return;
    final pageToFetch = isLoadMore ? _currentPage : 1;
    if (mounted) {
      setState(() {
        _isLoading = true;
      });
    }

    try {
      final repository = getIt<ProfileRepository>();
      final responseData = await repository.getReviews(
        entityId: widget.user.id,
        page: pageToFetch,
        limit: 10,
        sort: _getSortKey(),
      );

      final response = ReviewResponse.fromJson(responseData);

      if (mounted) {
        setState(() {
          _totalReviews = response.totalReviewCount;
          _overallRating = response.overallRating;
          if (response.hasReviewed != null) {
            _serverHasReviewed = response.hasReviewed;
          }
          if (response.canReview != null) {
            _serverCanReview = response.canReview;
          }
          if (response.canReviewReason.isNotEmpty) {
            _serverCanReviewReason = response.canReviewReason;
          }
          if (isLoadMore) {
            _reviews.addAll(response.data);
          } else {
            _reviews.clear();
            _reviews.addAll(response.data);
          }
          _currentPage = pageToFetch + 1;
          _hasMore = _currentPage <= response.totalPages;
        });
      }
    } catch (e) {
      debugPrint('Error fetching reviews: $e');
      if (mounted && !isLoadMore) {
        _showFeedback(
          'Failed to load reviews. Please try again.',
          type: _FeedbackType.error,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _likeReview(int index) async {
    if (index < 0 || index >= _reviews.length) return;
    final review = _reviews[index];
    if (_likingReviewIds.contains(review.id)) return;
    _likingReviewIds.add(review.id);

    final nextHasLiked = !review.hasLiked;
    final nextLikes = nextHasLiked
        ? review.likes + 1
        : (review.likes > 0 ? review.likes - 1 : 0);

    // Optimistic Like / Unlike toggle
    setState(() {
      _reviews[index] = review.copyWith(
        likes: nextLikes,
        hasLiked: nextHasLiked,
      );
    });

    try {
      final repository = getIt<ProfileRepository>();
      final res = await repository.likeReview(review.id);
      if (mounted && res is Map<String, dynamic>) {
        final data = res['data'] is Map<String, dynamic>
            ? res['data'] as Map<String, dynamic>
            : res;
        final curIdx = _reviews.indexWhere((r) => r.id == review.id);
        if (curIdx != -1) {
          final serverLikes = (data['likes'] is num)
              ? (data['likes'] as num).toInt()
              : _reviews[curIdx].likes;
          final serverHasLiked = (data['has_liked'] is bool)
              ? data['has_liked'] as bool
              : _reviews[curIdx].hasLiked;
          setState(() {
            _reviews[curIdx] = _reviews[curIdx].copyWith(
              likes: serverLikes,
              hasLiked: serverHasLiked,
            );
          });
        }
      }
    } catch (e) {
      if (mounted) {
        final curIdx = _reviews.indexWhere((r) => r.id == review.id);
        if (curIdx != -1) {
          setState(() {
            _reviews[curIdx] = review;
          });
        }
        final msg = e is ApiException && e.message.isNotEmpty
            ? e.message
            : 'Failed to update review like';
        _showFeedback(msg, type: _FeedbackType.error);
      }
    } finally {
      _likingReviewIds.remove(review.id);
    }
  }

  void _removeReviewLocally(ReviewModel review) {
    _didMutate = true;
    ProfileBloc.clearCache();
    setState(() {
      _reviews.removeWhere((r) => r.id == review.id);
      if (_totalReviews > 0) _totalReviews--;
      if (review.author.id == _currentUserId) {
        _alreadyReviewedConflict = false;
        _serverHasReviewed = false;
      }
    });
  }

  Future<bool> _executeDeleteReview(ReviewModel review) async {
    try {
      final repository = getIt<ProfileRepository>();
      await repository.deleteReview(review.id);
      if (!mounted) return true;
      _removeReviewLocally(review);
      _showFeedback('Review deleted successfully', type: _FeedbackType.success);
      await _refreshReviews();
      return true;
    } on ApiException catch (e) {
      debugPrint('Error deleting review (${e.statusCode}): ${e.message}');
      if (!mounted) return false;
      if (e.statusCode == 403) {
        _showFeedback(
          'You are not authorized to delete this review',
          type: _FeedbackType.error,
        );
        return true;
      } else if (e.statusCode == 404) {
        _removeReviewLocally(review);
        _showFeedback(
          'This review was already removed',
          type: _FeedbackType.warning,
        );
        await _refreshReviews();
        return true;
      } else {
        _showFeedback(
          e.message.isNotEmpty
              ? e.message
              : 'Failed to delete review. Please try again.',
          type: _FeedbackType.error,
        );
        return false;
      }
    } catch (e) {
      debugPrint('Error deleting review: $e');
      if (mounted) {
        _showFeedback(
          'Failed to delete review. Please try again.',
          type: _FeedbackType.error,
        );
      }
      return false;
    }
  }

  Future<bool> _executeReportReview(ReviewModel review, String reason) async {
    try {
      final repository = getIt<ProfileRepository>();
      final res = await repository.reportReview(
        reviewId: review.id,
        reason: reason,
      );
      if (!mounted) return true;
      setState(() {
        _reportedReviewIds.add(review.id);
      });
      String successMsg = 'Review reported successfully. Thank you for helping keep the community safe.';
      if (res is Map<String, dynamic>) {
        final serverMsg = res['message']?.toString().trim() ?? '';
        if (serverMsg.isNotEmpty) {
          successMsg = serverMsg;
        }
      }
      _showFeedback(successMsg, type: _FeedbackType.success);
      return true;
    } on ApiException catch (e) {
      debugPrint('Error reporting review (${e.statusCode}): ${e.message}');
      if (!mounted) return false;
      if (e.statusCode == 404) {
        _showFeedback('Review not found', type: _FeedbackType.warning);
        await _refreshReviews();
        return true;
      } else {
        _showFeedback(
          e.message.isNotEmpty
              ? e.message
              : 'Failed to report review. Please try again.',
          type: _FeedbackType.error,
        );
        return false;
      }
    } catch (e) {
      debugPrint('Error reporting review: $e');
      if (mounted) {
        _showFeedback(
          'Failed to report review. Please try again.',
          type: _FeedbackType.error,
        );
      }
      return false;
    }
  }

  void _showReviewActionsSheet(ReviewModel review, bool isOwnReview) {
    final displayName = review.author.fullName.isNotEmpty
        ? review.author.fullName
        : (review.author.username.isNotEmpty
            ? '@${review.author.username}'
            : 'User');

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(sheetCtx).size.height * 0.85,
          ),
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                20,
                12,
                20,
                MediaQuery.of(sheetCtx).padding.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 18),
              // Mini review header context
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9FAFB),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFF0F1F5)),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: Colors.grey[200],
                      backgroundImage: review.author.profilePicture.isNotEmpty
                          ? CachedNetworkImageProvider(
                              review.author.profilePicture,
                              maxWidth: 120,
                            )
                          : null,
                      child: review.author.profilePicture.isEmpty
                          ? const Icon(Icons.person, size: 18, color: Colors.grey)
                          : null,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  displayName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5,
                                    color: Color(0xFF111827),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFFBEB),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.star_rounded,
                                      size: 12,
                                      color: Colors.amber,
                                    ),
                                    const SizedBox(width: 2),
                                    Text(
                                      review.rating.toStringAsFixed(1),
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFFB45309),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          if (review.reviewText.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              review.reviewText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (isOwnReview)
                _ActionSheetOptionTile(
                  icon: Icons.delete_outline_rounded,
                  iconColor: const Color(0xFFE11D48),
                  iconBgColor: const Color(0xFFFFF1F2),
                  title: 'Delete Review',
                  titleColor: const Color(0xFFE11D48),
                  subtitle: 'Permanently remove your review and rating',
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    _showDeleteConfirmDialog(review);
                  },
                )
              else
                _ActionSheetOptionTile(
                  icon: Icons.flag_outlined,
                  iconColor: primaryColor,
                  iconBgColor: const Color(0xFFFFF0F6),
                  title: 'Report Review',
                  titleColor: const Color(0xFF111827),
                  subtitle: 'Flag inappropriate, spam, or misleading content',
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    _openReportReviewSheet(review);
                  },
                ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.pop(sheetCtx),
                  style: TextButton.styleFrom(
                    backgroundColor: const Color(0xFFF3F4F6),
                    foregroundColor: const Color(0xFF374151),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5),
                  ),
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

  void _showDeleteConfirmDialog(ReviewModel review) {
    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => _DeleteReviewDialog(
        review: review,
        onConfirmDelete: () => _executeDeleteReview(review),
      ),
    );
  }

  void _openReportReviewSheet(ReviewModel review) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ReportReviewSheet(
        review: review,
        primaryColor: primaryColor,
        onSubmitReport: (reason) => _executeReportReview(review, reason),
      ),
    );
  }

  void _openWriteReviewModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _WriteReviewModal(
        entityId: widget.user.id,
        onReviewSubmitted: (ReviewModel newReview) {
          _didMutate = true;
          ProfileBloc.clearCache();
          setState(() {
            _reviews.insert(0, newReview);
            _totalReviews += 1;
            _serverHasReviewed = true;
            _currentPage = 1;
            _hasMore = true;
          });
          _refreshReviews();
        },
        onAlreadyReviewed: () {
          if (mounted) {
            setState(() {
              _alreadyReviewedConflict = true;
              _serverHasReviewed = true;
            });
          }
        },
        onLockedProfile: () {
          if (mounted) {
            setState(() {
              _lockedForbidden = true;
              _serverCanReview = false;
              _serverCanReviewReason = 'profile_locked_friends_only';
            });
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.pop(context, _didMutate);
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: primaryColor),
            onPressed: () => Navigator.pop(context, _didMutate),
          ),
          title: const Text(
            'Reviews',
            style: TextStyle(
              color: Colors.black,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          centerTitle: true,
        ),
        body: Column(
          children: [
            _buildHeader(),
            _buildFilters(),
            Expanded(
              child: _reviews.isEmpty && _isLoading
                  ? Center(child: CircularProgressIndicator(color: primaryColor))
                  : _reviews.isEmpty
                      ? RefreshIndicator(
                          color: primaryColor,
                          onRefresh: _refreshReviews,
                          child: ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: [
                              SizedBox(
                                height: MediaQuery.of(context).size.height * 0.35,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.rate_review_outlined,
                                      size: 48,
                                      color: Colors.grey[350],
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      'No reviews yet.',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          color: primaryColor,
                          onRefresh: _refreshReviews,
                          child: ListView.builder(
                            controller: _scrollController,
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: EdgeInsets.fromLTRB(
                              16,
                              0,
                              16,
                              _canWriteReview
                                  ? 180
                                  : (_isReviewLocked ? 100 : 24),
                            ),
                            itemCount: _reviews.length + (_hasMore ? 1 : 0),
                            itemBuilder: (context, index) {
                              if (index == _reviews.length) {
                                return Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 20),
                                  child: Center(
                                    child: CircularProgressIndicator(color: primaryColor),
                                  ),
                                );
                              }

                              final review = _reviews[index];

                              String dateFormatted = '';
                              try {
                                if (review.createdAt.isNotEmpty) {
                                  final date = DateTime.parse(review.createdAt).toLocal();
                                  dateFormatted = DateFormat('MMM d, yyyy • hh:mm a').format(date);
                                }
                              } catch (_) {
                                dateFormatted = review.createdAt;
                              }

                              final displayName = review.author.fullName.isNotEmpty
                                  ? review.author.fullName
                                  : (review.author.username.isNotEmpty
                                      ? '@${review.author.username}'
                                      : 'User');
                              final isOwnReview = _currentUserId.isNotEmpty &&
                                  review.author.id == _currentUserId;
                              final isReported = _reportedReviewIds.contains(review.id);

                              return _buildReviewItem(
                                name: displayName,
                                username: review.author.username,
                                isVerified: review.author.isVerified,
                                date: dateFormatted,
                                rating: review.rating,
                                content: review.reviewText,
                                helpfulCount: review.likes,
                                avatarUrl: review.author.profilePicture,
                                hasLiked: review.hasLiked,
                                isOwnReview: isOwnReview,
                                isReported: isReported,
                                onLike: () => _likeReview(index),
                                onMoreTap: () => _showReviewActionsSheet(review, isOwnReview),
                              );
                            },
                          ),
                        ),
            ),
          ],
        ),
        bottomSheet: _canWriteReview
            ? _buildBottomActions()
            : (_isReviewLocked ? _buildLockedReviewNotice() : null),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: const BoxDecoration(
        color: Color(0xFFFFF0F5),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 40,
            backgroundColor: Colors.pink[200],
            backgroundImage: widget.user.profilePicture.isNotEmpty
                ? CachedNetworkImageProvider(widget.user.profilePicture, maxWidth: 240)
                : null,
            child: widget.user.profilePicture.isEmpty
                ? const Icon(Icons.person, size: 40, color: Colors.white)
                : null,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        widget.user.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                    ),
                    if (widget.user.isVerified) ...[
                      const SizedBox(width: 4),
                      const VerifiedBadge(size: 20),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    _buildRatingStars(_overallRating),
                    const SizedBox(width: 8),
                    Text(
                      _overallRating.toStringAsFixed(1),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${formatCompactCount(_totalReviews)} Reviews  •  ${formatCompactCount(widget.user.profileViews)} Profile Views',
                  style: const TextStyle(
                    color: Colors.black54,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'All Reviews (${formatCompactCount(_totalReviews)})',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          Row(
            children: [
              const Text(
                'Sort by:',
                style: TextStyle(color: Colors.black54),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  border: Border.all(color: primaryColor),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedSort,
                    icon: Icon(Icons.keyboard_arrow_down, color: primaryColor),
                    isDense: true,
                    style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold),
                    items: ['Most Recent', 'Oldest', 'Highest Rated', 'Lowest Rated', 'Most Liked']
                        .map((String value) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Text(value),
                      );
                    }).toList(),
                    onChanged: (newValue) {
                      if (newValue != null) {
                        _onSortChanged(newValue);
                      }
                    },
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReviewItem({
    required String name,
    required String username,
    required bool isVerified,
    required String date,
    required double rating,
    required String content,
    required int helpfulCount,
    required String avatarUrl,
    required bool hasLiked,
    required bool isOwnReview,
    required bool isReported,
    required VoidCallback onLike,
    required VoidCallback onMoreTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF0F1F5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundImage: avatarUrl.isNotEmpty
                    ? CachedNetworkImageProvider(avatarUrl, maxWidth: 160)
                    : null,
                backgroundColor: Colors.grey[200],
                radius: 21,
                child: avatarUrl.isEmpty
                    ? const Icon(Icons.person, color: Colors.grey)
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14.5,
                              color: Color(0xFF111827),
                            ),
                          ),
                        ),
                        if (isVerified) ...[
                          const SizedBox(width: 4),
                          const VerifiedBadge(size: 15),
                        ],
                        if (isOwnReview) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF0F6),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'You',
                              style: TextStyle(
                                color: primaryColor,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (username.isNotEmpty)
                      Text(
                        '@$username',
                        style: TextStyle(color: Colors.grey[600], fontSize: 11.5),
                      ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Icon(Icons.schedule_rounded, size: 12, color: Colors.grey[500]),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            date,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: Colors.grey[500], fontSize: 11.5),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Material(
                color: const Color(0xFFF7F7FA),
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: onMoreTap,
                  child: const SizedBox(
                    width: 34,
                    height: 34,
                    child: Icon(
                      Icons.more_horiz_rounded,
                      color: Color(0xFF4B5563),
                      size: 20,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildRatingStars(rating, size: 16),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  rating.toStringAsFixed(1),
                  style: const TextStyle(
                    color: Color(0xFFB45309),
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            content,
            style: const TextStyle(
              fontSize: 14,
              height: 1.48,
              color: Color(0xFF1F2937),
            ),
          ),
          const SizedBox(height: 12),
          Divider(height: 1, color: Colors.grey[100]),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Material(
                color: hasLiked
                    ? primaryColor.withValues(alpha: 0.08)
                    : const Color(0xFFF9FAFB),
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: onLike,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          hasLiked ? Icons.thumb_up_rounded : Icons.thumb_up_alt_outlined,
                          size: 15,
                          color: hasLiked ? primaryColor : Colors.grey[600],
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Helpful',
                          style: TextStyle(
                            color: hasLiked ? primaryColor : Colors.grey[700],
                            fontWeight: FontWeight.w600,
                            fontSize: 12.5,
                          ),
                        ),
                        if (helpfulCount > 0) ...[
                          const SizedBox(width: 6),
                          Text(
                            '• ${formatCompactCount(helpfulCount)}',
                            style: TextStyle(
                              color: hasLiked ? primaryColor : Colors.grey[600],
                              fontWeight: FontWeight.w600,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              if (isReported && !isOwnReview)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFFED7AA)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.flag_rounded,
                        size: 12,
                        color: Color(0xFFEA580C),
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Reported',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFEA580C),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRatingStars(double rating, {double size = 20}) {
    int fullStars = rating.floor();
    bool hasHalfStar = (rating - fullStars) >= 0.5;

    return Row(
      children: List.generate(5, (index) {
        if (index < fullStars) {
          return Icon(Icons.star, color: Colors.amber, size: size);
        } else if (index == fullStars && hasHalfStar) {
          return Icon(Icons.star_half, color: Colors.amber, size: size);
        } else {
          return Icon(Icons.star_border, color: Colors.grey[300], size: size);
        }
      }),
    );
  }

  Widget _buildLockedReviewNotice() {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF5F8),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: primaryColor.withValues(alpha: 0.2)),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.lock_outline_rounded,
                color: primaryColor,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Only friends can review a locked profile',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF374151),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomActions() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.only(left: 16, right: 16, bottom: 32, top: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF0F5),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(Icons.shield, color: primaryColor),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Your review helps other members',
                        style: TextStyle(
                          color: primaryColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Share your experience and help others make better decisions.',
                        style: TextStyle(fontSize: 12, color: Colors.black54),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _openWriteReviewModal,
              icon: const Icon(Icons.edit, color: Colors.white),
              label: const Text(
                'Write a Review',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WriteReviewModal extends StatefulWidget {
  final String entityId;
  final Function(ReviewModel) onReviewSubmitted;
  final VoidCallback? onAlreadyReviewed;
  final VoidCallback? onLockedProfile;

  const _WriteReviewModal({
    required this.entityId,
    required this.onReviewSubmitted,
    this.onAlreadyReviewed,
    this.onLockedProfile,
  });

  @override
  State<_WriteReviewModal> createState() => _WriteReviewModalState();
}

class _WriteReviewModalState extends State<_WriteReviewModal> {
  int _rating = 0;
  final TextEditingController _reviewController = TextEditingController();
  bool _isLoading = false;

  Future<void> _submitReview() async {
    if (_rating == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please provide a rating.')),
      );
      return;
    }
    if (_reviewController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please write a review.')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final repository = getIt<ProfileRepository>();
      final responseData = await repository.submitReview(
        entityId: widget.entityId,
        rating: _rating,
        reviewText: _reviewController.text.trim(),
      );
      
      if (responseData != null && responseData['data'] != null) {
        final newReview = ReviewModel.fromJson(responseData['data']);
        widget.onReviewSubmitted(newReview);
        if (mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Review submitted successfully')),
          );
        }
      } else {
        throw Exception("Invalid response structure");
      }
    } on ApiException catch (e) {
      debugPrint('Error submitting review (${e.statusCode}): ${e.message}');
      if (mounted) {
        final isConflict = e.statusCode == 409;
        final isForbidden = e.statusCode == 403;
        if (isConflict) {
          widget.onAlreadyReviewed?.call();
          Navigator.pop(context);
        } else if (isForbidden) {
          widget.onLockedProfile?.call();
          Navigator.pop(context);
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(
              isConflict
                  ? (e.message.isNotEmpty
                      ? e.message
                      : 'You have already reviewed this profile')
                  : isForbidden
                      ? (e.message.isNotEmpty
                          ? e.message
                          : 'Only friends can review a locked profile')
                      : (e.message.isNotEmpty
                          ? e.message
                          : 'Failed to submit review. Please try again.'),
            ),
            backgroundColor: isConflict
                ? Colors.orange
                : (isForbidden ? const Color(0xFF1F2937) : Colors.red),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error submitting review: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to submit review. Please try again.')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 16,
        right: 16,
        top: 24,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Write a Review',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, color: Colors.black),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Rating',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: List.generate(5, (index) {
              return IconButton(
                icon: Icon(
                  index < _rating ? Icons.star : Icons.star_border,
                  color: Colors.amber,
                  size: 32,
                ),
                onPressed: () {
                  setState(() {
                    _rating = index + 1;
                  });
                },
              );
            }),
          ),
          const SizedBox(height: 16),
          const Text(
            'Review',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _reviewController,
            maxLines: 4,
            style: const TextStyle(color: Colors.black),
            decoration: InputDecoration(
              hintText: 'Share your experience...',
              hintStyle: const TextStyle(color: Colors.black38),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.grey),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xfff50083)),
              ),
              filled: true,
              fillColor: Colors.grey[50],
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _submitReview,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xfff50083),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Text(
                      'Save',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

enum _FeedbackType { success, error, warning, info }

class _ActionSheetOptionTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBgColor;
  final String title;
  final Color titleColor;
  final String subtitle;
  final VoidCallback onTap;

  const _ActionSheetOptionTile({
    required this.icon,
    required this.iconColor,
    required this.iconBgColor,
    required this.title,
    required this.titleColor,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFF0F1F5)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: iconBgColor,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: titleColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: Colors.grey[400],
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DeleteReviewDialog extends StatefulWidget {
  final ReviewModel review;
  final Future<bool> Function() onConfirmDelete;

  const _DeleteReviewDialog({
    required this.review,
    required this.onConfirmDelete,
  });

  @override
  State<_DeleteReviewDialog> createState() => _DeleteReviewDialogState();
}

class _DeleteReviewDialogState extends State<_DeleteReviewDialog> {
  bool _isDeleting = false;

  Future<void> _handleDelete() async {
    if (_isDeleting) return;
    setState(() => _isDeleting = true);
    final shouldClose = await widget.onConfirmDelete();
    if (!mounted) return;
    if (shouldClose) {
      Navigator.of(context).pop();
    } else {
      setState(() => _isDeleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isDeleting,
      child: Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Double-halo crimson icon badge
              Container(
                width: 68,
                height: 68,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFF1F2),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      color: Color(0xFFFFE4E6),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.delete_forever_rounded,
                      color: Color(0xFFE11D48),
                      size: 26,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Delete this review?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF111827),
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Your review and star rating will be permanently removed from this profile. This action cannot be undone.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.45,
                  color: Colors.grey[600],
                ),
              ),
              if (widget.review.reviewText.isNotEmpty) ...[
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFECEEF2)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          ...List.generate(
                            5,
                            (i) => Icon(
                              i < widget.review.rating.floor()
                                  ? Icons.star_rounded
                                  : Icons.star_border_rounded,
                              size: 14,
                              color: i < widget.review.rating.floor()
                                  ? Colors.amber
                                  : Colors.grey[350],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            widget.review.rating.toStringAsFixed(1),
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFB45309),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        widget.review.reviewText,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          height: 1.4,
                          color: Color(0xFF374151),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed:
                          _isDeleting ? null : () => Navigator.of(context).pop(),
                      style: TextButton.styleFrom(
                        backgroundColor: const Color(0xFFF3F4F6),
                        foregroundColor: const Color(0xFF374151),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isDeleting ? null : _handleDelete,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE11D48),
                        disabledBackgroundColor:
                            const Color(0xFFE11D48).withValues(alpha: 0.6),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: _isDeleting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Delete',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14.5,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReportReasonOption {
  final String label;
  final String description;
  final IconData icon;

  const _ReportReasonOption({
    required this.label,
    required this.description,
    required this.icon,
  });
}

class _ReportReviewSheet extends StatefulWidget {
  final ReviewModel review;
  final Color primaryColor;
  final Future<bool> Function(String reason) onSubmitReport;

  const _ReportReviewSheet({
    required this.review,
    required this.primaryColor,
    required this.onSubmitReport,
  });

  @override
  State<_ReportReviewSheet> createState() => _ReportReviewSheetState();
}

class _ReportReviewSheetState extends State<_ReportReviewSheet> {
  static const List<_ReportReasonOption> _reasons = [
    _ReportReasonOption(
      label: 'Inappropriate content',
      description: 'Offensive, explicit, or unsuitable language',
      icon: Icons.report_gmailerrorred_rounded,
    ),
    _ReportReasonOption(
      label: 'Spam or fake review',
      description: 'Promotional links, bot activity, or dishonest rating',
      icon: Icons.mark_chat_unread_outlined,
    ),
    _ReportReasonOption(
      label: 'Harassment or hate speech',
      description: 'Bullying, threats, or targeted abusive remarks',
      icon: Icons.gpp_bad_outlined,
    ),
    _ReportReasonOption(
      label: 'False or misleading information',
      description: 'Inaccurate claims or unrelated experience',
      icon: Icons.fact_check_outlined,
    ),
    _ReportReasonOption(
      label: 'Other',
      description: 'Describe another issue with this review',
      icon: Icons.edit_note_rounded,
    ),
  ];

  String? _selectedReason = 'Inappropriate content';
  final TextEditingController _customReasonController = TextEditingController();
  bool _isSubmitting = false;

  bool get _isOtherSelected => _selectedReason == 'Other';

  String get _effectiveReason {
    if (_isOtherSelected) {
      return _customReasonController.text.trim();
    }
    return (_selectedReason ?? '').trim();
  }

  bool get _canSubmit => !_isSubmitting && _effectiveReason.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _customReasonController.addListener(_onCustomTextChanged);
  }

  void _onCustomTextChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _customReasonController.removeListener(_onCustomTextChanged);
    _customReasonController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (!_canSubmit) return;
    FocusScope.of(context).unfocus();
    setState(() => _isSubmitting = true);
    final shouldClose = await widget.onSubmitReport(_effectiveReason);
    if (!mounted) return;
    if (shouldClose) {
      Navigator.of(context).pop();
    } else {
      setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final displayName = widget.review.author.fullName.isNotEmpty
        ? widget.review.author.fullName
        : (widget.review.author.username.isNotEmpty
            ? '@${widget.review.author.username}'
            : 'User');

    return PopScope(
      canPop: !_isSubmitting,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 16, 12),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF0F6),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(
                        Icons.flag_rounded,
                        color: widget.primaryColor,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Report Review',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF111827),
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Help us keep reviews honest and respectful',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Material(
                      color: const Color(0xFFF3F4F6),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: _isSubmitting
                            ? null
                            : () => Navigator.of(context).pop(),
                        child: const SizedBox(
                          width: 34,
                          height: 34,
                          child: Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: Color(0xFF4B5563),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: Colors.grey[100]),
              Flexible(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    16,
                    20,
                    bottomInset + bottomPadding + 20,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Reported review context card
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF9FAFB),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFECEEF2)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 17,
                              backgroundColor: Colors.grey[200],
                              backgroundImage:
                                  widget.review.author.profilePicture.isNotEmpty
                                      ? CachedNetworkImageProvider(
                                          widget.review.author.profilePicture,
                                          maxWidth: 120,
                                        )
                                      : null,
                              child: widget.review.author.profilePicture.isEmpty
                                  ? const Icon(Icons.person,
                                      size: 16, color: Colors.grey)
                                  : null,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          displayName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13,
                                            color: Color(0xFF111827),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      const Icon(
                                        Icons.star_rounded,
                                        size: 13,
                                        color: Colors.amber,
                                      ),
                                      const SizedBox(width: 2),
                                      Text(
                                        widget.review.rating.toStringAsFixed(1),
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFFB45309),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (widget.review.reviewText.isNotEmpty) ...[
                                    const SizedBox(height: 3),
                                    Text(
                                      widget.review.reviewText,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        height: 1.38,
                                        color: Colors.grey[700],
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Why are you reporting this review?',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF111827),
                        ),
                      ),
                      const SizedBox(height: 10),
                      ..._reasons.map((option) {
                        final isSelected = _selectedReason == option.label;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Material(
                            color: isSelected
                                ? const Color(0xFFFFF5FA)
                                : Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: BorderSide(
                                color: isSelected
                                    ? widget.primaryColor
                                    : const Color(0xFFE5E7EB),
                                width: isSelected ? 1.5 : 1,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: _isSubmitting
                                  ? null
                                  : () {
                                      setState(() {
                                        _selectedReason = option.label;
                                      });
                                    },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 13,
                                  vertical: 12,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 36,
                                      height: 36,
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? widget.primaryColor
                                                .withValues(alpha: 0.12)
                                            : const Color(0xFFF3F4F6),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Icon(
                                        option.icon,
                                        size: 19,
                                        color: isSelected
                                            ? widget.primaryColor
                                            : const Color(0xFF4B5563),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            option.label,
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                              color: isSelected
                                                  ? widget.primaryColor
                                                  : const Color(0xFF111827),
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            option.description,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey[600],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 180),
                                      width: 22,
                                      height: 22,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: isSelected
                                            ? widget.primaryColor
                                            : Colors.transparent,
                                        border: Border.all(
                                          color: isSelected
                                              ? widget.primaryColor
                                              : Colors.grey[350]!,
                                          width: 1.8,
                                        ),
                                      ),
                                      child: isSelected
                                          ? const Icon(
                                              Icons.check_rounded,
                                              size: 14,
                                              color: Colors.white,
                                            )
                                          : null,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeOutCubic,
                        child: _isOtherSelected
                            ? Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: TextField(
                                  controller: _customReasonController,
                                  enabled: !_isSubmitting,
                                  minLines: 2,
                                  maxLines: 4,
                                  maxLength: 300,
                                  textCapitalization:
                                      TextCapitalization.sentences,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Color(0xFF111827),
                                  ),
                                  decoration: InputDecoration(
                                    hintText:
                                        "Tell us what's wrong with this review...",
                                    hintStyle: TextStyle(
                                      fontSize: 13.5,
                                      color: Colors.grey[400],
                                    ),
                                    filled: true,
                                    fillColor: const Color(0xFFF9FAFB),
                                    contentPadding: const EdgeInsets.all(14),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: const BorderSide(
                                        color: Color(0xFFE5E7EB),
                                      ),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: const BorderSide(
                                        color: Color(0xFFE5E7EB),
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: BorderSide(
                                        color: widget.primaryColor,
                                        width: 1.5,
                                      ),
                                    ),
                                  ),
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                      // Anonymous notice
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.lock_outline_rounded,
                              size: 16,
                              color: Colors.grey[600],
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Your report is anonymous. The reviewer will not know who reported it.',
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 1.35,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: _canSubmit ? _handleSubmit : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: widget.primaryColor,
                            disabledBackgroundColor:
                                widget.primaryColor.withValues(alpha: 0.35),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: _isSubmitting
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2.2,
                                  ),
                                )
                              : const Text(
                                  'Submit Report',
                                  style: TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
