import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/modules/social/profiles/data/model/profile_model.dart';
import 'package:limlit_new/modules/social/profiles/data/model/review_model.dart';
import 'package:limlit_new/modules/social/profiles/domain/profile_repository.dart';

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
  
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _totalReviews = widget.user.totalReviewCount;
    _scrollController.addListener(_onScroll);
    _fetchReviews();
  }
  
  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }
  
  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200 && !_isLoading && _hasMore) {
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
      case 'Highest Rated':
        return 'highest_rated';
      case 'Lowest Rated':
        return 'lowest_rated';
      case 'Most Helpful':
        return 'most_helpful';
      case 'Most Recent':
      default:
        return 'most_recent';
    }
  }

  Future<void> _fetchReviews({bool isLoadMore = false}) async {
    if (_isLoading) return;
    if (mounted) {
      setState(() {
        _isLoading = true;
      });
    }

    try {
      final repository = getIt<ProfileRepository>();
      final responseData = await repository.getReviews(
        entityId: widget.user.id,
        page: _currentPage,
        limit: 10,
        sort: _getSortKey(),
      );
      
      final response = ReviewResponse.fromJson(responseData);
      
      if (mounted) {
        setState(() {
          _totalReviews = response.totalCount;
          if (isLoadMore) {
            _reviews.addAll(response.data);
          } else {
            _reviews.clear();
            _reviews.addAll(response.data);
          }
          _currentPage++;
          _hasMore = _currentPage <= response.totalPages;
        });
      }
    } catch (e) {
      debugPrint('Error fetching reviews: $e');
      if (mounted && !isLoadMore) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to load reviews. Please try again.')),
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
    final review = _reviews[index];
    if (review.hasLiked) return;

    // Optimistic update
    setState(() {
      _reviews[index] = review.copyWith(likes: review.likes + 1, hasLiked: true);
    });

    try {
      final repository = getIt<ProfileRepository>();
      await repository.likeReview(review.id);
    } catch (e) {
      if (mounted) {
        setState(() {
          _reviews[index] = review;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to like review')),
        );
      }
    }
  }

  Future<void> _deleteReview(int index) async {
    final review = _reviews[index];
    try {
      final repository = getIt<ProfileRepository>();
      await repository.deleteReview(review.id);
      if (mounted) {
        setState(() {
          _reviews.removeAt(index);
          if (_totalReviews > 0) _totalReviews--;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Review deleted successfully')),
        );
      }
    } catch (e) {
      debugPrint('Error deleting review: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to delete review. Please try again.')),
        );
      }
    }
  }

  void _openWriteReviewModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _WriteReviewModal(
        entityId: widget.user.id,
        onReviewSubmitted: (ReviewModel newReview) {
          setState(() {
            _reviews.insert(0, newReview);
            _totalReviews += 1;
          });
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: primaryColor),
          onPressed: () => Navigator.pop(context),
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
                ? const Center(child: CircularProgressIndicator())
                : _reviews.isEmpty
                    ? const Center(child: Text("No reviews yet."))
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _reviews.length + (_hasMore ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index == _reviews.length) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 20),
                              child: Center(child: CircularProgressIndicator()),
                            );
                          }
                          
                          final review = _reviews[index];
                          

                          String dateFormatted = '';
                          try {
                            if (review.createdAt.isNotEmpty) {
                              final date = DateTime.parse(review.createdAt).toLocal();
                              dateFormatted = DateFormat('MMM d, yyyy').format(date);
                            }
                          } catch (_) {
                            dateFormatted = review.createdAt;
                          }
                          
                          return _buildReviewItem(
                            name: review.author.fullName,
                            date: dateFormatted,
                            rating: review.rating,
                            content: review.reviewText,
                            helpfulCount: review.likes,
                            avatarUrl: review.author.profilePicture,
                            hasLiked: review.hasLiked,
                            onLike: () => _likeReview(index),
                            onDelete: () => _deleteReview(index),
                          );
                        },
                      ),
          ),
        ],
      ),
      bottomSheet: _buildBottomActions(),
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
                    Text(
                      widget.user.fullName,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    if (widget.user.isVerified) ...[
                      const SizedBox(width: 4),
                      const Icon(Icons.verified, color: Colors.blue, size: 20),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    _buildRatingStars(widget.user.overallRating),
                    const SizedBox(width: 8),
                    Text(
                      widget.user.overallRating.toStringAsFixed(1),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '$_totalReviews Reviews  •  ${_formatNumber(widget.user.profileViews)} Profile Views',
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

  String _formatNumber(int number) {
    if (number >= 1000000) {
      return '${(number / 1000000).toStringAsFixed(1)}M';
    } else if (number >= 1000) {
      return '${(number / 1000).toStringAsFixed(1)}K';
    }
    return number.toString();
  }

  Widget _buildFilters() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'All Reviews ($_totalReviews)',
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
                    items: ['Most Recent', 'Highest Rated', 'Lowest Rated', 'Most Helpful']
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
    required String date,
    required double rating,
    required String content,
    required int helpfulCount,
    required String avatarUrl,
    required bool hasLiked,
    required VoidCallback onLike,
    required VoidCallback onDelete,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundImage: avatarUrl.isNotEmpty ? CachedNetworkImageProvider(avatarUrl, maxWidth: 160) : null,
                backgroundColor: Colors.grey[200],
                radius: 20,
                child: avatarUrl.isEmpty ? const Icon(Icons.person, color: Colors.grey) : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          name,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        // Assuming verified info is not in the review currently, otherwise we could show it
                      ],
                    ),
                    Row(
                      children: [
                        const Icon(Icons.calendar_today, size: 12, color: Colors.black54),
                        const SizedBox(width: 4),
                        Text(
                          date,
                          style: const TextStyle(color: Colors.black54, fontSize: 12),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, color: Colors.black54),
                onSelected: (value) {
                  if (value == 'delete') {
                    onDelete();
                  }
                },
                itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                  const PopupMenuItem<String>(
                    value: 'delete',
                    child: Text('Delete Review'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildRatingStars(rating, size: 16),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  rating.toStringAsFixed(1),
                  style: const TextStyle(
                    color: Colors.amber,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(content),
          const SizedBox(height: 12),
          const Divider(),
          const SizedBox(height: 8),
          Row(
            children: [
              GestureDetector(
                onTap: onLike,
                child: Row(
                  children: [
                    Icon(
                      hasLiked ? Icons.thumb_up : Icons.thumb_up_alt_outlined, 
                      size: 16, 
                      color: hasLiked ? primaryColor : Colors.grey[600],
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Helpful',
                      style: TextStyle(
                        color: hasLiked ? primaryColor : Colors.grey[600], 
                        fontWeight: FontWeight.bold, 
                        fontSize: 13
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Text('•', style: TextStyle(color: Colors.black54)),
              const SizedBox(width: 8),
              Text(
                helpfulCount.toString(),
                style: const TextStyle(color: Colors.black54, fontSize: 13),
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

  const _WriteReviewModal({
    required this.entityId,
    required this.onReviewSubmitted,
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
