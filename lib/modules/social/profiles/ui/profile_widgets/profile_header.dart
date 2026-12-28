import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:limlit_new/modules/social/profiles/data/model/profile_model.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_state.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_bloc.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_event.dart';
import 'package:limlit_new/modules/social/connections/follower/ui/follower_list_page.dart';
import 'package:limlit_new/modules/social/reports/ui/report_list_page.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/auth/domain/auth_repository.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_block.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_event.dart';
import 'package:limlit_new/modules/social/profiles/ui/verification/profile_verification_page.dart';
import 'package:limlit_new/modules/social/profiles/ui/profile_reviews_page.dart';
import 'package:limlit_new/modules/social/profiles/ui/profile_viewers_page.dart';
import 'package:limlit_new/shared/widgets/verified_badge.dart';
import 'package:flutter_svg/flutter_svg.dart';

class ProfileHeader extends StatelessWidget {
  final ProfileModel user;
  final ProfileLoaded state;

  final ValueNotifier<bool> _isBioExpanded = ValueNotifier<bool>(false);

  ProfileHeader({
    super.key,
    required this.user,
    required this.state,
  });

  static const Color primaryTextColor = Colors.black87;
  static const Color secondaryTextColor = Colors.black54;
  static const Color iconColor = Colors.black54;
  static const Color verifiedBadgeColor = Color(0xFFF50083);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 25.0, right: 25.0, top: 10.0, bottom: 0.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        user.fullName,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: primaryTextColor,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (user.isVerified) ...[
                      const SizedBox(width: 5),
                      const VerifiedBadge(size: 22),
                    ] else ...[
                      const SizedBox(width: 5),
                      FutureBuilder<dynamic>(
                        future: Future.wait([
                          getIt<AuthLocalDataSource>().isVerificationPending(),
                          getIt<AuthLocalDataSource>().getUserId(),
                        ]),
                        builder: (context, snapshot) {
                          final results = snapshot.data as List?;
                          final isPending = results?[0] as bool? ?? false;
                          final String? currentUserId = results?[1] as String?;
                          
                          final isOwnProfile = user.id == currentUserId;
                          
                          final iconPath = isPending
                              ? 'assets/icons/iconelodgin.png'
                              : 'assets/icons/verified-badge-svgrepo-com.svg';
                          return GestureDetector(
                            onTap: isOwnProfile ? () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ProfileVerificationPage(),
                                  fullscreenDialog: true,
                                ),
                              );
                            } : null,
                            child: isPending
                                ? Image.asset(iconPath, width: 28, height: 28)
                                : SvgPicture.asset(
                                    iconPath,
                                    width: 22,
                                    height: 22,
                                    colorFilter: const ColorFilter.mode(
                                      Colors.grey,
                                      BlendMode.srcIn,
                                    ),
                                  ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
              FutureBuilder<String?>(
                future: getIt<AuthLocalDataSource>().getUserId(),
                builder: (context, snapshot) {
                  if (snapshot.hasData && snapshot.data == user.id) {
                    return IconButton(
                      icon: const Icon(Icons.more_horiz, color: iconColor),
                      onPressed: () => _showProfileSettingsSheet(context),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ],
          ),

          GestureDetector(
            onTap: () async {
              final changed = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) => ProfileReviewsPage(user: user),
                  fullscreenDialog: true,
                ),
              );
              if (changed == true && context.mounted) {
                final currentId = getIt<AuthLocalDataSource>().getUserIdSync();
                if (currentId == user.id) {
                  context.read<ProfileBloc>().add(FetchProfileData(forceRefresh: true));
                } else {
                  context.read<ProfileBloc>().add(FetchProfileDataById(user.id, forceRefresh: true));
                }
              }
            },
            child: Row(
              children: [
                _buildRatingStars(user.overallRating),
                const SizedBox(width: 6),
                Text(
                  '${user.overallRating.toStringAsFixed(1)}/5 (${user.totalReviewCount}) Reviews',
                  style: const TextStyle(color: secondaryTextColor, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          FutureBuilder<String?>(
            initialData: getIt<AuthLocalDataSource>().getUserIdSync(),
            future: getIt<AuthLocalDataSource>().getUserId(),
            builder: (context, snapshot) {
              final currentId = snapshot.data?.trim() ?? '';
              final isOwnProfile =
                  currentId.isNotEmpty && currentId == user.id.trim();

              if (!isOwnProfile) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.visibility_outlined,
                      size: 15,
                      color: secondaryTextColor,
                    ),
                    const SizedBox(width: 6),
                    _buildStatRow('Profile Views', user.profileViews.toString()),
                  ],
                );
              }

              return Material(
                color: const Color(0xFFFFF0F6),
                borderRadius: BorderRadius.circular(999),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ProfileViewersPage(
                          profileId: user.id,
                          userName: user.fullName,
                        ),
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: const Color(0xFFF50083).withValues(alpha: 0.2),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.visibility_outlined,
                          size: 15,
                          color: Color(0xFFF50083),
                        ),
                        const SizedBox(width: 6),
                        _buildStatRow(
                          'Profile Views',
                          user.profileViews.toString(),
                        ),
                        const SizedBox(width: 2),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 16,
                          color: Color(0xFFF50083),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 15,
            runSpacing: 6,
            children: [
              GestureDetector(
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => FollowerListPage(
                        userId: user.id,
                        fullName: user.fullName,
                        username: user.username,
                        initialIndex: 0,
                      ),
                    ),
                  );
                  if (context.mounted) {
                    final currentUserId = await getIt<AuthLocalDataSource>().getUserId();
                    if (context.mounted) {
                      final isOwn = user.id == currentUserId;
                      if (isOwn) {
                        context.read<ProfileBloc>().add(FetchProfileData(forceRefresh: true));
                      } else {
                        context.read<ProfileBloc>().add(FetchProfileDataById(user.id, forceRefresh: true));
                      }
                    }
                  }
                },
                child: _buildRichStat(user.followerCount.toString(), ' Followers'),
              ),
              GestureDetector(
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => FollowerListPage(
                        userId: user.id,
                        fullName: user.fullName,
                        username: user.username,
                        initialIndex: 1,
                      ),
                    ),
                  );
                  if (context.mounted) {
                    final currentUserId = await getIt<AuthLocalDataSource>().getUserId();
                    if (context.mounted) {
                      final isOwn = user.id == currentUserId;
                      if (isOwn) {
                        context.read<ProfileBloc>().add(FetchProfileData(forceRefresh: true));
                      } else {
                        context.read<ProfileBloc>().add(FetchProfileDataById(user.id, forceRefresh: true));
                      }
                    }
                  }
                },
                child: _buildRichStat(user.followingCount.toString(), ' Following'),
              ),
              _buildRichStat(
                (user.friendsCount > 0
                        ? user.friendsCount
                        : (state.friends?.length ?? 0))
                    .toString(),
                ' Connections',
              ),
            ],
          ),
          const SizedBox(height: 8),
          ValueListenableBuilder<bool>(
            valueListenable: _isBioExpanded,
            builder: (context, isExpanded, _) {
              return GestureDetector(
                onTap: () {
                  _isBioExpanded.value = !_isBioExpanded.value;
                },
                child: Text(
                  user.bio,
                  maxLines: isExpanded ? null : 3,
                  overflow: isExpanded ? TextOverflow.clip : TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, color: secondaryTextColor),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildRatingStars(double rating) {
    int fullStars = rating.floor();
    bool hasHalfStar = (rating - fullStars) >= 0.5;

    return Row(
      children: List.generate(5, (index) {
        if (index < fullStars) {
          return const Icon(Icons.star, color: Colors.amber, size: 18);
        } else if (index == fullStars && hasHalfStar) {
          return const Icon(Icons.star_half, color: Colors.amber, size: 18);
        } else {
          return const Icon(Icons.star_border, color: Colors.grey, size: 18);
        }
      }),
    );
  }

  Widget _buildStatRow(String label, String value) {
    return RichText(
      text: TextSpan(
        style: const TextStyle(fontSize: 13, color: primaryTextColor),
        children: [
          TextSpan(text: '$label: '),
          TextSpan(
            text: value,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildRichStat(String value, String label) {
    return RichText(
      text: TextSpan(
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: primaryTextColor,
        ),
        children: [
          TextSpan(
            text: value,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          TextSpan(text: label),
        ],
      ),
    );
  }

  void _showProfileSettingsSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Material(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              margin: const EdgeInsets.symmetric(vertical: 12),
              height: 4,
              width: 40,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            ListTile(
              leading: const Icon(
                Icons.visibility_outlined,
                color: Color(0xFFF50083),
              ),
              title: Text(
                "Profile Viewers (${user.profileViews})",
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              trailing: const Icon(
                Icons.chevron_right_rounded,
                color: Colors.black38,
              ),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ProfileViewersPage(
                      profileId: user.id,
                      userName: user.fullName,
                    ),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.flag_outlined,
                color: Color(0xFFF50083),
              ),
              title: const Text(
                "My Reports",
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              trailing: const Icon(
                Icons.chevron_right_rounded,
                color: Colors.black38,
              ),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ReportListPage()),
                );
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.settings_outlined,
                color: Colors.black87,
              ),
              title: const Text("Settings"),
              onTap: () => Navigator.pop(context),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text("Logout", style: TextStyle(color: Colors.red)),
              onTap: () async {
                Navigator.pop(context);
                await getIt<AuthRepository>().logout();
                try {
                  if (context.mounted) {
                    context.read<FeedBloc>().add(ResetFeedRequested());
                  }
                } catch (_) {}
                if (context.mounted) {
                  Navigator.pushNamedAndRemoveUntil(
                    context,
                    '/login',
                    (route) => false,
                  );
                }
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
